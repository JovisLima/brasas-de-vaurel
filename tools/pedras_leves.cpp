// Núcleo de tools/pedras_leves.py: malha cheia + texturas -> malha leve com relevo assado.
// 1. junta os vértices (e fecha numa casca inteira a pedra que veio em cacos) e reduz os triângulos pelo erro de forma
//    (quádricas), poupando o que não se vê;
// 2. corta a malha leve em retalhos quase planos, põe todos num atlas quadrado;
// 3. para cada ponto do atlas acha a pedra cheia na reta da normal e guarda a cor e o relevo dela
//    (o que a malha perdeu em triângulos volta pela luz);
// 4. pinta as bordas: quina gasta mais clara, fresta mais escura, sem mudar o tom médio.
// Compilar: g++ -O2 -std=c++17 -pthread pedras_leves.cpp -o pedras_leves
#include <algorithm>
#include <array>
#include <atomic>
#include <cmath>
#include <cstdint>
#include <cstdio>
#include <cstdlib>
#include <cstring>
#include <functional>
#include <map>
#include <numeric>
#include <queue>
#include <set>
#include <string>
#include <thread>
#include <unordered_map>
#include <vector>
using namespace std;

struct V {
	double x = 0, y = 0, z = 0;
	V operator+(V o) const { return {x + o.x, y + o.y, z + o.z}; }
	V operator-(V o) const { return {x - o.x, y - o.y, z - o.z}; }
	V operator*(double k) const { return {x * k, y * k, z * k}; }
	V &operator+=(V o) { x += o.x, y += o.y, z += o.z; return *this; }
};
static double dot(V a, V b) { return a.x * b.x + a.y * b.y + a.z * b.z; }
static V cruz(V a, V b) { return {a.y * b.z - a.z * b.y, a.z * b.x - a.x * b.z, a.x * b.y - a.y * b.x}; }
static double tam(V a) { return sqrt(dot(a, a)); }
static V unit(V a) { double t = tam(a); return t > 1e-20 ? a * (1 / t) : V{0, 1, 0}; }
static double suave(double a, double b, double x) {
	double t = min(1.0, max(0.0, (x - a) / (b - a)));
	return t * t * (3 - 2 * t);
}

struct Caixa {
	V a{1e300, 1e300, 1e300}, b{-1e300, -1e300, -1e300};
	void mais(V p) {
		a = {min(a.x, p.x), min(a.y, p.y), min(a.z, p.z)};
		b = {max(b.x, p.x), max(b.y, p.y), max(b.z, p.z)};
	}
};
struct Malha {
	vector<V> p, n;
	vector<array<double, 2>> uv;
	vector<array<int, 3>> f;
};
struct Imagem {
	int w = 0, h = 0;
	vector<uint8_t> d;
};

// --------------------------------------------------------------- entrada
static Malha cheia;
static Imagem cor, relevo;
static int ALVO = 1500, LADO = 1024, AJUSTE = 0;
static double BORDA = 0.4, FRESTA = 0.28, OCLUSAO = 0.3, COSTAS = 1.0, FUNDO = 0.25, JUNTA = 2e-5, FECHA = 0;

static float linear(uint8_t c) {
	static float t[256];
	static bool ok = false;
	if (!ok) {
		for (int i = 0; i < 256; i++) {
			double s = i / 255.0;
			t[i] = s <= 0.04045 ? s / 12.92 : pow((s + 0.055) / 1.055, 2.4);
		}
		ok = true;
	}
	return t[c];
}
static uint8_t srgb(double l) {
	l = min(1.0, max(0.0, l));
	double s = l <= 0.0031308 ? l * 12.92 : 1.055 * pow(l, 1 / 2.4) - 0.055;
	return (uint8_t)lround(s * 255);
}
// amostra bilinear com repetição; `lin` = converte de sRGB
static V amostra(const Imagem &im, double u, double v, bool lin) {
	double x = u * im.w - 0.5, y = v * im.h - 0.5;
	double fx = floor(x), fy = floor(y);
	double ax = x - fx, ay = y - fy;
	V r;
	for (int j = 0; j < 2; j++)
		for (int i = 0; i < 2; i++) {
			int px = ((int)fx + i) % im.w, py = ((int)fy + j) % im.h;
			if (px < 0) px += im.w;
			if (py < 0) py += im.h;
			const uint8_t *c = &im.d[(size_t(py) * im.w + px) * 3];
			double k = (i ? ax : 1 - ax) * (j ? ay : 1 - ay);
			if (lin)
				r += V{linear(c[0]), linear(c[1]), linear(c[2])} * k;
			else
				r += V{c[0] / 255.0 * 2 - 1, c[1] / 255.0 * 2 - 1, c[2] / 255.0 * 2 - 1} * k;
		}
	return r;
}

template <class F>
static void em_paralelo(int n, F f) {
	int k = max(1u, thread::hardware_concurrency());
	atomic<int> prox(0);
	vector<thread> ts;
	for (int i = 0; i < k; i++)
		ts.emplace_back([&] {
			for (int j; (j = prox++) < n;) f(j);
		});
	for (auto &t : ts) t.join();
}

// --------------------------------------------------------------- vértices juntos
static void juntar(const Malha &m, double diag, vector<V> &p, vector<array<int, 3>> &f, vector<int> &de) {
	map<array<long long, 3>, int> vistos;
	double q = 1.0 / (diag * JUNTA);
	de.resize(m.p.size());
	for (size_t i = 0; i < m.p.size(); i++) {
		array<long long, 3> k{llround(m.p[i].x * q), llround(m.p[i].y * q), llround(m.p[i].z * q)};
		auto it = vistos.find(k);
		if (it == vistos.end()) {
			it = vistos.emplace(k, (int)p.size()).first;
			p.push_back(m.p[i]);
		}
		de[i] = it->second;
	}
	for (auto &t : m.f) {
		array<int, 3> g{de[t[0]], de[t[1]], de[t[2]]};
		f.push_back(g);
	}
}

// --------------------------------------------------------------- redução por quádricas
struct Q {
	double a[10] = {0};
	void plano(V n, double d, double w) {
		double v[4] = {n.x, n.y, n.z, d};
		int k = 0;
		for (int i = 0; i < 4; i++)
			for (int j = i; j < 4; j++) a[k++] += w * v[i] * v[j];
	}
	Q &operator+=(const Q &o) { for (int i = 0; i < 10; i++) a[i] += o.a[i]; return *this; }
	double erro(V p) const {
		return a[0] * p.x * p.x + 2 * a[1] * p.x * p.y + 2 * a[2] * p.x * p.z + 2 * a[3] * p.x + a[4] * p.y * p.y +
			2 * a[5] * p.y * p.z + 2 * a[6] * p.y + a[7] * p.z * p.z + 2 * a[8] * p.z + a[9];
	}
	bool melhor(V &p) const {
		double m[3][3] = {{a[0], a[1], a[2]}, {a[1], a[4], a[5]}, {a[2], a[5], a[7]}};
		double b[3] = {-a[3], -a[6], -a[8]};
		double det = m[0][0] * (m[1][1] * m[2][2] - m[1][2] * m[2][1]) - m[0][1] * (m[1][0] * m[2][2] - m[1][2] * m[2][0]) +
			m[0][2] * (m[1][0] * m[2][1] - m[1][1] * m[2][0]);
		double tr = m[0][0] + m[1][1] + m[2][2];
		if (fabs(det) < 1e-4 * tr * tr * tr / 27) return false;
		auto d3 = [&](int c) {
			double k[3][3];
			for (int i = 0; i < 3; i++)
				for (int j = 0; j < 3; j++) k[i][j] = j == c ? b[i] : m[i][j];
			return k[0][0] * (k[1][1] * k[2][2] - k[1][2] * k[2][1]) - k[0][1] * (k[1][0] * k[2][2] - k[1][2] * k[2][0]) +
				k[0][2] * (k[1][0] * k[2][1] - k[1][1] * k[2][0]);
		};
		p = {d3(0) / det, d3(1) / det, d3(2) / det};
		return true;
	}
};

static double peso_visto(V n) {
	double w = 1;
	if (n.y < -0.55) w = min(w, FUNDO);
	if (n.z < -0.6) w = min(w, COSTAS);
	return w;
}

// lascas soltas: as miúdas saem (viravam triângulos boiando) e as outras guardam faces para continuar sendo pedra
static const double LASCA = 0.035;
static const int LASCA_FACES = 8;

