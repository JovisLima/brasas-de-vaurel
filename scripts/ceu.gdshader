// Céu pintado de Vaurel: degradê do horizonte ao alto, nuvens em pinceladas, sol, lua e estrelas.
// Cada clima tem o seu (a tabela está em scripts/ceu.gd, que preenche tudo aqui). O horizonte é sempre a cor da
// névoa, então não sobra linha dura entre o mar de névoa e o céu.
// Na troca de clima as cores se misturam aqui fora; o desenho das nuvens (A = de antes, B = de agora) é calculado
// duas vezes e cruzado, porque mudar a escala de um só faria o céu inteiro "dar zoom".
shader_type sky;

uniform vec3 cor_horizonte : source_color = vec3(0.64, 0.7, 0.76);
uniform vec3 cor_topo : source_color = vec3(0.42, 0.55, 0.7);
uniform vec3 cor_nuvem : source_color = vec3(0.96, 0.92, 0.86);
uniform vec3 sombra_nuvem : source_color = vec3(0.62, 0.6, 0.68);
uniform float noite : hint_range(0.0, 1.0) = 0.0;
// Falso (0) dentro da Fenda: nem nuvem, nem astro, só a cor do fundo.
uniform float aberto : hint_range(0.0, 1.0) = 1.0;

// Desenho das nuvens: x = escala, y = quanto estica no rumo do vento, z = cobertura (1 = céu fechado), w = maciez.
uniform vec4 forma_a = vec4(0.55, 1.0, 0.4, 0.2);
uniform vec4 forma_b = vec4(0.55, 1.0, 0.4, 0.2);
// x = quanto a nuvem se enrola; y = 0 nuvem comum, 1 gomos redondos (fumaça, bojo de trovoada).
uniform vec2 jeito_a = vec2(0.0);
uniform vec2 jeito_b = vec2(0.0);
uniform vec2 anda_a = vec2(0.0);
uniform vec2 anda_b = vec2(0.0);
// Quanto o vento já levou o que não é nuvem (cortinas, bancos, aurora): não recomeça na troca.
uniform float anda = 0.0;
uniform float passa : hint_range(0.0, 1.0) = 1.0;

// Véu: a cor do horizonte sobe até esta altura (neve cega, parede de poeira, neblina).
uniform float veu_alto = 0.0;
uniform float veu_forca : hint_range(0.0, 1.0) = 0.0;
// Cortinas de chuva que descem das nuvens lá longe.
uniform float cortina : hint_range(0.0, 1.0) = 0.0;
// Bancos de neblina deitados sobre o horizonte.
uniform float bancos : hint_range(0.0, 1.0) = 0.0;
// Clarão de fogo por baixo da fumaça.
uniform vec3 cor_brasa : source_color = vec3(1.0, 0.43, 0.1);
uniform float brasa = 0.0;
// Sol e lua: para onde ficam, cor, tamanho (1 = céu limpo), halo e quanto atravessam as nuvens.
uniform vec3 dir_sol = vec3(-0.5, 0.6, -0.5);
uniform vec3 dir_lua = vec3(0.6, 0.7, 0.3);
uniform vec3 cor_sol : source_color = vec3(1.0, 0.9, 0.75);
uniform vec3 cor_lua : source_color = vec3(0.86, 0.9, 1.0);
uniform float astro = 1.0;
uniform float astro_tam = 1.0;
uniform float halo = 0.3;
uniform float atravessa : hint_range(0.0, 1.0) = 0.0;
uniform float estrelas : hint_range(0.0, 1.0) = 1.0;
uniform float aurora : hint_range(0.0, 1.0) = 0.0;
// Relâmpago: força agora, para que lado e a semente do desenho do raio.
uniform float raio = 0.0;
uniform vec2 raio_dir = vec2(0.0, -1.0);
uniform float raio_semente = 0.0;

const vec2 VENTO = vec2(0.807, 0.59);  // o mesmo rumo do vendaval (tempo.gd)

float hash(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

float ruido(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

// Ruído ao redor do horizonte (volta = quantas ondas na volta inteira), sem emenda.
float ruido_volta(float ang, float volta, float s) {
	float x = ang * volta;
	float i = floor(x);
	float f = fract(x);
	f = f * f * (3.0 - 2.0 * f);
	return mix(hash(vec2(mod(i, volta), s)), hash(vec2(mod(i + 1.0, volta), s)), f);
}

float fbm(vec2 p, float gomo) {
	float v = 0.0;
	float a = 0.5;
	for (int k = 0; k < 5; k++) {
		float r = ruido(p);
		v += a * mix(r, 1.0 - abs(r * 2.0 - 1.0), gomo);
		p = mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8)) * p * 2.03 + vec2(1.7, 9.2);
		a *= 0.5;
	}
	return v;
}

// Poucos tons com a passagem macia: cara de pincelada, sem serrilhado na emenda.
float tons(float x, float n) {
	x *= n;
	return (floor(x) + smoothstep(0.2, 0.8, fract(x))) / n;
}

