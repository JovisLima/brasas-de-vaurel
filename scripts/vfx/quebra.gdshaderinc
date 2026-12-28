// O corpo de um colosso no fim (scripts/vfx_golpes/*.gd, função `morre`). Só visual, só nos segundos da morte.
//   partir(): vira blocos. Cada bloco é rígido, racha, solta na sua vez, cai, quica uma vez, para e depois afunda no chão.
//             O bloco de cada vértice sai do lugar dele na pose, então a pose tem de estar congelada. A malha é só a casca: a
//             beira de cada bloco entra no corpo e se fecha sobre o miolo (corpo_miolo.gdshader, pedras que voam junto).
//   derreter(): o corpo murcha e se espalha pelo chão.
// Quem inclui põe FIM_VERTICE no fim do vertex() e chama rachar() no fragment(). Com tamanho e quanto em zero, nada muda.
// Com SO_MIOLO definido, sobra só partir_miolo().
uniform vec3 pe_mundo = vec3(0.0);       // o pé do corpo, no mundo
uniform vec3 chao_plano = vec3(0.0);     // o chão em volta: altura = x·X + y·Z + z, em metros a partir do pé
uniform float quebra_tam = 0.0;          // m de um bloco; 0 = inteiro
uniform float quebra_t = -1.0;           // s desde a primeira rachadura
uniform vec3 quebra_de = vec3(0.0);      // de onde ela começa (m, a partir do pé)
uniform float quebra_corre = 8.0;        // m/s com que ela atravessa o corpo
uniform float quebra_racha = 0.5;        // s entre rachar e soltar
uniform float quebra_acaso = 0.25;       // s de diferença entre vizinhos
uniform vec3 quebra_vai = vec3(2.0, 1.0, 2.0);  // para fora e para cima (m/s), giro (rad/s)
uniform vec3 quebra_tomba = vec3(0.0);   // m/s por metro de altura: o corpo cai para um lado, como uma torre
uniform float quebra_grosso = 0.36;      // quanto a beira do bloco entra no corpo, em blocos; perto de 0 = chapa oca
uniform float quebra_some = 3.2;         // s em que os blocos começam a afundar
uniform float quebra_mingua = 0.0;       // s que a casca de um bloco solto leva para encolher sobre a pedra maciça e sumir; 0 = ela fica
uniform float quebra_calor = 0.0;        // brilho nas rachas e por dentro
uniform float quebra_esfria = 1.2;       // s que ele leva para apagar
uniform vec3 quebra_cor : source_color = vec3(1.0, 0.4, 0.1);
uniform vec3 dentro_cor : source_color = vec3(0.12, 0.1, 0.09);  // o miolo dos blocos
uniform float derrete : hint_range(0.0, 1.0) = 0.0;
uniform float derrete_alto = 10.0;       // m do corpo em pé

#ifndef SO_MIOLO
varying vec3 v_qp;       // lugar no corpo inteiro, em metros a partir do pé
varying float v_qs;      // s em que o bloco solta
varying flat vec3 v_qc;  // o bloco do primeiro vértice do triângulo...
varying vec3 v_qm;       // ...e a mistura dos três: se não batem, o triângulo ficou entre dois blocos
#endif

vec3 _acaso3(vec3 p) {
	return fract(sin(vec3(dot(p, vec3(127.1, 311.7, 74.7)), dot(p, vec3(269.5, 183.3, 246.1)), dot(p, vec3(113.5, 271.9, 124.6)))) * 43758.5453);
}

// O bloco em que cai o ponto `p` (xyz) e a distância até a beira dele, em metros (w).
vec4 _bloco(vec3 p, out vec3 meio) {
	p /= quebra_tam;
	vec3 b = floor(p - 0.5);
	float d1 = 9.0;
	float d2 = 9.0;
	vec3 id = b;
	meio = p;
	for (int i = 0; i < 8; i++) {
		vec3 c = b + vec3(float(i & 1), float((i >> 1) & 1), float(i >> 2));
		vec3 s = c + 0.5 + (_acaso3(c) - 0.5) * 0.75;
		float d = distance(s, p);
		if (d < d1) {
			d2 = d1;
			d1 = d;
			id = c;
			meio = s;
		} else if (d < d2) {
			d2 = d;
		}
	}
	meio *= quebra_tam;
	return vec4(id, (d2 - d1) * quebra_tam);
}