static void reduzir(vector<V> &p, vector<array<int, 3>> &f, int alvo, double diag) {
	int nv = p.size();
	vector<int> ilha(nv);
	iota(ilha.begin(), ilha.end(), 0);
	function<int(int)> raiz = [&](int x) {
		while (ilha[x] != x) x = ilha[x] = ilha[ilha[x]];
		return x;
	};
	for (auto &t : f) ilha[raiz(t[1])] = raiz(t[0]), ilha[raiz(t[2])] = raiz(t[0]);
	map<int, Caixa> caixas;
	map<int, int> faces;
	for (auto &t : f)
		for (int v : t) caixas[raiz(v)].mais(p[v]);
	f.erase(remove_if(f.begin(), f.end(), [&](const array<int, 3> &t) { auto &c = caixas[raiz(t[0])]; return tam(c.b - c.a) < diag * LASCA; }), f.end());
	for (auto &t : f)
		if (t[0] != t[1] && t[1] != t[2] && t[0] != t[2]) faces[raiz(t[0])]++;
	vector<Q> q(nv);
	vector<vector<int>> de(nv);
	vector<char> vivo(f.size(), 1);
	int n = 0;
	map<pair<int, int>, vector<int>> arestas;
	for (int i = 0; i < (int)f.size(); i++) {
		auto &t = f[i];
		if (t[0] == t[1] || t[1] == t[2] || t[0] == t[2]) { vivo[i] = 0; continue; }
		n++;
		V c = cruz(p[t[1]] - p[t[0]], p[t[2]] - p[t[0]]);
		double area = tam(c) / 2;
		V nn = unit(c);
		double w = area * peso_visto(nn);
		for (int k = 0; k < 3; k++) {
			q[t[k]].plano(nn, -dot(nn, p[t[0]]), w);
			de[t[k]].push_back(i);
			arestas[{min(t[k], t[(k + 1) % 3]), max(t[k], t[(k + 1) % 3])}].push_back(i);
		}
	}
	// beira aberta: um plano de pé segura o contorno
	for (auto &a : arestas)
		if (a.second.size() == 1) {
			auto &t = f[a.second[0]];
			V nn = unit(cruz(p[t[1]] - p[t[0]], p[t[2]] - p[t[0]]));
			V e = p[a.first.second] - p[a.first.first];
			V m = unit(cruz(e, nn));
			double w = dot(e, e) * 3;
			q[a.first.first].plano(m, -dot(m, p[a.first.first]), w);
			q[a.first.second].plano(m, -dot(m, p[a.first.first]), w);
		}
	// pontas: o vértice mais longe para cada lado e para cima fica onde está (a silhueta e a caixa não encolhem); para
	// baixo só o mais fundo, senão os cantos do pé ficavam presos e viravam uma saia quadrada
	vector<char> ponta(nv, 0);
	for (int d = 0; d < 27; d++) {
		V r{double(d % 3 - 1), double(d / 3 % 3 - 1), double(d / 9 - 1)};
		if (r.y < 0 && (r.x != 0 || r.z != 0)) continue;
		int m = -1;
		for (int v = 0; v < nv; v++)
			if (!de[v].empty() && (m < 0 || dot(p[v], r) > dot(p[m], r))) m = v;
		if (m >= 0 && dot(r, r) > 0) ponta[m] = 1;
	}
	vector<int> versao(nv, 0);
	struct Item {
		double c;
		int a, b, va, vb;
		V p;
		bool operator<(const Item &o) const { return c > o.c; }
	};
	priority_queue<Item> fila;
	auto por = [&](int a, int b) {
		if (ponta[b]) swap(a, b);
		if (ponta[b]) return;
		Q s = q[a];
		s += q[b];
		V m;
		double c = 1e300;
		V alvo_p = p[a];
		double comp = tam(p[a] - p[b]);
		if (ponta[a])
			c = s.erro(p[a]);
		else if (s.melhor(m) && tam(m - (p[a] + p[b]) * 0.5) < comp * 1.5) {
			c = s.erro(m);
			alvo_p = m;
		} else
			for (V x : {p[a], p[b], (p[a] + p[b]) * 0.5}) {
				double e = s.erro(x);
				if (e < c) c = e, alvo_p = x;
			}
		// desempate: aresta curta primeiro (nas partes planas a malha fica por igual)
		c = max(c, 0.0) + comp * comp * comp * comp * 2e-4;
		fila.push({c, a, b, versao[a], versao[b], alvo_p});
	};
	auto vizinhos = [&](int v) {
		set<int> s;
		for (int i : de[v])
			if (vivo[i])
				for (int k : f[i])
					if (k != v) s.insert(k);
		return s;
	};
	// folhas e lâminas finas travam nas regras firmes antes do alvo: as voltas seguintes aceitam dobra e fiapo maiores
	static const double DOBRA[3] = {0.35, 0.0, -0.3}, FIAPO[3] = {0.06, 0.025, 0.01};
	for (int volta = 0; volta < 3 && n > alvo; volta++) {
	while (!fila.empty()) fila.pop();
	for (int v = 0; v < nv; v++)
		if (versao[v] >= 0)
			for (int k : vizinhos(v))
				if (k > v) por(v, k);
	while (n > alvo && !fila.empty()) {
		Item it = fila.top();
		fila.pop();
		if (versao[it.a] != it.va || versao[it.b] != it.vb) continue;
		int a = it.a, b = it.b;
		int &restam = faces[raiz(a)];
		if (restam <= LASCA_FACES) continue;
		// só se a dobra ficar limpa (no máximo dois vizinhos em comum)
		auto na = vizinhos(a), nb = vizinhos(b);
		int comum = 0;
		for (int k : na) comum += nb.count(k);
		if (comum > 2 + volta * 2) continue;
		// nenhum triângulo pode virar do avesso nem ficar em fiapo
		bool ruim = false;
		for (int v : {a, b})
			for (int i : de[v]) {
				if (!vivo[i]) continue;
				auto t = f[i];
				bool ta = t[0] == a || t[1] == a || t[2] == a, tb = t[0] == b || t[1] == b || t[2] == b;
				if (ta && tb) continue;
				V o[3], w[3];
				for (int k = 0; k < 3; k++) {
					o[k] = p[t[k]];
					w[k] = (t[k] == a || t[k] == b) ? it.p : p[t[k]];
				}
				V n0 = cruz(o[1] - o[0], o[2] - o[0]), n1 = cruz(w[1] - w[0], w[2] - w[0]);
				double l = max({dot(w[1] - w[0], w[1] - w[0]), dot(w[2] - w[1], w[2] - w[1]), dot(w[0] - w[2], w[0] - w[2])});
				if (dot(unit(n0), unit(n1)) < DOBRA[volta] || tam(n1) < l * FIAPO[volta]) { ruim = true; break; }
			}
		if (ruim) continue;
		p[a] = it.p;
		q[a] += q[b];
		versao[a]++;
		versao[b] = -1;
		for (int i : de[b]) {
			if (!vivo[i]) continue;
			auto &t = f[i];
			bool ta = t[0] == a || t[1] == a || t[2] == a;
			if (ta) { vivo[i] = 0; n--; restam--; continue; }
			for (int &k : t)
				if (k == b) k = a;
			de[a].push_back(i);
		}
		de[b].clear();
		vector<int> limpa;
		for (int i : de[a])
			if (vivo[i]) limpa.push_back(i);
		de[a] = limpa;
		for (int k : vizinhos(a)) por(min(a, k), max(a, k));
	}
	}
	vector<int> novo(nv, -1);
	vector<V> pp;
	vector<array<int, 3>> ff;
	for (size_t i = 0; i < f.size(); i++)
		if (vivo[i]) {
			auto t = f[i];
			for (int &k : t) {
				if (novo[k] < 0) { novo[k] = pp.size(); pp.push_back(p[k]); }
				k = novo[k];
			}
			ff.push_back(t);
		}
	p = pp;
	f = ff;
}