// Nuvens num teto acima da cabeça. Devolve x = quanto há de nuvem, y = luz nela (0 bojo escuro, 1 beira clara).
vec2 nuvens(vec2 uv, vec4 f, vec2 jeito, vec2 leva, vec2 para_luz) {
	vec2 rumo = vec2(1.0 / f.y, 1.0) * f.x;
	vec2 p = vec2(dot(uv, VENTO), dot(uv, vec2(-VENTO.y, VENTO.x))) * rumo + leva;
	vec2 s = vec2(dot(para_luz, VENTO), dot(para_luz, vec2(-VENTO.y, VENTO.x)));
	p += (vec2(ruido(p * 1.6 + 3.1), ruido(p * 1.6 + 18.7)) - 0.5) * jeito.x;
	float n = fbm(p, jeito.y);
	float borda = mix(0.78, 0.08, f.z);
	float m = smoothstep(borda, borda + f.w, n);
	float luz = 0.5 + (n - fbm(p + s * 0.16, jeito.y)) * 2.4 + (0.5 - n) * 0.7;
	return vec2(m, clamp(luz, 0.0, 1.0));
}

// O raio desenhado no céu: um fio torto que desce das nuvens, com um galho.
float fio(vec2 q, float s) {
	float torto = (ruido(vec2(q.y * 13.0, s)) - 0.5) * 0.16 + (ruido(vec2(q.y * 47.0, s + 7.0)) - 0.5) * 0.05;
	float d = abs(q.x - torto);
	return exp(-d * 420.0) + exp(-d * 45.0) * 0.22;
}