float _chao(vec2 p) {
	return dot(chao_plano.xy, p) + chao_plano.z;
}

vec3 _girar(vec3 v, vec3 e, float a) {
	float c = cos(a);
	return v * c + cross(e, v) * sin(a) + e * dot(e, v) * (1.0 - c);
}

// O caminho de um bloco: `ida` s depois de soltar, o ponto `p` dele foi parar onde? Também devolve o giro.
vec3 _voo(vec3 p, vec3 meio, vec3 r, float ida, out vec3 eixo, out float ang) {
	const float G = 15.0;
	vec3 vel = vec3(meio.x, 0.0, meio.z) / max(0.4, length(meio.xz)) * quebra_vai.x * (0.45 + 1.1 * r.y);
	vel.y = quebra_vai.y * (0.3 + 1.4 * r.z);
	vel += quebra_tomba * max(0.0, meio.y) * (0.85 + 0.3 * r.x);
	// cai até o chão do lugar em que vai parar, quica uma vez e escorrega um pouco
	float queda = max(0.0, meio.y - _chao(meio.xz + vel.xz * 0.6) - quebra_tam * 0.3);
	float bate = sqrt(vel.y * vel.y + 2.0 * G * queda);
	float tc = (vel.y + bate) / G;
	float vq = bate * 0.2;
	float t1 = min(ida, tc);
	float t2 = clamp(ida - tc, 0.0, 2.0 * vq / G);
	vec3 vai = vec3(vel.x, 0.0, vel.z) * (t1 + 0.12 * (1.0 - exp(-4.0 * max(0.0, ida - tc))));
	vai.y = vel.y * t1 - 0.5 * G * t1 * t1 + vq * t2 - 0.5 * G * t2 * t2;
	vai.y -= smoothstep(0.0, 1.3, quebra_t - quebra_some - r.z * 0.7) * quebra_tam * 1.7;
	eixo = normalize(r - 0.5 + vec3(0.001));
	ang = quebra_vai.z * (0.4 + 1.2 * r.y) * (t1 + 0.6 * t2);
	return meio + _girar(p - meio, eixo, ang) + vai;
}

float _solta_em(vec3 meio, vec3 r) {
	return distance(meio, quebra_de) / quebra_corre + quebra_racha + r.x * quebra_acaso;
}

// Pedra do miolo: `base` é onde ela nasceu dentro do corpo (m, a partir do pé) e `p`/`n` o ponto e a normal dela.
// Só aparece quando o bloco solta. Devolve há quanto tempo isso foi (negativo = ainda não).
float partir_miolo(inout vec3 p, inout vec3 n, vec3 base, out vec3 eixo, out float ang) {
	eixo = vec3(0.0, 1.0, 0.0);
	ang = 0.0;
	vec3 meio;
	vec3 r = _acaso3(_bloco(base, meio).xyz + 7.0);
	float ida = quebra_t - _solta_em(meio, r);
	p = base + (p - base) * smoothstep(-0.12, 0.06, ida);
	p = _voo(p, meio, r, max(0.0, ida), eixo, ang);
	n = _girar(n, eixo, ang);
	return ida;
}