// --------------------------------------------------------------- árvore de caixas da malha cheia
struct Arvore {
	struct No { Caixa c; int e, d, ini, fim; };
	vector<No> nos;
	vector<int> ordem;
	const vector<V> *p;
	const vector<array<int, 3>> *f;
	int montar(int i, int j) {
		int k = nos.size();
		nos.push_back({});
		Caixa c;
		for (int q = i; q < j; q++)
			for (int v : (*f)[ordem[q]]) c.mais((*p)[v]);
		nos[k].c = c;
		nos[k].ini = i, nos[k].fim = j, nos[k].e = nos[k].d = -1;
		if (j - i <= 4) return k;
		V t = c.b - c.a;
		int eixo = t.x > t.y ? (t.x > t.z ? 0 : 2) : (t.y > t.z ? 1 : 2);
		auto meio = [&](int q) {
			auto &g = (*f)[q];
			V s = (*p)[g[0]] + (*p)[g[1]] + (*p)[g[2]];
			return eixo == 0 ? s.x : eixo == 1 ? s.y : s.z;
		};
		int m = (i + j) / 2;
		nth_element(ordem.begin() + i, ordem.begin() + m, ordem.begin() + j, [&](int a, int b) { return meio(a) < meio(b); });
		int e = montar(i, m), d = montar(m, j);
		nos[k].e = e, nos[k].d = d;
		return k;
	}
	void fazer(const vector<V> &pp, const vector<array<int, 3>> &ff) {
		p = &pp, f = &ff;
		ordem.resize(ff.size());
		iota(ordem.begin(), ordem.end(), 0);
		montar(0, ff.size());
	}
	// choque mais perto na reta o + t*d, 0 < t < alcance; `lado` = 1 só face de frente para -d... 0 = qualquer
	bool raio(V o, V d, double alcance, const function<bool(int, double, double, double)> &aceita, int &tri, double &t, double &u, double &v) const {
		double inv[3] = {1 / d.x, 1 / d.y, 1 / d.z};
		int pilha[64], s = 0;
		pilha[s++] = 0;
		bool achou = false;
		t = alcance;
		while (s) {
			const No &n = nos[pilha[--s]];
			double t0 = 0, t1 = t;
			const double oo[3] = {o.x, o.y, o.z}, ca[3] = {n.c.a.x, n.c.a.y, n.c.a.z}, cb[3] = {n.c.b.x, n.c.b.y, n.c.b.z};
			bool fora = false;
			for (int k = 0; k < 3; k++) {
				double x = (ca[k] - oo[k]) * inv[k], y = (cb[k] - oo[k]) * inv[k];
				if (x > y) swap(x, y);
				t0 = max(t0, x), t1 = min(t1, y);
				if (!(t0 <= t1 + 1e-12)) { fora = true; break; }
			}
			if (fora) continue;
			if (n.e >= 0) { pilha[s++] = n.e; pilha[s++] = n.d; continue; }
			for (int q = n.ini; q < n.fim; q++) {
				auto &g = (*f)[ordem[q]];
				V a = (*p)[g[0]], e1 = (*p)[g[1]] - a, e2 = (*p)[g[2]] - a;
				V h = cruz(d, e2);
				double det = dot(e1, h);
				if (fabs(det) < 1e-18) continue;
				V w = o - a;
				double uu = dot(w, h) / det;
				if (uu < -1e-9 || uu > 1 + 1e-9) continue;
				V c = cruz(w, e1);
				double vv = dot(d, c) / det;
				if (vv < -1e-9 || uu + vv > 1 + 1e-9) continue;
				double tt = dot(e2, c) / det;
				if (tt <= 1e-9 || tt >= t) continue;
				if (!aceita(ordem[q], tt, uu, vv)) continue;
				t = tt, tri = ordem[q], u = uu, v = vv, achou = true;
			}
		}
		return achou;
	}
	static double d2caixa(const Caixa &c, V q) {
		double x = max({c.a.x - q.x, 0.0, q.x - c.b.x}), y = max({c.a.y - q.y, 0.0, q.y - c.b.y}), z = max({c.a.z - q.z, 0.0, q.z - c.b.z});
		return x * x + y * y + z * z;
	}
	static V no_tri(V q, V a, V b, V c, double &u, double &v) {
		V ab = b - a, ac = c - a, ap = q - a;
		double d1 = dot(ab, ap), d2 = dot(ac, ap);
		if (d1 <= 0 && d2 <= 0) { u = v = 0; return a; }
		V bp = q - b;
		double d3 = dot(ab, bp), d4 = dot(ac, bp);
		if (d3 >= 0 && d4 <= d3) { u = 1, v = 0; return b; }
		double vc = d1 * d4 - d3 * d2;
		if (vc <= 0 && d1 >= 0 && d3 <= 0) { u = d1 / (d1 - d3), v = 0; return a + ab * u; }
		V cp = q - c;
		double d5 = dot(ab, cp), d6 = dot(ac, cp);
		if (d6 >= 0 && d5 <= d6) { u = 0, v = 1; return c; }
		double vb = d5 * d2 - d1 * d6;
		if (vb <= 0 && d2 >= 0 && d6 <= 0) { u = 0, v = d2 / (d2 - d6); return a + ac * v; }
		double va = d3 * d6 - d5 * d4;
		if (va <= 0 && d4 - d3 >= 0 && d5 - d6 >= 0) { double w = (d4 - d3) / ((d4 - d3) + (d5 - d6)); u = 1 - w, v = w; return b + (c - b) * w; }
		double k = 1 / (va + vb + vc);
		u = vb * k, v = vc * k;
		return a + ab * u + ac * v;
	}
	void perto(V q, const function<bool(int)> &aceita, int &tri, double &u, double &v, double &d2) const {
		d2 = 1e300;
		tri = -1;
		int pilha[64], s = 0;
		pilha[s++] = 0;
		while (s) {
			const No &n = nos[pilha[--s]];
			if (d2caixa(n.c, q) >= d2) continue;
			if (n.e >= 0) {
				double a = d2caixa(nos[n.e].c, q), b = d2caixa(nos[n.d].c, q);
				if (a < b) pilha[s++] = n.d, pilha[s++] = n.e;
				else pilha[s++] = n.e, pilha[s++] = n.d;
				continue;
			}
			for (int k = n.ini; k < n.fim; k++) {
				if (!aceita(ordem[k])) continue;
				auto &g = (*f)[ordem[k]];
				double uu, vv;
				V r = no_tri(q, (*p)[g[0]], (*p)[g[1]], (*p)[g[2]], uu, vv) - q;
				double d = dot(r, r);
				if (d < d2) d2 = d, tri = ordem[k], u = uu, v = vv;
			}
		}
	}
};

// quanto céu se vê de um ponto da pedra (0 = fechado, 1 = aberto); `vez` roda o leque, para o erro não formar desenho
static double ceu(const Arvore &arv, V p, V n, double diag, int vez) {
	V t = unit(cruz(fabs(n.y) < 0.9 ? V{0, 1, 0} : V{1, 0, 0}, n)), bb = cruz(n, t);
	int livre = 0;
	const int N = 96;
	for (int k = 0; k < N; k++) {
		double r = sqrt((k + 0.5) / N), f = k * 2.399963229728653 + vez;
		V d = t * (r * cos(f)) + bb * (r * sin(f)) + n * sqrt(1 - r * r);
		int tr;
		double tt, u, v;
		if (!arv.raio(p + n * (diag * 2e-3), d, diag * 0.35, [](int, double, double, double) { return true; }, tr, tt, u, v)) livre++;
	}
	return double(livre) / N;
}

