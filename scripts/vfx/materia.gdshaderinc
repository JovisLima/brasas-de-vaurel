// Do que a peça é feita (chave "materia" da paleta). Tudo fosco; a luz sai dos veios e do pé, que esfriam.
// 0 pedra · 1 gelo · 2 magma · 3 lodo · 4 bronze · 5 fio · 6 água · 7 raio · 8 sombra
uniform int materia = 0;
uniform vec3 cor_a : source_color = vec3(0.17, 0.15, 0.14);   // lado escuro, frestas
uniform vec3 cor_b : source_color = vec3(0.5, 0.46, 0.42);    // lado claro, quinas
uniform vec3 cor_luz : source_color = vec3(1.0, 0.5, 0.16);   // energia dos veios
uniform vec3 cor_miolo : source_color = vec3(1.0, 0.9, 0.7);  // o ponto mais quente
uniform float brilho = 1.0;
uniform float azinhavre = 0.65;  // bronze: quanto o verde cobre
uniform float nitido = 0.0;      // 1 = peça de um corpo de pintura nítida (pele_elemental.gd): a quina acende ou espuma só em pedaços
uniform float faixas = 0.0;      // pedra: 1 = arenito, com as camadas deitadas à mostra
uniform vec3 cor_faixa : source_color = vec3(0.8, 0.56, 0.38);  // a camada clara do arenito
uniform float gasta = 1.0;       // pedra: quanto a quina gasta clareia (o calcário, já claro, pede menos)

// Cada faceta tem uma normal só: basta ler a textura pelo eixo dela.
vec2 uv_face(vec3 p, vec3 n) {
	vec3 a = abs(n);
	if (a.y > 0.62) {
		return p.xz;
	}
	return a.x > a.z ? p.zy : p.xy;
}