void sky() {
	vec3 d = EYEDIR;
	float y = max(d.y, 0.0);
	vec3 cor = mix(cor_horizonte, cor_topo, smoothstep(0.0, 0.55, y));
	if (d.y <= 0.0 || aberto <= 0.0) {
		// abaixo do horizonte, a mesma cor da névoa
		COLOR = cor_horizonte;
	} else {
		vec2 uv = d.xz / (d.y + 0.12) * 0.9;
		vec2 para_luz = mix(normalize(dir_sol.xz + vec2(0.0001)), normalize(dir_lua.xz + vec2(0.0001)), noite);
		vec2 nv = nuvens(uv, forma_b, jeito_b, anda_b, para_luz);
		if (passa < 1.0) {
			nv = mix(nuvens(uv, forma_a, jeito_a, anda_a, para_luz), nv, passa);
		}
		float tapa = nv.x;
		float luz = tons(nv.y, 5.0);

		// o reflexo na água e no metal usa só o degradê e as nuvens
		if (!AT_CUBEMAP_PASS) {
			if (estrelas > 0.0 && noite > 0.01 && d.y > 0.05) {
				vec2 g = d.xz / (d.y + 0.3) * 60.0;
				vec2 c = floor(g);
				float e = hash(c);
				vec2 meio = vec2(hash(c + 5.3), hash(c + 9.1)) * 0.6 + 0.2;
				float ponto = smoothstep(0.16 + 0.1 * fract(e * 77.0), 0.0, length(fract(g) - meio));
				cor += vec3(0.86, 0.9, 1.0) * step(0.955, e) * ponto * smoothstep(0.05, 0.35, d.y) * noite * estrelas * (0.35 + fract(e * 313.0));
			}
			if (aurora * noite > 0.01) {
				// faixas verdes que ondulam atrás das nuvens da nevasca
				float onda = d.x * 1.3 + (ruido(vec2(d.x * 3.0 + anda * 1.5, 2.0)) - 0.5) * 0.5;
				float faixa = d.y - 0.42 - onda * 0.16;
				float pregas = 0.45 + 0.55 * ruido(vec2(d.x * 26.0 + anda * 4.0, 5.0));
				float a = smoothstep(-0.02, 0.05, faixa) * exp(-max(faixa, 0.0) * 5.5) * pregas;
				cor += mix(vec3(0.05, 0.62, 0.42), vec3(0.26, 0.2, 0.62), clamp(faixa * 3.2, 0.0, 1.0)) * a * aurora * noite;
			}
		}

		vec3 cn = mix(sombra_nuvem, cor_nuvem, luz);
		// brasa: o fogo do chão pinta o bojo das nuvens de fumaça perto do horizonte
		float baixo = exp(-y * 4.5);
		cn += cor_brasa * brasa * mix(0.7, 1.0, noite) * (1.0 - luz) * (0.03 + baixo);
		// clarão do relâmpago dentro das nuvens, mais forte do lado dele
		float lado = 0.0;
		if (raio > 0.001) {
			lado = dot(normalize(d.xz + vec2(0.0001)), raio_dir);
			float perto = exp((lado - 1.0) * 5.0) * exp(-abs(y - 0.3) * 2.2);
			cn += vec3(0.62, 0.66, 1.0) * raio * (0.1 + perto * (0.35 + 1.3 * luz));
		}
		// nuvem some no horizonte para não brigar com a névoa
		float fogo = min(brasa * 2.0, 1.0);  // a fumaça acesa desce quase até o chão
		float solta = smoothstep(0.02 - 0.02 * fogo, 0.22 - 0.15 * fogo, d.y);
		cor = mix(cor, cn, tapa * solta * 0.95);

		if (!AT_CUBEMAP_PASS) {
			// sol e lua, atrás das nuvens ou como um disco pálido através delas
			float vista = astro * mix(1.0 - tapa * solta, 1.0, atravessa) * smoothstep(0.0, 0.1, y);
			float cs = dot(d, normalize(dir_sol));
			vec3 l = normalize(dir_lua);
			vec3 lx = normalize(cross(l, vec3(0.0, 1.0, 0.0)));
			float cl = dot(d, l);
			float raio_sol = 0.055 * astro_tam;
			float ds = acos(clamp(cs, -1.0, 1.0));
			float dl = acos(clamp(cl, -1.0, 1.0));
			vec3 brilho_sol = cor_sol * (smoothstep(raio_sol, raio_sol * 0.8, ds) + halo * exp(-ds * 7.0) + halo * 0.6 * exp(-ds * 2.2));
			float raio_lua = 0.05 * astro_tam;
			float manchas = 1.0 - 0.28 * smoothstep(0.42, 0.62, fbm(vec2(dot(d, lx), dot(d, cross(lx, l))) * 34.0 + 5.0, 0.0));
			vec3 brilho_lua = cor_lua * (smoothstep(raio_lua, raio_lua * 0.86, dl) * manchas + halo * 0.45 * exp(-dl * 9.0));
			cor += (brilho_sol * (1.0 - noite) + brilho_lua * noite) * vista;
		}

		if (cortina > 0.0) {
			// a chuva lá longe: riscos quase em pé, um pouco levados pelo vento, em panos separados
			float ang = atan(d.x, d.z) / TAU + 0.5 + y * 0.07 + anda * 0.02;
			float pano = smoothstep(0.3, 0.85, ruido_volta(ang, 13.0, 1.0) * 0.7 + ruido_volta(ang, 37.0, 2.0) * 0.3);
			float risco = 0.6 + 0.25 * ruido_volta(ang, 190.0, 3.0) + 0.15 * ruido_volta(ang, 520.0, 4.0);
			float teto = 0.26 + 0.2 * ruido_volta(ang, 9.0, 5.0);
			float queda = smoothstep(teto, teto * 0.25, y) * smoothstep(0.0, 0.06, y);
			cor = mix(cor, sombra_nuvem, cortina * pano * risco * queda);
		}
		if (bancos > 0.0) {
			// bancos de neblina deitados, um por cima do outro
			float ang = atan(d.x, d.z) / TAU + 0.5 + anda * 0.05;
			float b = 0.0;
			for (int k = 0; k < 3; k++) {
				float fk = float(k);
				float topo = 0.09 + fk * 0.15 + (ruido_volta(ang, 11.0 + fk * 4.0, fk) - 0.5) * 0.08
					+ (ruido_volta(ang, 43.0, fk + 5.0) - 0.5) * 0.03 + (ruido_volta(ang, 127.0, fk + 9.0) - 0.5) * 0.012;
				// some e volta ao longo do horizonte: farrapos, não morros
				float farrapo = smoothstep(0.2, 0.75, ruido_volta(ang + y * 0.12, 17.0 + fk * 6.0, fk + 13.0));
				b = max(b, smoothstep(topo + 0.045, topo - 0.03, y) * smoothstep(topo - 0.2, topo - 0.02, y) * farrapo * (1.0 - fk * 0.2));
			}
			cor = mix(cor, cor_nuvem, b * bancos * smoothstep(0.0, 0.06, y));
		}
		if (veu_forca > 0.0) {
			float beira = veu_alto * (0.75 + 0.5 * ruido(normalize(d.xz + vec2(0.0001)) * 4.0 + anda * 1.5));
			cor = mix(cor, cor_horizonte, veu_forca * (1.0 - smoothstep(0.0, max(beira, 0.001), y)));
		}
		if (raio > 0.001 && !AT_CUBEMAP_PASS && lado > 0.5) {
			vec2 q = vec2(dot(normalize(d.xz), vec2(-raio_dir.y, raio_dir.x)), d.y);
			float f = fio(q, raio_semente) * smoothstep(0.5, 0.4, q.y);
			float galho = 0.16 + fract(raio_semente * 0.37) * 0.12;
			f += fio(q - vec2((galho - q.y) * 0.7, 0.0), raio_semente + 3.0) * 0.5 * smoothstep(galho, galho - 0.02, q.y) * smoothstep(galho - 0.16, galho - 0.08, q.y);
			cor += vec3(0.8, 0.84, 1.0) * f * smoothstep(0.35, 0.8, raio) * 1.6;
		}
		COLOR = cor;
	}
}
