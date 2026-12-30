#[compute]
#version 450
// Tecido ao vivo da capa (scripts/capa_viva.gd). É a mesma conta da simulação de tecido do Blender em que o molde
// foi vestido (tools/blender/capa_tecido.py), num formato que cabe no quadro do jogo: pontos ligados por fios que não
// esticam, em passos bem curtos (XPBD), com peso, vento, ar parado que segura o pano e o corpo no caminho.
//
// Um despacho por capa, com um grupo só: a grade inteira fica na memória do grupo e os fios são resolvidos por
// cores (dois fios da mesma cor nunca dividem um ponto). Tudo no espaço do modelo: metros, +X esquerda dele,
// +Y cima, +Z frente. A velocidade guardada é a do mundo, escrita nos eixos do modelo: por isso a capa fica para trás
// quando o corpo arranca e passa da conta quando ele para.

const int G = 128;
layout(local_size_x = 128, local_size_y = 1, local_size_z = 1) in;

const int C = 29;  // colunas do pano (capa_viva.gd COLUNAS)
const int L = 31;  // linhas, da gola à barra (LINHAS)
const int N = C * L;
const int CAPS = 19;
const int R = 32;  // casas, por lado, do relevo da armadura (RELEVO)
const float NO_APOIO = 10.0;
const vec2 R_DE = vec2(-0.48, -0.54);  // (RELEVO_DE, RELEVO_CASA)
const float R_CASA = 0.03;
const int SC = 2 * C - 1;  // malha desenhada: o dobro, alisada
const int SL = 2 * L - 1;

layout(set = 0, binding = 0, std430) restrict readonly buffer Molde {
	vec4 repouso[N];  // pose vestida no Blender, no espaço do anexo das costas; w = folga até ela (m), < 0 = solto; mais NO_APOIO = no espaço do nó das costas
	vec4 plano[N];    // xy = molde aberto na mesa (m); z = peso inverso (0 = preso na gola); w = distância até a gola pelo fio (m)
	float relevo[R * R];  // até onde a armadura vai para trás em cada casa das costas (m); 0 = nada
} molde;

layout(set = 0, binding = 1, std430) coherent restrict buffer Estado {
	vec4 pos[N];
	vec4 vel[N];
	vec4 novo[N];
} est;

layout(set = 0, binding = 2, std430) restrict readonly buffer Quadro {
	mat4 peito_antes;  // anexo das costas no espaço do modelo, no quadro passado e agora
	mat4 peito_agora;
	mat4 anda;         // 3x3: giro do mundo visto do modelo num subpasso; coluna 3: quanto o modelo andou nele, w = dt do subpasso
	vec4 peso;         // xyz = gravidade nos eixos do modelo; w = subpassos
	vec4 vento;        // xyz = vento; w = turbulência (m/s)
	vec4 ar;           // x = arrasto de frente (1/m), y = arrasto parado (1/s), z = alisamento da velocidade, w = 1 recomeça
	vec4 junto;        // xyz = velocidade do corpo; w = quanto o pano é puxado para ela (1/s)
	vec4 fase;         // x, y = fases da turbulência, z = cápsulas, w = 1 usa o chão
	vec4 chao;         // plano do chão: normal e distância
	vec4 fio;          // folgas (1/rigidez) do fio esticado, do enviesado e da dobra; w = atrito
	vec4 lim;          // x = velocidade máxima (m/s), y = seno do teto (até onde a capa sobe nas costas), z = grossura (m), w = quanto do corpo empurra (0 = deitado no pano)
	vec4 alto;         // x = até que velocidade o pano sobe em relação à gola (m/s), y = peso a mais por metro acima dela (1/s²)
	mat4 apoio_antes;  // o nó das costas (costas.gd), no quadro passado e agora: prende o pano que fica por baixo das peças de lá
	mat4 apoio_agora;
	// por cápsula: a, b (w = raio) e a meia largura (0 = cápsula; senão, uma placa de cantos redondos), no quadro
	// passado e agora
	vec4 cap[CAPS * 6];
} q;

layout(set = 0, binding = 3, rgba32f) restrict writeonly uniform image2D sai_pos;
layout(set = 0, binding = 4, rgba16f) restrict writeonly uniform image2D sai_nor;