// --------------------------------------------------------------- casca fechada
// Pedra que veio em cacos soltos, com frestas entre eles: a redução abria cada fresta num buraco e a pedra ficava oca.
// Aqui ela é refeita numa casca inteira. Um ponto está dentro quando a pedra cobre 40% do que se vê dali (o
// ângulo sólido), conta que uma fresta quase não muda; a casca passa entre os de dentro e os de fora, numa grade de
// passo `FECHA` (fração da diagonal), e depois assenta na pedra. Em pedra de casca dupla só conta a parede que vê mais
// céu: com as duas a conta dava zero no miolo.
static void embrulhar(const Arvore &arv, Caixa cx, double diag, vector<V> &p, vector<array<int, 3>> &f) {
	const vector<V> &pp = *arv.p;
	const vector<array<int, 3>> &ff = *arv.f;
	vector<V> meio, nn;
	vector<double> ve;
	for (auto &g : ff) {
		meio.push_back((pp[g[0]] + pp[g[1]] + pp[g[2]]) * (1 / 3.0)), nn.push_back(unit(cruz(pp[g[1]] - pp[g[0]], pp[g[2]] - pp[g[0]])));
		ve.push_back(ceu(arv, meio.back(), nn.back(), diag, ve.size()));
	}
	vector<array<int, 3>> de_fora;
	for (int i = 0; i < (int)ff.size(); i++) {
		int par;
		double t, u, v;
		auto avesso = [&](int k, double, double, double) { return dot(nn[k], nn[i]) < -0.3; };
		if (!arv.raio(meio[i] + nn[i] * (diag * 1e-3), nn[i] * -1, diag * 0.06, avesso, par, t, u, v) || ve[i] >= ve[par]) de_fora.push_back(ff[i]);
	}
	const double h = diag * FECHA;
	const V o = cx.a - V{1.5 * h, 1.5 * h, 1.5 * h};
	const int n[3] = {(int)ceil((cx.b.x - o.x) / h) + 2, (int)ceil((cx.b.y - o.y) / h) + 2, (int)ceil((cx.b.z - o.z) / h) + 2};
	auto no = [&](int x, int y, int z) { return (size_t(z) * n[1] + y) * n[0] + x; };
	vector<float> d(size_t(n[0]) * n[1] * n[2]); // maior que 0 = fora
	em_paralelo(n[2], [&](int z) {
		vector<V> r(pp.size());
		vector<double> t(pp.size());
		for (int y = 0; y < n[1]; y++)
			for (int x = 0; x < n[0]; x++) {
				V q = o + V{x * h, y * h, z * h};
				for (size_t i = 0; i < pp.size(); i++) r[i] = pp[i] - q, t[i] = tam(r[i]);
				double s = 0;
				for (auto &g : de_fora) {
					V a = r[g[0]], b = r[g[1]], c = r[g[2]];
					double ta = t[g[0]], tb = t[g[1]], tc = t[g[2]];
					s += atan2(dot(a, cruz(b, c)), ta * tb * tc + dot(a, b) * tc + dot(b, c) * ta + dot(c, a) * tb);
				}
				d[no(x, y, z)] = 0.4 - s / (2 * M_PI);
			}
	});
	// um vértice por cubo atravessado, no meio dos cruzamentos; um quadrado por aresta atravessada
	p.clear(), f.clear();
	vector<int> dono(d.size(), -1);
	for (int z = 0; z + 1 < n[2]; z++)
		for (int y = 0; y + 1 < n[1]; y++)
			for (int x = 0; x + 1 < n[0]; x++) {
				V s;
				int q = 0;
				for (int a = 0; a < 8; a++)
					for (int b : {a | 1, a | 2, a | 4}) {
						if (b == a) continue;
						V pa{double(a & 1), double(a >> 1 & 1), double(a >> 2)}, pb{double(b & 1), double(b >> 1 & 1), double(b >> 2)};
						double da = d[no(x + (a & 1), y + (a >> 1 & 1), z + (a >> 2))], db = d[no(x + (b & 1), y + (b >> 1 & 1), z + (b >> 2))];
						if ((da > 0) != (db > 0)) s += pa + (pb - pa) * (da / (da - db)), q++;
					}
				if (!q) continue;
				dono[no(x, y, z)] = p.size();
				p.push_back(o + (V{double(x), double(y), double(z)} + s * (1.0 / q)) * h);
			}
	for (int z = 1; z + 1 < n[2]; z++)
		for (int y = 1; y + 1 < n[1]; y++)
			for (int x = 1; x + 1 < n[0]; x++)
				for (int e = 0; e < 3; e++) {
					bool a = d[no(x, y, z)] > 0;
					if (a == (d[no(x + (e == 0), y + (e == 1), z + (e == 2))] > 0)) continue;
					auto vert = [&](int i, int j) { return dono[e == 0 ? no(x, y + i, z + j) : e == 1 ? no(x + j, y, z + i) : no(x + i, y + j, z)]; };
					int q[4] = {vert(-1, -1), vert(0, -1), vert(0, 0), vert(-1, 0)};
					if (a) swap(q[1], q[3]);
					f.push_back({q[0], q[1], q[2]}), f.push_back({q[0], q[2], q[3]});
				}
	for (V &v : p) {
		int t;
		double a, b, d2;
		arv.perto(v, [](int) { return true; }, t, a, b, d2);
		if (d2 < h * h * 3) v = pp[ff[t][0]] * (1 - a - b) + pp[ff[t][1]] * a + pp[ff[t][2]] * b;
	}
	// os que caíram no mesmo ponto viram um só
	Malha m;
	m.p.swap(p), m.f.swap(f);
	vector<int> de;
	juntar(m, diag, p, f, de);
}

// --------------------------------------------------------------- retalhos
struct Retalho {
	vector<int> f;
	V n, a, b;             // normal média e os eixos u e v no espaço da pedra
	double x0 = 0, y0 = 0; // canto do retalho nesses eixos
	double larg = 0, alt = 0, dens = 1;
	int px = 0, py = 0;    // lugar no atlas (texels, já com a folga)
	bool deitado = false;
};
static vector<V> pl;
static vector<array<int, 3>> fl;
static vector<V> nf;
static vector<double> af;
static vector<array<int, 3>> viz; // vizinho de cada face por aresta (-1 = beira)

static void preparar_faces() {
	nf.resize(fl.size()), af.resize(fl.size()), viz.assign(fl.size(), {-1, -1, -1});
	map<pair<int, int>, pair<int, int>> a;
	for (int i = 0; i < (int)fl.size(); i++) {
		auto &t = fl[i];
		V c = cruz(pl[t[1]] - pl[t[0]], pl[t[2]] - pl[t[0]]);
		nf[i] = unit(c), af[i] = tam(c) / 2;
		for (int k = 0; k < 3; k++) {
			pair<int, int> e{min(t[k], t[(k + 1) % 3]), max(t[k], t[(k + 1) % 3])};
			auto it = a.find(e);
			if (it == a.end())
				a[e] = {i, k};
			else if (it->second.first >= 0) {
				viz[i][k] = it->second.first;
				viz[it->second.first][it->second.second] = i;
				it->second.first = -1;
			}
		}
	}
}
static V media_n(const vector<int> &f) {
	V s;
	for (int i : f) s += nf[i] * af[i];
	return unit(s);
}

static void crescer(vector<int> &dono, vector<Retalho> &rs, double lim, double dobra) {
	vector<int> ordem(fl.size());
	iota(ordem.begin(), ordem.end(), 0);
	sort(ordem.begin(), ordem.end(), [](int a, int b) { return af[a] > af[b]; });
	for (int s : ordem) {
		if (dono[s] >= 0) continue;
		int k = rs.size();
		rs.push_back({});
		V soma = nf[s] * af[s];
		priority_queue<pair<double, int>> fila;
		auto por = [&](int i) {
			for (int v : viz[i])
				if (v >= 0 && dono[v] < 0 && dot(nf[v], nf[i]) > dobra) fila.push({dot(nf[v], unit(soma)), v});
		};
		dono[s] = k;
		rs[k].f.push_back(s);
		por(s);
		while (!fila.empty()) {
			auto [c, i] = fila.top();
			fila.pop();
			if (dono[i] >= 0) continue;
			double d = dot(nf[i], unit(soma));
			if (d < c - 0.02) { fila.push({d, i}); continue; }
			if (d < lim) break;
			dono[i] = k;
			rs[k].f.push_back(i);
			soma += nf[i] * af[i];
			por(i);
		}
		rs[k].n = media_n(rs[k].f);
	}
}

static void refazer(vector<int> &dono, vector<Retalho> &rs) {
	// assentar: cada retalho recomeça da face mais parecida com a média dele e todos crescem juntos
	for (int volta = 0; volta < 6; volta++) {
		priority_queue<tuple<double, int, int>> fila;
		vector<int> novo(fl.size(), -1);
		for (int k = 0; k < (int)rs.size(); k++) {
			if (rs[k].f.empty()) continue;
			int m = rs[k].f[0];
			double mc = -2;
			for (int i : rs[k].f) {
				double c = dot(nf[i], rs[k].n);
				if (c > mc) mc = c, m = i;
			}
			fila.push({2, m, k});
		}
		while (!fila.empty()) {
			auto [c, i, k] = fila.top();
			fila.pop();
			if (novo[i] >= 0) continue;
			novo[i] = k;
			for (int v : viz[i])
				if (v >= 0 && novo[v] < 0) fila.push({dot(nf[v], rs[k].n) + 0.15 * dot(nf[v], nf[i]), v, k});
		}
		for (auto &r : rs) r.f.clear();
		for (int i = 0; i < (int)fl.size(); i++)
			if (novo[i] >= 0) rs[novo[i]].f.push_back(i);
		for (auto &r : rs)
			if (!r.f.empty()) r.n = media_n(r.f);
		dono = novo;
	}
}