// p: ponto na peça, em metros · n: normal na peça · olho: para quem olha, no espaço da peça
// q: r distância até a quina (m), g sorteio da face, b altura (0 pé, 1 ponta), a sorteio da peça · calor: 0–1
void pintar(vec3 p, vec3 n, vec3 olho, vec4 q, float calor, float hora, out vec3 alb, out vec3 emi, out float rug, out float esp, out float metal) {
	vec2 uv = uv_face(p, n);
	float grao = texture(ruidos, uv * 0.42 + q.a * 5.0).b;
	float nuvem = texture(ruidos, uv * 0.11 + q.a * 3.0).b;
	float veio = texture(ruidos, uv * 0.16 + q.a * 7.0).a;
	float quina = 1.0 - smoothstep(0.0, 0.075, q.r + (grao - 0.5) * 0.09);
	float pe = exp(-max(q.b, 0.0) * 5.5);
	float fio = smoothstep(0.86, 0.97, veio);
	float halo = smoothstep(0.55, 0.95, veio);
	rug = 0.95;
	esp = 0.12;
	metal = 0.0;
	emi = vec3(0.0);
	if (materia == 1) {
		// gelo: fundo escuro e fechado, rachas por dentro que andam com o olhar, quinas de geada
		vec3 lado = olho - n * dot(olho, n);
		vec2 des = uv_face(lado, n) * 0.55;
		float racha = texture(ruidos, (uv - des) * 0.2 + q.a).a;
		float dentro = texture(ruidos, (uv - des * 1.6) * 0.13 + q.g).b;
		float fres = 1.0 - abs(dot(olho, n));
		alb = mix(cor_a, cor_b, clamp(0.12 + 0.42 * q.b + 0.34 * dentro + 0.36 * (q.g - 0.5), 0.0, 1.0));
		float branco = clamp(quina * 0.75 + smoothstep(0.9, 1.0, racha) * 0.5 + smoothstep(0.55, 0.95, abs(n.y)) * step(0.0, n.y) * (0.25 + 0.4 * grao), 0.0, 1.0);
		alb = mix(alb, vec3(0.86, 0.95, 1.0), branco * 0.85);
		alb *= mix(0.5, 1.0, smoothstep(0.0, 0.3, q.b));
		emi = cor_luz * (0.05 + 0.2 * dentro * dentro + 0.16 * fres * fres);
		emi += mix(cor_luz, cor_miolo, pe) * calor * (pe * 1.1 + smoothstep(0.86, 1.0, racha) * 0.7);
		rug = 0.42;
		esp = 0.45;
	} else if (materia == 8) {
		// sombra: quase preta, só a beira acende; a fumaça corre por cima
		float fres = 1.0 - abs(dot(olho, n));
		float fumo = texture(ruidos, uv * 0.2 - vec2(0.0, hora * 0.22)).b;
		alb = cor_a * (0.35 + 0.5 * fumo);
		emi = cor_luz * (fres * fres * (0.25 + 0.6 * fumo) * 0.55 + quina * mix(0.4, 0.45 * smoothstep(0.34, 0.62, nuvem + (q.g - 0.5) * 0.35), nitido) + fio * 0.35 * calor);
		emi += cor_miolo * calor * pe * pe * 0.5;
		rug = 1.0;
		esp = 0.0;
	} else {
		float camada = texture(ruidos, uv.yx * vec2(0.5, 0.12) + q.g * 3.0).g;
		float tom = 0.34 + 0.42 * (q.g - 0.35) + 0.34 * (nuvem - 0.3) + 0.3 * (grao - 0.5) + 0.24 * (camada - 0.5) * (1.0 - faixas);
		alb = mix(cor_a, cor_b, clamp(tom, 0.0, 1.0));
		if (faixas > 0.0) {
			// arenito: camadas de um palmo a meio metro, tremidas, a clara alternando com a vermelha
			float y = p.y + (nuvem - 0.5) * 0.5 + (grao - 0.5) * 0.09;
			float larga = texture(ruidos, vec2(y * 0.12 + q.a * 3.0, 0.31 + q.a)).g;
			float fina = texture(ruidos, vec2(y * 0.1 + q.a * 5.0, 0.62)).r;
			alb = mix(alb, cor_faixa * (0.72 + 0.5 * grao), smoothstep(0.42, 0.66, larga * 0.72 + fina * 0.28) * 0.72 * faixas);
		}
		// a quina só clareia onde a pedra gastou: contorno inteiro em toda face vira bola de futebol
		alb = mix(alb, cor_b * 1.45, gasta * quina * mix(0.12, 0.8, smoothstep(0.38, 0.66, nuvem + (q.g - 0.5) * 0.35)));
		alb *= mix(0.45, 1.0, smoothstep(0.0, 0.3, q.b));
		if (materia == 2) {
			// magma: a crosta racha em placas e a lava aparece larga nas frestas
			float lava = smoothstep(0.7, 0.97, veio + pe * 0.2);
			alb = mix(alb, cor_a * 0.3, smoothstep(0.45, 0.8, veio));
			emi = mix(cor_luz, cor_miolo, smoothstep(0.75, 1.0, lava) * calor) * lava * (0.3 + 1.9 * calor);
			emi += cor_luz * pe * pe * calor * 0.9;
		} else if (materia == 3) {
			// lodo: molhado, escorrido de cima para baixo
			float escorre = texture(ruidos, vec2(uv.x * 0.5, uv.y * 0.09 + hora * 0.03)).g;
			alb = mix(cor_a, cor_b, clamp(0.15 + 0.6 * escorre + 0.3 * (nuvem - 0.5), 0.0, 1.0));
			alb *= mix(0.55, 1.0, smoothstep(0.0, 0.35, q.b));
			emi = cor_luz * fio * calor * 0.5;
			rug = 0.34;
			esp = 0.5;
		} else if (materia == 4) {
			// bronze velho: azinhavre nas frestas, quina gasta
			float verde = smoothstep(0.5, 0.85, nuvem + (grao - 0.5) * 0.5) * (1.0 - quina);
			alb = mix(alb, vec3(0.16, 0.3, 0.26), verde * azinhavre);
			emi = mix(cor_luz, cor_miolo, pe) * calor * (pe * 0.9 + quina * 0.25);
			rug = 0.55;
			esp = 0.5;
			metal = 0.45 * (1.0 - verde);
		} else if (materia == 6) {
			// água: escura, com espuma nas quinas
			alb = mix(alb, vec3(0.85, 0.95, 0.96), quina * 0.7 * mix(1.0, smoothstep(0.36, 0.64, nuvem + (q.g - 0.5) * 0.35), nitido) + fio * 0.5);
			emi = cor_luz * (0.06 + pe * calor * 0.5);
			rug = 0.2;
			esp = 0.6;
		} else if (materia == 7) {
			// raio: pedra escura com veios que piscam
			float pisca = 0.55 + 0.45 * sign(sin(hora * 47.0 + q.a * 20.0) + sin(hora * 31.0));
			alb *= 0.7;
			emi = mix(cor_luz, cor_miolo, fio) * (fio * 2.4 + halo * 0.25) * pisca * (0.15 + calor) + cor_luz * pe * calor;
		} else {
			// pedra (e fio): esquenta por dentro no golpe e esfria
			alb = mix(alb, cor_a * 0.35, halo * calor * 0.7);
			emi = mix(cor_luz, cor_miolo, fio * calor) * calor * (fio * (0.5 + 1.6 * pe) + pe * pe * 1.5);
		}
	}
	emi *= brilho;
}