shared vec4 P[N];

void espera() {
	memoryBarrierShared();
	memoryBarrierBuffer();
	barrier();
}

void fio(int a, int b, float folga) {
	vec3 d = P[b].xyz - P[a].xyz;
	float w = P[a].w + P[b].w;
	float len = length(d);
	if (w <= 0.0 || len < 1e-6) {
		return;
	}
	float d0 = distance(molde.plano[a].xy, molde.plano[b].xy);
	d *= (len - d0) / (len * (w + folga));
	P[a].xyz += d * P[a].w;
	P[b].xyz -= d * P[b].w;
}

// Um jogo de fios da mesma cor: começa em (passo_i, passo_j) alternados e liga cada ponto ao que está em `ate`.
void fios(int eu, ivec2 ini, ivec2 passo, ivec2 conta, ivec2 de, ivec2 ate, float folga) {
	int n = conta.x * conta.y;
	for (int k = eu; k < n; k += G) {
		ivec2 c = ini + ivec2(k % conta.x, k / conta.x) * passo;
		fio((c.y + de.y) * C + c.x + de.x, (c.y + ate.y) * C + c.x + ate.x, folga);
	}
	espera();
}

// Dobra: segura o ponto de duas casas adiante afastado, para o pano fazer curva em vez de quina.
void dobras(int eu, bool deitado, int cor, float folga) {
	int ao = deitado ? C : L;
	int outro = deitado ? L : C;
	int m = ao / 2;
	for (int k = eu; k < m * outro; k += G) {
		int a = k % m;
		int i = (a / 2) * 4 + (a % 2) + cor * 2;
		if (i + 2 >= ao) {
			continue;
		}
		int o = k / m;
		int p0 = deitado ? o * C + i : i * C + o;
		fio(p0, p0 + (deitado ? 2 : 2 * C), folga);
	}
	espera();
}

vec3 normal_de(int i, int j) {
	vec3 dx = P[j * C + min(i + 1, C - 1)].xyz - P[j * C + max(i - 1, 0)].xyz;
	vec3 dy = P[min(j + 1, L - 1) * C + i].xyz - P[max(j - 1, 0) * C + i].xyz;
	vec3 n = cross(dx, dy);
	float t = length(n);
	return t > 1e-9 ? n / t : vec3(0.0, 0.0, -1.0);
}

vec3 no_mundo(vec3 p) {  // onde um ponto parado no mundo aparece depois de o modelo andar um subpasso
	return mat3(q.anda) * p - q.anda[3].xyz;
}

vec3 relevo(vec2 p) {  // até onde a armadura vai para trás neste lugar das costas e a subida dela para cada lado
	vec2 c = clamp((p - R_DE) / R_CASA - 0.5, vec2(0.0), vec2(float(R) - 1.001));
	ivec2 a = ivec2(c);
	vec2 f = c - vec2(a);
	int k = a.y * R + a.x;
	vec4 v = vec4(molde.relevo[k], molde.relevo[k + 1], molde.relevo[k + R], molde.relevo[k + R + 1]);
	vec2 h = mix(v.xz, v.yw, f.x);
	return vec3(mix(h.x, h.y, f.y), vec2(mix(v.y - v.x, v.w - v.z, f.y), h.y - h.x) / R_CASA);
}

vec3 linha(int i, int j) {
	if (i < 0) {
		return 2.0 * P[j * C].xyz - P[j * C + 1].xyz;
	}
	if (i >= C) {
		return 2.0 * P[j * C + C - 1].xyz - P[j * C + C - 2].xyz;
	}
	return P[j * C + i].xyz;
}

vec3 ponto(int i, int j) {
	if (j < 0) {
		return 2.0 * linha(i, 0) - linha(i, 1);
	}
	if (j >= L) {
		return 2.0 * linha(i, L - 1) - linha(i, L - 2);
	}
	return linha(i, j);
}

vec4 curva(float f) {
	float f2 = f * f, f3 = f2 * f;
	return vec4(1.0 - 3.0 * f + 3.0 * f2 - f3, 4.0 - 6.0 * f2 + 3.0 * f3, 1.0 + 3.0 * f + 3.0 * f2 - 3.0 * f3, f3) / 6.0;
}