static void eixos(Retalho &r) {
	V ref = fabs(r.n.y) < 0.9 ? V{0, 1, 0} : V{0, 0, 1};
	V a0 = unit(cruz(ref, r.n)), b0 = cruz(r.n, a0);
	double melhor = 1e300;
	for (int g = 0; g < 90; g += 3) {
		double c = cos(g * M_PI / 180), s = sin(g * M_PI / 180);
		V a = a0 * c + b0 * s, b = b0 * c - a0 * s;
		double x0 = 1e300, x1 = -1e300, y0 = 1e300, y1 = -1e300;
		for (int i : r.f)
			for (int v : fl[i]) {
				double x = dot(pl[v], a), y = -dot(pl[v], b);
				x0 = min(x0, x), x1 = max(x1, x), y0 = min(y0, y), y1 = max(y1, y);
			}
		if ((x1 - x0) * (y1 - y0) < melhor) {
			melhor = (x1 - x0) * (y1 - y0);
			r.a = a, r.b = b, r.x0 = x0, r.y0 = y0, r.larg = x1 - x0, r.alt = y1 - y0;
		}
	}
}

// o retalho projetado passa por cima dele mesmo?
static double sobreposto(const Retalho &r) {
	double e = 160.0 / max(r.larg, r.alt);
	int w = (int)ceil(r.larg * e) + 2, h = (int)ceil(r.alt * e) + 2;
	vector<uint8_t> m(w * h, 0);
	int tudo = 0, dois = 0;
	for (int i : r.f) {
		double x[3], y[3];
		for (int k = 0; k < 3; k++) x[k] = (dot(pl[fl[i][k]], r.a) - r.x0) * e, y[k] = (-dot(pl[fl[i][k]], r.b) - r.y0) * e;
		double d = (x[1] - x[0]) * (y[2] - y[0]) - (x[2] - x[0]) * (y[1] - y[0]);
		if (fabs(d) < 1e-12) continue;
		int ax = max(0, (int)floor(min({x[0], x[1], x[2]}))), bx = min(w - 1, (int)ceil(max({x[0], x[1], x[2]})));
		int ay = max(0, (int)floor(min({y[0], y[1], y[2]}))), by = min(h - 1, (int)ceil(max({y[0], y[1], y[2]})));
		for (int py = ay; py <= by; py++)
			for (int px = ax; px <= bx; px++) {
				double qx = px + 0.5, qy = py + 0.5;
				double u = ((qx - x[0]) * (y[2] - y[0]) - (x[2] - x[0]) * (qy - y[0])) / d;
				double v = ((x[1] - x[0]) * (qy - y[0]) - (qx - x[0]) * (y[1] - y[0])) / d;
				if (u < 0.02 || v < 0.02 || u + v > 0.98) continue;
				if (m[py * w + px]++) dois++;
				tudo++;
			}
	}
	return tudo ? double(dois) / tudo : 0;
}

static vector<vector<int>> pedacos(const vector<int> &f) {
	set<int> falta(f.begin(), f.end());
	vector<vector<int>> r;
	while (!falta.empty()) {
		vector<int> p, pilha{*falta.begin()};
		falta.erase(falta.begin());
		while (!pilha.empty()) {
			int i = pilha.back();
			pilha.pop_back();
			p.push_back(i);
			for (int v : viz[i])
				if (v >= 0 && falta.erase(v)) pilha.push_back(v);
		}
		r.push_back(p);
	}
	return r;
}

static vector<Retalho> retalhar() {
	vector<int> dono(fl.size(), -1);
	vector<Retalho> rs;
	crescer(dono, rs, cos(48 * M_PI / 180), cos(70 * M_PI / 180));
	double total = accumulate(af.begin(), af.end(), 0.0);
	// migalhas entram no vizinho mais parecido; depois todos se assentam
	for (int volta = 0; volta < 3; volta++) {
		for (int k = 0; k < (int)rs.size(); k++) {
			double ar = 0;
			for (int i : rs[k].f) ar += af[i];
			if (rs[k].f.empty() || (ar > total * 0.006 && rs[k].f.size() > 3)) continue;
			int m = -1;
			double mc = 0.35;
			for (int i : rs[k].f)
				for (int v : viz[i])
					if (v >= 0 && dono[v] != k) {
						double pior = 1;
						for (int g : rs[k].f) pior = min(pior, dot(nf[g], rs[dono[v]].n));
						if (pior > mc) mc = pior, m = dono[v];
					}
			if (m < 0) continue;
			for (int i : rs[k].f) dono[i] = m, rs[m].f.push_back(i);
			rs[k].f.clear();
			rs[m].n = media_n(rs[m].f);
		}
		rs.erase(remove_if(rs.begin(), rs.end(), [](const Retalho &r) { return r.f.empty(); }), rs.end());
		for (int k = 0; k < (int)rs.size(); k++)
			for (int i : rs[k].f) dono[i] = k;
		if (volta < 2) refazer(dono, rs);
	}
	// o que ficou torto demais para o plano do retalho, ou que passa por cima dele mesmo, vira retalho próprio
	vector<Retalho> bons;
	vector<vector<int>> fila;
	for (auto &r : rs) fila.push_back(r.f);
	while (!fila.empty()) {
		vector<int> f = fila.back();
		fila.pop_back();
		auto ps = pedacos(f);
		if (ps.size() > 1) { for (auto &p : ps) fila.push_back(p); continue; }
		Retalho r;
		r.f = f, r.n = media_n(f);
		vector<int> dentro, fora;
		for (int i : f) (dot(nf[i], r.n) > cos(68 * M_PI / 180) ? dentro : fora).push_back(i);
		if (!fora.empty() && !dentro.empty()) { fila.push_back(dentro), fila.push_back(fora); continue; }
		eixos(r);
		if (f.size() > 2 && sobreposto(r) > 0.004) {
			// parte ao meio no lado mais comprido
			vector<pair<double, int>> o;
			V e = r.larg > r.alt ? r.a : r.b;
			for (int i : f) o.push_back({dot(pl[fl[i][0]] + pl[fl[i][1]] + pl[fl[i][2]], e), i});
			sort(o.begin(), o.end());
			vector<int> x, y;
			for (size_t i = 0; i < o.size(); i++) (i < o.size() / 2 ? x : y).push_back(o[i].second);
			fila.push_back(x), fila.push_back(y);
			continue;
		}
		r.dens = r.n.y < -0.6 ? 0.45 : (r.n.z < -0.7 && COSTAS < 1 ? 0.7 : 1);
		bons.push_back(r);
	}
	return bons;
}