#ifndef SO_MIOLO
// Devolve em `lugar` onde o vértice estava no corpo inteiro, em `solta` quando o bloco dele cai e em `bloco` qual é.
void partir(inout vec3 v, inout vec3 n, mat4 modelo, out vec3 lugar, out float solta, out vec3 bloco) {
	vec3 p = (modelo * vec4(v, 1.0)).xyz - pe_mundo;
	lugar = p;
	solta = 1e6;
	bloco = vec3(0.0);
	if (quebra_tam <= 0.0 || quebra_t < 0.0) {
		return;
	}
	vec3 meio;
	vec4 qual = _bloco(p, meio);
	bloco = qual.xyz;
	vec3 r = _acaso3(bloco + 7.0);
	solta = _solta_em(meio, r);
	float ida = max(0.0, quebra_t - solta);
	if (ida <= 0.0) {
		return;
	}
	// a casca se fecha sobre o miolo
	vec3 nm = normalize((modelo * vec4(n, 0.0)).xyz);
	float longe = 1.0 - clamp(qual.w / (0.55 * quebra_tam), 0.0, 1.0);
	float fecha = smoothstep(0.0, 0.22, ida) * step(0.001, quebra_grosso);
	p -= nm * quebra_tam * quebra_grosso * (1.0 - sqrt(max(0.0, 1.0 - longe * longe))) * fecha;
	vec3 lado = p - meio;
	lado -= nm * dot(lado, nm);
	nm = normalize(nm + lado / max(0.05, length(lado)) * longe * 1.5 * fecha);
	if (quebra_mingua > 0.0) {
		p = mix(p, meio, smoothstep(0.12, 1.0, ida / (quebra_mingua * (0.7 + 0.6 * r.y))));
	}
	vec3 eixo;
	float ang;
	p = _voo(p, meio, r, ida, eixo, ang);
	n = normalize((inverse(modelo) * vec4(_girar(nm, eixo, ang), 0.0)).xyz);
	v = (inverse(modelo) * vec4(p + pe_mundo, 1.0)).xyz;
}

void derreter(inout vec3 v, mat4 modelo) {
	if (derrete <= 0.0) {
		return;
	}
	vec3 p = (modelo * vec4(v, 1.0)).xyz - pe_mundo;
	float h = clamp(p.y / derrete_alto, 0.0, 1.0);
	// escorre em línguas: cada lado do corpo desce no seu tempo
	float ang = atan(p.z, p.x);
	float lingua = 0.5 + 0.5 * sin(ang * 5.0 + sin(ang * 3.0 + p.y * 0.6) * 1.7);
	float k = smoothstep(0.0, 1.0, clamp(derrete * 1.5 - 0.5 * h - 0.18 * lingua * (1.0 - derrete), 0.0, 1.0));
	float murcha = 1.0 - 0.95 * k;
	float chao = _chao(p.xz);
	p.y = chao + (p.y - chao) * murcha - 0.35 * lingua * h * derrete_alto * 0.12 * k * (1.0 - k) * 4.0;
	p.xz *= 1.0 + (0.3 + 0.35 * lingua) * k * (1.0 - 0.45 * h);
	p.y = max(p.y, chao + 0.03);
	// no fim a poça o engole
	p.y -= 0.7 * smoothstep(0.72, 1.0, derrete);
	v = (inverse(modelo) * vec4(p + pe_mundo, 1.0)).xyz;
}

// Racha, abre e mostra o miolo. Falso = este pedaço da malha não aparece.
bool rachar(bool frente, float grao, inout vec3 alb, inout vec3 emi) {
	if (quebra_tam <= 0.0 || quebra_t < 0.0) {
		return true;
	}
	float ida = quebra_t - v_qs;
	if (ida > 0.0 && distance(v_qc, v_qm) > 0.001) {
		return false;
	}
	float quente = quebra_calor * (1.0 - smoothstep(0.0, quebra_esfria, ida));
	if (!frente) {
		alb = dentro_cor * (0.45 + 1.1 * grao);
		quente *= 1.0 - smoothstep(0.1, 0.55, ida) * step(0.1, quebra_grosso);
		emi = quebra_cor * quente * quente * (0.04 + 0.5 * smoothstep(0.4, 0.8, grao));
		return true;
	}
	vec3 meio;
	float beira = _bloco(v_qp + (grao - 0.5) * 0.5, meio).w;
	float abre = smoothstep(-quebra_racha, 0.0, ida);
	float fio = (1.0 - smoothstep(0.02, 0.02 + 0.16 * abre, beira)) * step(0.001, abre);
	alb = mix(alb, dentro_cor * 0.35, fio);
	emi = mix(emi, vec3(0.0), fio) + quebra_cor * quente * (fio * 1.6 + 0.25 * abre * (1.0 - smoothstep(0.0, 0.5, beira)));
	return true;
}

// (só o vertex() pode escrever nos varyings)
#define FIM_VERTICE vec3 _lugar; vec3 _qual; float _solta; derreter(VERTEX, MODEL_MATRIX); partir(VERTEX, NORMAL, MODEL_MATRIX, _lugar, _solta, _qual); v_qp = _lugar; v_qs = _solta; v_qc = _qual; v_qm = _qual;
#endif