vec4 rampa(float f) {  // inclinação da curva
	float f2 = f * f;
	return vec4(-1.0 + 2.0 * f - f2, -4.0 * f + 3.0 * f2, 1.0 + 2.0 * f - 3.0 * f2, f2) * 0.5;
}

vec4 volta(float f) {  // quanto a curva dobra
	return vec4(1.0 - f, 3.0 * f - 2.0, 1.0 - 3.0 * f, f);
}

void main() {
	int eu = int(gl_LocalInvocationIndex);
	for (int i = eu; i < N; i += G) {
		vec3 casa = ((molde.repouso[i].w > 5.0 ? q.apoio_agora : q.peito_agora) * vec4(molde.repouso[i].xyz, 1.0)).xyz;
		vec3 p = est.pos[i].xyz;
		bool ruim = any(isnan(p)) || any(isinf(p)) || any(isnan(est.vel[i].xyz)) || distance(p, casa) > 3.0;
		if (q.ar.w > 0.5 || ruim) {
			p = casa;
			est.vel[i] = vec4(0.0);
		}
		P[i] = vec4(p, molde.plano[i].z);
	}
	espera();

	float dt = q.anda[3].w;
	int passos = int(q.peso.w);
	int ncap = int(q.fase.z);
	// golpe pesado e tombo derrubam a gola num instante, e o braço que arma o golpe levanta o pano: sem estes dois
	// limites a capa fica em pé no ar por cima da cabeça e cai para a frente
	vec3 gola = (q.peito_agora[3].xyz - q.peito_antes[3].xyz) / (dt * float(passos));
	float sobe = q.alto.x + dot(gola, q.chao.xyz) + max(dot(q.junto.xyz, q.chao.xyz), 0.0);
	for (int s = 0; s < passos; s++) {
		float k = float(s + 1) / float(passos);
		mat4 peito = q.peito_antes * (1.0 - k) + q.peito_agora * k;
		mat4 apoio = q.apoio_antes * (1.0 - k) + q.apoio_agora * k;
		vec3 frente = peito[2].xyz, teto = peito[1].xyz * sqrt(1.0 - q.lim.y * q.lim.y) + frente * q.lim.y;
		// 1. peso, vento e ar: para onde cada ponto iria sozinho
		for (int i = eu; i < N; i += G) {
			vec3 p = P[i].xyz;
			if (P[i].w <= 0.0) {
				est.novo[i].xyz = (peito * vec4(molde.repouso[i].xyz, 1.0)).xyz;
				continue;
			}
			int x = i % C, y = i / C;
			int e = y * C + max(x - 1, 0), d = y * C + min(x + 1, C - 1);
			int c = max(y - 1, 0) * C + x, b = min(y + 1, L - 1) * C + x;
			vec3 v = est.vel[i].xyz;
			// os vizinhos se puxam: tira o tremido e deixa a onda correr
			v = mix(v, (est.vel[e].xyz + est.vel[d].xyz + est.vel[c].xyz + est.vel[b].xyz) * 0.25, q.ar.z);
			vec3 n = normal_de(x, y);
			vec2 m = molde.plano[i].xy;
			float onda = sin(m.y * 8.5 - q.fase.x + m.x * 2.1) * cos(m.x * 3.7 + q.fase.x * 0.37)
					+ 0.45 * sin(m.y * 15.0 - q.fase.y - m.x * 6.3 + 1.7);
			vec3 r = q.vento.xyz + n * (onda * q.vento.w) - v;
			float rn = dot(r, n);
			vec3 a = q.peso.xyz + n * (rn * min(abs(rn) * q.ar.x, 0.3 / dt)) + r * q.ar.y + (q.junto.xyz - v) * q.junto.w;
			a -= q.chao.xyz * q.alto.y * max(dot(p - P[x].xyz, q.chao.xyz) - 0.08, 0.0);
			v += a * dt;
			v -= q.chao.xyz * max(dot(v, q.chao.xyz) - sobe, 0.0);
			float rapido = length(v);
			if (rapido > q.lim.x) {
				v *= q.lim.x / rapido;
			}
			est.novo[i].xyz = no_mundo(p + v * dt);
		}
		espera();
		// 2. anda; guarda onde o ponto estaria se ficasse parado no mundo
		for (int i = eu; i < N; i += G) {
			est.pos[i].xyz = no_mundo(P[i].xyz);
			P[i].xyz = est.novo[i].xyz;
		}
		espera();
		// 3. fios: deitados, em pé, enviesados e dobras
		int mc = (C - 1) / 2, ml = (L - 1) / 2;
		for (int c = 0; c < 2; c++) {
			fios(eu, ivec2(0, c), ivec2(1, 2), ivec2(C, ml), ivec2(0, 0), ivec2(0, 1), q.fio.x);
		}
		for (int c = 0; c < 2; c++) {
			fios(eu, ivec2(c, 0), ivec2(2, 1), ivec2(mc, L), ivec2(0, 0), ivec2(1, 0), q.fio.x);
		}
		for (int c = 0; c < 2; c++) {
			fios(eu, ivec2(c, 0), ivec2(2, 1), ivec2(mc, L - 1), ivec2(0, 0), ivec2(1, 1), q.fio.y);
		}
		for (int c = 0; c < 2; c++) {
			fios(eu, ivec2(c, 0), ivec2(2, 1), ivec2(mc, L - 1), ivec2(1, 0), ivec2(0, 1), q.fio.y);
		}
		for (int c = 0; c < 2; c++) {
			dobras(eu, true, c, q.fio.z);
			dobras(eu, false, c, q.fio.z);
		}
		// 4. limites do pano e o corpo
		for (int i = eu; i < N; i += G) {
			if (P[i].w <= 0.0) {
				continue;
			}
			vec3 p = P[i].xyz;
			// não estica além do fio até a gola (os pontos da gola não mudam neste laço)
			vec3 d = p - P[i % C].xyz;
			float len = length(d), maximo = molde.plano[i].w * 1.015;
			if (len > maximo) {
				p -= d * (1.0 - maximo / len);
			}
			// perto da gola acompanha as costas
			float folga = molde.repouso[i].w;
			bool no_apoio = folga > 5.0;
			folga -= no_apoio ? NO_APOIO : 0.0;
			if (folga >= 0.0) {
				vec3 casa = ((no_apoio ? apoio : peito) * vec4(molde.repouso[i].xyz, 1.0)).xyz;
				d = p - casa;
				len = length(d);
				if (len > folga) {
					p -= d * (1.0 - folga / len);
				}
			}
			// não passa por cima dos ombros (senão cai na frente do corpo e fica): um teto que sai da gola para trás;
			// e o meio dela não sai de trás do corpo, só as beiras abraçam os lados
			float longe = molde.plano[i].w, beira = float(i % C) * 2.0 / float(C - 1) - 1.0;
			p -= teto * max(dot(p - P[i % C].xyz, teto) - 0.02 - 0.2 * longe * longe, 0.0);
			p -= frente * max(dot(p - P[i % C].xyz, frente) - 0.02 - longe * (0.1 + 0.5 * beira * beira), 0.0);
			vec3 antes = est.pos[i].xyz;
			// (o que está preso embaixo de uma arma já fica fora do corpo: empurrado de novo, engolia o cabo dela; menos os ombros, as duas primeiras, que se mexem com o braço)
			for (int c = 0; c < (no_apoio && folga >= 0.0 ? 2 : ncap); c++) {
				vec4 a0 = q.cap[c * 6], b0 = q.cap[c * 6 + 1], a1 = q.cap[c * 6 + 3], b1 = q.cap[c * 6 + 4];
				vec4 a = mix(a0, a1, k), b = mix(b0, b1, k);
				vec3 ab = b.xyz - a.xyz, la = mix(q.cap[c * 6 + 2].xyz, q.cap[c * 6 + 5].xyz, k);
				float t = clamp(dot(p - a.xyz, ab) / max(dot(ab, ab), 1e-6), 0.0, 1.0);
				vec3 meio = a.xyz + ab * t;
				meio += la * clamp(dot(p - meio, la) / max(dot(la, la), 1e-6), -1.0, 1.0);
				float raio = mix(a.w, b.w, t) + q.lim.z;
				d = p - meio;
				len = length(d);
				if (len >= raio) {
					continue;
				}
				vec3 n = len > 1e-5 ? d / len : vec3(0.0, 0.0, -1.0);
				if (dot(n, frente) > 0.5) {
					continue;  // o corpo só empurra para trás e para os lados: o pano que passou para a frente volta, não engancha
				}
				float fundo = raio - len;
				p += n * fundo;
				// atrito: o pano acompanha a parte do corpo em que encosta
				vec3 foi = mix(a1.xyz - a0.xyz, b1.xyz - b0.xyz, t) / float(passos);
				vec3 rel = (p - antes) - (meio - no_mundo(meio - foi));
				rel -= n * dot(rel, n);
				float rl = length(rel);
				if (rl > 1e-7) {
					p -= rel * min(1.0, q.fio.w * fundo / rl);
				}
			}
			// os cristais e espinhos da armadura passam do corpo: o pano se apoia neles (menos onde o escudo ou uma arma já o prende)
			if (folga < 0.0 || folga > 0.01) {
				vec3 l = transpose(mat3(peito)) * (p - peito[3].xyz);
				vec3 r = relevo(l.xy) * q.lim.w;
				float fundo = l.z + r.x + q.lim.z;
				if (l.z < -0.08 && fundo > 0.0) {
					vec3 n = vec3(r.yz, 1.0);  // para fora do relevo: o pano escorrega pela ponta em vez de enganchar nela
					p -= mat3(peito) * n * (fundo / dot(n, n));
				}
			}
			if (q.fase.w > 0.5) {
				float h = dot(q.chao.xyz, p) - q.chao.w - q.lim.z;
				if (h < 0.0) {
					p -= q.chao.xyz * h;
					vec3 rel = p - antes;
					rel -= q.chao.xyz * dot(rel, q.chao.xyz);
					p -= rel * 0.5;
				}
			}
			P[i].xyz = p;
		}
		espera();
		// 5. a velocidade é o que andou de verdade
		for (int i = eu; i < N; i += G) {
			est.vel[i].xyz = (P[i].xyz - est.pos[i].xyz) / dt;
		}
		espera();
	}

	for (int i = eu; i < N; i += G) {
		est.pos[i].xyz = P[i].xyz;
	}
	// malha desenhada: a mesma superfície, alisada e com o dobro dos pontos
	for (int o = eu; o < SC * SL; o += G) {
		ivec2 px = ivec2(o % SC, o / SC);
		vec2 g = vec2(px) * 0.5;
		ivec2 b = min(ivec2(g), ivec2(C - 2, L - 2));
		vec2 f = g - vec2(b);
		vec4 wx = curva(f.x), wy = curva(f.y), rx = rampa(f.x), ry = rampa(f.y), vx = volta(f.x), vy = volta(f.y);
		vec3 p = vec3(0.0), dx = vec3(0.0), dy = vec3(0.0), ddx = vec3(0.0), ddy = vec3(0.0);
		for (int j = 0; j < 4; j++) {
			vec3 lp = vec3(0.0), ld = vec3(0.0), lv = vec3(0.0);
			for (int i = 0; i < 4; i++) {
				vec3 v = ponto(b.x - 1 + i, b.y - 1 + j);
				lp += v * wx[i];
				ld += v * rx[i];
				lv += v * vx[i];
			}
			p += lp * wy[j];
			dx += ld * wy[j];
			dy += lp * ry[j];
			ddx += lv * wy[j];
			ddy += lp * vy[j];
		}
		vec3 n = cross(dx, dy);
		float t = length(n);
		n = t > 1e-9 ? n / t : vec3(0.0, 0.0, -1.0);
		// w: quanto o pano está esticado ali (1 = todo), para as rugas miúdas
		int perto = b.y * C + b.x;
		float solto = length(dx) / max(distance(molde.plano[perto].xy, molde.plano[perto + 1].xy), 1e-4);
		// curvatura (1/m), + no fundo da dobra visto de fora: a sombra pintada nas dobras
		float curva_ali = dot(ddx, n) / max(dot(dx, dx), 1e-6) + dot(ddy, n) / max(dot(dy, dy), 1e-6);
		imageStore(sai_pos, px, vec4(p, curva_ali));
		imageStore(sai_nor, px, vec4(n, solto));
	}
}