// --------------------------------------------------------------- atlas
static const int CELULA = 2;
static double d_seg(double x, double y, double ax, double ay, double bx, double by) {
	double dx = bx - ax, dy = by - ay, t = ((x - ax) * dx + (y - ay) * dy) / max(dx * dx + dy * dy, 1e-12);
	t = min(1.0, max(0.0, t));
	return hypot(ax + dx * t - x, ay + dy * t - y);
}
static void no_atlas(const Retalho &r, double esc, V p, double &x, double &y) {
	double u = (dot(p, r.a) - r.x0) * esc * r.dens, v = (-dot(p, r.b) - r.y0) * esc * r.dens;
	if (r.deitado) { double t = u; u = v, v = r.larg * esc * r.dens - t; }
	x = u + r.px, y = v + r.py;
}
static bool encaixar(vector<Retalho> &rs, double esc, int folga) {
	int g = LADO / CELULA, pal = (g + 63) / 64;
	vector<uint64_t> cheio(size_t(g) * (pal + 1), 0);
	vector<int> ordem(rs.size());
	iota(ordem.begin(), ordem.end(), 0);
	sort(ordem.begin(), ordem.end(), [&](int a, int b) { return max(rs[a].larg, rs[a].alt) * rs[a].dens > max(rs[b].larg, rs[b].alt) * rs[b].dens; });
	for (int k : ordem) {
		Retalho &r = rs[k];
		bool ok = false;
		int melhor_y = 1 << 30, melhor_x = 0;
		bool melhor_d = false;
		vector<uint64_t> melhor_m;
		int mw = 0, mh = 0;
		for (int d = 0; d < 2; d++) {
			r.deitado = d, r.px = r.py = folga;
			int w = (int)ceil((d ? r.alt : r.larg) * esc * r.dens) + 2 * folga + 1, h = (int)ceil((d ? r.larg : r.alt) * esc * r.dens) + 2 * folga + 1;
			int cw = (w + CELULA - 1) / CELULA, ch = (h + CELULA - 1) / CELULA;
			if (cw > g || ch > g) continue;
			int pw = (cw + 63) / 64;
			vector<uint64_t> m(size_t(ch) * pw, 0);
			for (int i : r.f) {
				double x[3], y[3];
				for (int q = 0; q < 3; q++) no_atlas(r, esc, pl[fl[i][q]], x[q], y[q]);
				int ax = max(0, (int)floor((min({x[0], x[1], x[2]}) - folga) / CELULA)), bx = min(cw - 1, (int)ceil((max({x[0], x[1], x[2]}) + folga) / CELULA));
				int ay = max(0, (int)floor((min({y[0], y[1], y[2]}) - folga) / CELULA)), by = min(ch - 1, (int)ceil((max({y[0], y[1], y[2]}) + folga) / CELULA));
				double s = (x[1] - x[0]) * (y[2] - y[0]) - (x[2] - x[0]) * (y[1] - y[0]);
				for (int cy = ay; cy <= by; cy++)
					for (int cx = ax; cx <= bx; cx++) {
						double qx = (cx + 0.5) * CELULA, qy = (cy + 0.5) * CELULA;
						bool den = true;
						double dist = 1e300;
						for (int q = 0; q < 3; q++) {
							int o = (q + 1) % 3;
							double e = (x[o] - x[q]) * (qy - y[q]) - (y[o] - y[q]) * (qx - x[q]);
							if (e * s < 0) den = false;
							dist = min(dist, d_seg(qx, qy, x[q], y[q], x[o], y[o]));
						}
						if (den || dist < folga * 0.5 + CELULA * 0.71) m[size_t(cy) * pw + cx / 64] |= 1ull << (cx % 64);
					}
			}
			for (int y = 0; y + ch <= g && y < melhor_y + (d ? 0 : 1); y++) {
				bool achou = false;
				for (int x = 0; x + cw <= g; x++) {
					bool bate = false;
					int s = x % 64, w0 = x / 64;
					for (int j = 0; j < ch && !bate; j++) {
						const uint64_t *l = &cheio[size_t(y + j) * (pal + 1) + w0], *c = &m[size_t(j) * pw];
						for (int q = 0; q < pw; q++) {
							if (l[q] & (c[q] << s)) { bate = true; break; }
							if (s && w0 + q + 1 <= pal && (l[q + 1] & (c[q] >> (64 - s)))) { bate = true; break; }
						}
					}
					if (!bate) {
						ok = achou = true;
						melhor_y = y, melhor_x = x, melhor_d = d, melhor_m = m, mw = pw, mh = ch;
						break;
					}
				}
				if (achou) break;
			}
		}
		if (!ok) return false;
		r.deitado = melhor_d;
		r.px = melhor_x * CELULA + folga, r.py = melhor_y * CELULA + folga;
		int s = melhor_x % 64, w0 = melhor_x / 64;
		for (int j = 0; j < mh; j++)
			for (int q = 0; q < mw; q++) {
				uint64_t c = melhor_m[size_t(j) * mw + q];
				uint64_t *l = &cheio[size_t(melhor_y + j) * (pal + 1) + w0];
				l[q] |= c << s;
				if (s && w0 + q + 1 <= pal) l[q + 1] |= c >> (64 - s);
			}
	}
	return true;
}

static double ruido(V p) {
	auto h = [](int x, int y, int z) {
		uint32_t n = uint32_t(x) * 73856093u ^ uint32_t(y) * 19349663u ^ uint32_t(z) * 83492791u;
		n = (n ^ (n >> 13)) * 1274126177u;
		return ((n ^ (n >> 16)) & 0xffff) / 65535.0;
	};
	int x = floor(p.x), y = floor(p.y), z = floor(p.z);
	double a = p.x - x, b = p.y - y, c = p.z - z;
	a = a * a * (3 - 2 * a), b = b * b * (3 - 2 * b), c = c * c * (3 - 2 * c);
	double r = 0;
	for (int i = 0; i < 8; i++)
		r += h(x + (i & 1), y + ((i >> 1) & 1), z + (i >> 2)) * ((i & 1) ? a : 1 - a) * (((i >> 1) & 1) ? b : 1 - b) * ((i >> 2) ? c : 1 - c);
	return r;
}

template <class T>
static void ler(FILE *a, T *d, size_t n) {
	if (fread(d, sizeof(T), n, a) != n) { fprintf(stderr, "entrada incompleta\n"); exit(1); }
}

int main(int argc, char **argv) {
	if (argc < 3) { fprintf(stderr, "uso: pedras_leves entrada saida [tris=] [lado=] [borda=] [fresta=] [oclusao=] [costas=] [fundo=] [ajuste=] [junta=] [fecha=]\n"); return 1; }
	for (int i = 3; i < argc; i++) {
		string s = argv[i];
		size_t e = s.find('=');
		string c = s.substr(0, e);
		double v = atof(s.c_str() + e + 1);
		if (c == "tris") ALVO = v;
		if (c == "lado") LADO = v;
		if (c == "borda") BORDA = v;
		if (c == "fresta") FRESTA = v;
		if (c == "oclusao") OCLUSAO = v;
		if (c == "costas") COSTAS = v;
		if (c == "fundo") FUNDO = v;
		if (c == "ajuste") AJUSTE = v;
		if (c == "junta") JUNTA = v;
		if (c == "fecha") FECHA = v;
	}
	FILE *a = fopen(argv[1], "rb");
	if (!a) { fprintf(stderr, "sem entrada\n"); return 1; }
	int cab[6];
	ler(a, cab, 6); // vértices, triângulos, largura e altura da cor, largura e altura do relevo (0 = sem)
	cheia.p.resize(cab[0]), cheia.n.resize(cab[0]), cheia.uv.resize(cab[0]), cheia.f.resize(cab[1]);
	vector<float> b(size_t(cab[0]) * 8);
	ler(a, b.data(), b.size());
	for (int i = 0; i < cab[0]; i++) {
		float *c = &b[size_t(i) * 8];
		cheia.p[i] = {c[0], c[1], c[2]}, cheia.n[i] = unit({c[3], c[4], c[5]}), cheia.uv[i] = {c[6], c[7]};
	}
	ler(a, (int *)cheia.f.data(), size_t(cab[1]) * 3);
	cor.w = cab[2], cor.h = cab[3], cor.d.resize(size_t(cab[2]) * cab[3] * 3);
	ler(a, cor.d.data(), cor.d.size());
	relevo.w = cab[4], relevo.h = cab[5], relevo.d.resize(size_t(cab[4]) * cab[5] * 3);
	if (cab[4]) ler(a, relevo.d.data(), relevo.d.size());
	fclose(a);

	Caixa cx;
	for (V p : cheia.p) cx.mais(p);
	double diag = tam(cx.b - cx.a);
	vector<V> pw;
	vector<array<int, 3>> fw;
	vector<int> de;
	juntar(cheia, diag, pw, fw, de);

	// medidas da pedra cheia por vértice: quina (curvatura) e fresta (oclusão)
	Arvore arv;
	arv.fazer(pw, fw);
	vector<V> nfw(fw.size());
	vector<V> nw(pw.size());
	vector<set<int>> vv(pw.size());
	for (size_t i = 0; i < fw.size(); i++) {
		auto &t = fw[i];
		V c = cruz(pw[t[1]] - pw[t[0]], pw[t[2]] - pw[t[0]]);
		nfw[i] = unit(c);
		for (int k = 0; k < 3; k++) {
			nw[t[k]] += c;
			if (t[k] != t[(k + 1) % 3]) vv[t[k]].insert(t[(k + 1) % 3]), vv[t[(k + 1) % 3]].insert(t[k]);
		}
	}
	for (V &n : nw) n = unit(n);
	vector<double> curva(pw.size()), ocl(pw.size());
	for (size_t i = 0; i < pw.size(); i++) {
		double s = 0, w = 0;
		for (int j : vv[i]) {
			V d = pw[j] - pw[i];
			double l = dot(d, d);
			if (l < 1e-18) continue;
			double k = sqrt(l);
			s += dot(nw[j] - nw[i], d) / l * k, w += k;
		}
		curva[i] = w > 0 ? s / w * diag : 0;
	}
	for (int volta = 0; volta < 2; volta++) {
		vector<double> c = curva;
		for (size_t i = 0; i < pw.size(); i++) {
			double s = curva[i] * 2, w = 2;
			for (int j : vv[i]) s += curva[j], w++;
			c[i] = s / w;
		}
		curva = c;
	}
	vector<double> ord = curva;
	sort(ord.begin(), ord.end());
	auto pct = [&](double q) { return ord[min(ord.size() - 1, size_t(q * ord.size()))]; };
	double q0 = max(pct(0.72), 0.5), q1 = max(pct(0.965), q0 + 1), fr0 = -min(pct(0.24), -0.5), fr1 = max(-pct(0.04), fr0 + 1);
	em_paralelo((pw.size() + 255) / 256, [&](int bl) {
		for (size_t i = size_t(bl) * 256; i < min(pw.size(), size_t(bl + 1) * 256); i++) {
			ocl[i] = ceu(arv, pw[i], nw[i], diag, i);
		}
	});

	pl = pw, fl = fw;
	if (FECHA > 0) embrulhar(arv, cx, diag, pl, fl);
	reduzir(pl, fl, ALVO, diag);
	// volume: a redução alisa as saliências e a peça murcha. Cada vértice anda na normal dele a distância média até a
	// superfície cheia em volta
	for (int volta = 0; volta < AJUSTE; volta++) {
		vector<V> nv(pl.size());
		vector<double> s(pl.size(), 0), w(pl.size(), 0);
		for (auto &t : fl) {
			V c = cruz(pl[t[1]] - pl[t[0]], pl[t[2]] - pl[t[0]]);
			for (int v : t) nv[v] += c;
		}
		for (V &n : nv) n = unit(n);
		for (auto &t : fl) {
			V c = cruz(pl[t[1]] - pl[t[0]], pl[t[2]] - pl[t[0]]);
			double area = tam(c) / 2;
			V n = unit(c);
			const int N = 6;
			for (int i = 0; i < N; i++)
				for (int j = 0; i + j < N; j++) {
					double u = (i + 1 / 3.0) / N, v = (j + 1 / 3.0) / N, o = 1 - u - v;
					V p = pl[t[0]] * o + pl[t[1]] * u + pl[t[2]] * v;
					int t1, t2;
					double d1, d2, a1, a2;
					auto de_frente = [&](int f, double, double, double) { return dot(nfw[f], n) > 0.12; };
					bool r1 = arv.raio(p, n, diag * 0.03, de_frente, t1, d1, a1, a2), r2 = arv.raio(p, n * -1, diag * 0.03, de_frente, t2, d2, a1, a2);
					if (!r1 && !r2) continue;
					double d = r1 && (!r2 || d1 < d2) ? d1 : -d2;
					double k[3] = {o, u, v};
					for (int q = 0; q < 3; q++) s[t[q]] += d * k[q] * area, w[t[q]] += k[q] * area;
				}
		}
		Caixa antes;
		for (V p : pl) antes.mais(p);
		for (size_t i = 0; i < pl.size(); i++)
			if (w[i] > 0) {
				V p = pl[i] + nv[i] * (s[i] / w[i]);
				pl[i] = {min(antes.b.x, max(antes.a.x, p.x)), min(antes.b.y, max(antes.a.y, p.y)), min(antes.b.z, max(antes.a.z, p.z))};
			}
	}
	preparar_faces();
	vector<Retalho> rs = retalhar();
	double soma = 0;
	for (auto &r : rs)
		for (int i : r.f) soma += af[i] * r.dens * r.dens;
	int folga = max(3, LADO / 256);
	double esc = LADO * sqrt(0.85 / soma);
	int tentativas = 0;
	while (!encaixar(rs, esc, folga)) esc *= 0.97, tentativas++;

	// vértices finais: um por retalho e por grupo de luz (quina viva entre retalhos fica dura)
	vector<int> dono(fl.size());
	for (int k = 0; k < (int)rs.size(); k++)
		for (int i : rs[k].f) dono[i] = k;
	vector<vector<pair<int, int>>> em(pl.size());
	for (int i = 0; i < (int)fl.size(); i++)
		for (int k = 0; k < 3; k++) em[fl[i][k]].push_back({i, k});
	struct Vert { V p, n, t; double u, v; };
	vector<Vert> vs;
	vector<array<int, 3>> fs(fl.size());
	for (int v = 0; v < (int)pl.size(); v++) {
		auto &e = em[v];
		vector<int> pai(e.size());
		iota(pai.begin(), pai.end(), 0);
		function<int(int)> raiz = [&](int x) { return pai[x] == x ? x : pai[x] = raiz(pai[x]); };
		for (size_t i = 0; i < e.size(); i++)
			for (int k = 0; k < 3; k++) {
				int o = viz[e[i].first][k];
				if (o < 0) continue;
				auto &t = fl[e[i].first];
				if (t[k] != v && t[(k + 1) % 3] != v) continue;
				for (size_t j = 0; j < e.size(); j++)
					if (e[j].first == o && (dono[o] == dono[e[i].first] || dot(nf[o], nf[e[i].first]) > cos(38 * M_PI / 180))) pai[raiz(i)] = raiz(j);
			}
		map<int, V> normal;
		for (size_t i = 0; i < e.size(); i++) {
			auto &t = fl[e[i].first];
			int k = e[i].second;
			V x = unit(pl[t[(k + 1) % 3]] - pl[v]), y = unit(pl[t[(k + 2) % 3]] - pl[v]);
			normal[raiz(i)] += nf[e[i].first] * acos(min(1.0, max(-1.0, dot(x, y))));
		}
		map<pair<int, int>, int> feito;
		for (size_t i = 0; i < e.size(); i++) {
			pair<int, int> c{raiz(i), dono[e[i].first]};
			auto it = feito.find(c);
			if (it == feito.end()) {
				Vert w;
				w.p = pl[v], w.n = unit(normal[c.first]);
				Retalho &r = rs[c.second];
				if (dot(w.n, r.n) < 0.1) w.n = unit(w.n + r.n);
				no_atlas(r, esc, pl[v], w.u, w.v);
				// eixo u do atlas na pedra (deitado: o u do atlas é o -v do retalho)
				V eu = r.deitado ? r.b * -1 : r.a;
				w.t = unit(eu - w.n * dot(eu, w.n));
				it = feito.emplace(c, (int)vs.size()).first;
				vs.push_back(w);
			}
			fs[e[i].first][e[i].second] = it->second;
		}
	}

	// assar
	const int S = 2;
	vector<V> sc(size_t(LADO) * LADO), sn(size_t(LADO) * LADO);
	vector<float> sw(size_t(LADO) * LADO, 0), so(size_t(LADO) * LADO, 0);
	vector<vector<int>> faixa(LADO);
	for (int i = 0; i < (int)fs.size(); i++) {
		double y0 = min({vs[fs[i][0]].v, vs[fs[i][1]].v, vs[fs[i][2]].v}), y1 = max({vs[fs[i][0]].v, vs[fs[i][1]].v, vs[fs[i][2]].v});
		for (int y = max(0, (int)floor(y0)); y <= min(LADO - 1, (int)floor(y1)); y++) faixa[y].push_back(i);
	}
	atomic<long> perdidos(0), feitos(0);
	em_paralelo(LADO, [&](int y) {
		for (int i : faixa[y]) {
			const Vert &A = vs[fs[i][0]], &B = vs[fs[i][1]], &C = vs[fs[i][2]];
			double d = (B.u - A.u) * (C.v - A.v) - (C.u - A.u) * (B.v - A.v);
			if (fabs(d) < 1e-12) continue;
			int x0 = max(0, (int)floor(min({A.u, B.u, C.u}))), x1 = min(LADO - 1, (int)floor(max({A.u, B.u, C.u})));
			V bA = cruz(A.n, A.t), bB = cruz(B.n, B.t), bC = cruz(C.n, C.t);
			for (int x = x0; x <= x1; x++)
				for (int s = 0; s < S * S; s++) {
					double qx = x + (s % S + 0.5) / S, qy = y + (s / S + 0.5) / S;
					double u = ((qx - A.u) * (C.v - A.v) - (C.u - A.u) * (qy - A.v)) / d;
					double v = ((B.u - A.u) * (qy - A.v) - (qx - A.u) * (B.v - A.v)) / d;
					if (u < 0 || v < 0 || u + v > 1) continue;
					double w = 1 - u - v;
					V p = A.p * w + B.p * u + C.p * v;
					V n = unit(A.n * w + B.n * u + C.n * v), t = unit(A.t * w + B.t * u + C.t * v), bi = unit(bA * w + bB * u + bC * v);
					int t1 = -1, t2 = -1;
					double d1, u1, v1, d2, u2, v2;
					double alc = diag * 0.05;
					auto de_frente = [&](int f, double, double, double) { return dot(nfw[f], n) > 0.12; };
					bool r1 = arv.raio(p, n, alc, de_frente, t1, d1, u1, v1);
					bool r2 = arv.raio(p, n * -1, alc, de_frente, t2, d2, u2, v2);
					int tr;
					double hu, hv;
					if (r1 && (!r2 || d1 < d2)) tr = t1, hu = u1, hv = v1;
					else if (r2) tr = t2, hu = u2, hv = v2;
					else {
						double dd;
						arv.perto(p, [&](int f) { return dot(nfw[f], n) > 0.0; }, tr, hu, hv, dd);
						if (tr < 0) arv.perto(p, [](int) { return true; }, tr, hu, hv, dd);
						perdidos++;
					}
					feitos++;
					double hw = 1 - hu - hv;
					auto &g = cheia.f[tr];
					auto &gw = fw[tr];
					double tu = cheia.uv[g[0]][0] * hw + cheia.uv[g[1]][0] * hu + cheia.uv[g[2]][0] * hv;
					double tv = cheia.uv[g[0]][1] * hw + cheia.uv[g[1]][1] * hu + cheia.uv[g[2]][1] * hv;
					V nh = unit(cheia.n[g[0]] * hw + cheia.n[g[1]] * hu + cheia.n[g[2]] * hv);
					if (relevo.w) {
						V e1 = cheia.p[g[1]] - cheia.p[g[0]], e2 = cheia.p[g[2]] - cheia.p[g[0]];
						double a1 = cheia.uv[g[1]][0] - cheia.uv[g[0]][0], b1 = cheia.uv[g[1]][1] - cheia.uv[g[0]][1];
						double a2 = cheia.uv[g[2]][0] - cheia.uv[g[0]][0], b2 = cheia.uv[g[2]][1] - cheia.uv[g[0]][1];
						double dt = a1 * b2 - a2 * b1;
						if (fabs(dt) > 1e-16) {
							V du = (e1 * b2 - e2 * b1) * (1 / dt), dv = (e2 * a1 - e1 * a2) * (1 / dt);
							V th = unit(du - nh * dot(du, nh)), bh = cruz(nh, th);
							if (dot(bh, dv) > 0) bh = bh * -1; // verde para cima: contra o v da textura
							V m = amostra(relevo, tu, tv, false);
							m.z = sqrt(max(0.0, 1 - m.x * m.x - m.y * m.y));
							nh = unit(th * m.x + bh * m.y + nh * m.z);
						}
					}
					// normal da pedra cheia escrita nos eixos da malha leve (inversa: os eixos interpolados não são retos)
					V c1 = cruz(bi, n), c2 = cruz(n, t), c3 = cruz(t, bi);
					double det = dot(t, c1);
					V nt = unit(V{dot(nh, c1) / det, dot(nh, c2) / det, dot(nh, c3) / det});
					if (nt.z < 0.08) nt = unit(V{nt.x, nt.y, 0.08});
					V c = amostra(cor, tu, tv, true);
					double lum0 = c.x * 0.2126 + c.y * 0.7152 + c.z * 0.0722;
					double q = curva[gw[0]] * hw + curva[gw[1]] * hu + curva[gw[2]] * hv;
					double oc = ocl[gw[0]] * hw + ocl[gw[1]] * hu + ocl[gw[2]] * hv;
					double gasto = 0.35 + 0.65 * suave(0.3, 0.7, ruido(p * (9 / diag)) * 0.6 + ruido(p * (23 / diag)) * 0.4);
					double bo = suave(q0, q1, q) * gasto * BORDA, fr = suave(fr0, fr1, -q) * FRESTA;
					c = c * (1 - OCLUSAO * (1 - suave(0.15, 0.85, oc)));
					c = c * (1 - fr);
					c = V{c.x * (1 + bo * 1.08), c.y * (1 + bo), c.z * (1 + bo * 0.86)};
					size_t k = size_t(y) * LADO + x;
					sc[k] += c, sn[k] += nt, sw[k] += 1, so[k] += lum0;
				}
		}
	});
	double l0 = 0, l1 = 0;
	long cheios = 0;
	for (size_t k = 0; k < sw.size(); k++)
		if (sw[k] > 0) l0 += so[k] / sw[k], l1 += (sc[k].x * 0.2126 + sc[k].y * 0.7152 + sc[k].z * 0.0722) / sw[k], cheios++;
	double ganho = l0 / max(l1, 1e-9);

	// texels vazios: a cor do vizinho, para fora, e por fim a média (os mipmaps não puxam preto)
	vector<V> ic(sc.size()), in(sc.size());
	vector<char> tem(sc.size(), 0);
	V mc;
	for (size_t k = 0; k < sw.size(); k++)
		if (sw[k] > 0) ic[k] = sc[k] * (ganho / sw[k]), in[k] = unit(sn[k]), tem[k] = 1, mc += ic[k];
	mc = mc * (1.0 / max(1L, cheios));
	for (int volta = 0; volta < 24; volta++) {
		vector<size_t> novos;
		vector<pair<V, V>> val;
		for (int y = 0; y < LADO; y++)
			for (int x = 0; x < LADO; x++) {
				size_t k = size_t(y) * LADO + x;
				if (tem[k]) continue;
				V c, n;
				int q = 0;
				for (int j = -1; j <= 1; j++)
					for (int i = -1; i <= 1; i++) {
						int xx = x + i, yy = y + j;
						if (xx < 0 || yy < 0 || xx >= LADO || yy >= LADO) continue;
						size_t o = size_t(yy) * LADO + xx;
						if (tem[o]) c += ic[o], n += in[o], q++;
					}
				if (q) novos.push_back(k), val.push_back({c * (1.0 / q), unit(n)});
			}
		if (novos.empty()) break;
		for (size_t i = 0; i < novos.size(); i++) ic[novos[i]] = val[i].first, in[novos[i]] = val[i].second, tem[novos[i]] = 1;
	}
	vector<uint8_t> oc(sc.size() * 3), on(sc.size() * 3);
	for (size_t k = 0; k < sc.size(); k++) {
		V c = tem[k] ? ic[k] : mc, n = tem[k] ? in[k] : V{0, 0, 1};
		oc[k * 3] = srgb(c.x), oc[k * 3 + 1] = srgb(c.y), oc[k * 3 + 2] = srgb(c.z);
		on[k * 3] = lround((n.x * 0.5 + 0.5) * 255), on[k * 3 + 1] = lround((n.y * 0.5 + 0.5) * 255), on[k * 3 + 2] = lround((n.z * 0.5 + 0.5) * 255);
	}

	FILE *o = fopen(argv[2], "wb");
	int cs[3] = {(int)vs.size(), (int)fs.size(), LADO};
	fwrite(cs, 4, 3, o);
	for (auto &v : vs) {
		float x[12] = {(float)v.p.x, (float)v.p.y, (float)v.p.z, (float)v.n.x, (float)v.n.y, (float)v.n.z, (float)v.t.x, (float)v.t.y, (float)v.t.z, 1.f,
			(float)(v.u / LADO), (float)(v.v / LADO)};
		fwrite(x, 4, 12, o);
	}
	fwrite(fs.data(), 12, fs.size(), o);
	fwrite(oc.data(), 1, oc.size(), o);
	fwrite(on.data(), 1, on.size(), o);
	fclose(o);
	printf("%d -> %d triângulos, %d vértices, %d retalhos, atlas %.0f%% cheio (%d apertos), %.2f%% sem choque, ganho %.3f\n", (int)cheia.f.size(), (int)fs.size(), (int)vs.size(),
		(int)rs.size(), 100.0 * cheios / sw.size(), tentativas, 100.0 * perdidos / max(1L, (long)feitos), ganho);
	return 0;
}
