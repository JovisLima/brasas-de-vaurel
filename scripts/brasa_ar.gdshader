// Brasa solta no ar (Fx.embers: tochas, braseiros, forja, sino, vulcão; e as que o vento leva no Campo de Cinzas).
// Duas em cada três são fagulhas de quatro pontas esticadas no rumo em que voam; as outras, cacos tortos de carvão que
// viram no ar. Nascem âmbar, passam a laranja e morrem num vermelho escuro. Por baixo da luz há sombra, para ler de dia.
// O eixo Y da partícula é o rumo (particle_flag_align_y). INSTANCE_CUSTOM.y = idade 0–1. COLOR.a = rampa de quem emite;
// COLOR.rgb branca = fogo, outra cor = brasa daquela cor (mascotes).
shader_type spatial;
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

uniform sampler2D desenho : repeat_disable, filter_linear_mipmap;  // fx_centelha.png
uniform float forca = 1.35;

varying flat vec3 v_cor;
varying flat vec3 v_miolo;
varying flat vec2 v_i;  // 1 = caco torto, sorteio

float acaso(float n) {
	return fract(sin(n * 91.345 + 47.853) * 43758.5453);
}

void vertex() {
	float s = fract(float(INSTANCE_ID) * 0.618034 + 0.137);  // só o número da partícula: aqui NODE_POSITION_WORLD é a posição dela, que anda
	float caco = step(0.66, s);
	float k = clamp(INSTANCE_CUSTOM.y, 0.0, 1.0);
	v_i = vec2(caco, s);
	// esfria: âmbar claro, laranja, vermelho, quase apagada
	vec3 c = mix(vec3(1.0, 0.56, 0.15), vec3(1.0, 0.27, 0.025), smoothstep(0.02, 0.32, k));
	c = mix(c, vec3(0.66, 0.06, 0.006), smoothstep(0.38, 0.74, k));
	c = mix(c, vec3(0.2, 0.014, 0.004), smoothstep(0.74, 1.0, k));
	// quem pediu outra cor recebe a dele, esfriando do mesmo jeito
	float outra = smoothstep(0.02, 0.12, max(COLOR.r, max(COLOR.g, COLOR.b)) - min(COLOR.r, min(COLOR.g, COLOR.b)));
	vec3 dele = COLOR.rgb * COLOR.rgb * mix(1.25, 0.3, smoothstep(0.4, 1.0, k));
	v_cor = mix(c, dele, outra);
	v_miolo = mix(v_cor, mix(vec3(1.0, 0.76, 0.38), COLOR.rgb * 0.5 + 0.5, outra), 1.0 - smoothstep(0.08, 0.5, k));
	// pisca: o caco acende e escurece conforme vira
	float giro = TIME * mix(1.2, 5.5, caco) * (0.6 + s) + s * 40.0;
	v_cor *= mix(0.86 + 0.14 * sin(giro * 6.0), 0.62 + 0.38 * sin(giro), caco);

	vec3 centro = MODEL_MATRIX[3].xyz;
	float comp = length(MODEL_MATRIX[1].xyz);
	float larg = length(MODEL_MATRIX[0].xyz);
	vec3 rumo = MODEL_MATRIX[1].xyz / max(comp, 0.0001);
	vec3 olho = normalize(CAMERA_POSITION_WORLD - centro);
	vec3 lado = normalize(cross(rumo, olho) + vec3(0.00001, 0.0, 0.0));
	if (caco > 0.5) {
		// de frente para a câmera, rolando, e quase tão largo quanto alto
		lado = normalize(cross(vec3(0.0, 1.0, 0.0), olho) + vec3(0.00001, 0.0, 0.0));
		vec3 cima = cross(olho, lado);
		rumo = lado * sin(giro * 0.6) + cima * cos(giro * 0.6);
		lado = lado * cos(giro * 0.6) - cima * sin(giro * 0.6);
		comp *= 0.3;
		larg *= 0.62;
	}
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(vec4(lado * larg, 0.0), vec4(rumo * comp, 0.0), vec4(cross(lado, rumo), 0.0), vec4(centro, 1.0));
}

void fragment() {
	float fina = texture(desenho, UV).a;
	float a = fina;
	vec3 c = mix(v_cor, v_miolo, fina * fina * 0.75);
	if (v_i.x > 0.5) {
		// lasca de carvão: cinco cortes retos em volta do meio, a beira acesa e o centro já escurecendo
		vec2 p = (UV - 0.5) * 2.0;
		float m = 1.0;
		for (int i = 0; i < 5; i++) {
			float s = acaso(v_i.y * 31.0 + float(i));
			float g = float(i) * 1.2566 + s * 0.9;
			m = min(m, mix(0.3, 0.72, s) - dot(p, vec2(cos(g), sin(g))));
		}
		a = smoothstep(0.0, 0.1, m);
		c = mix(mix(v_cor, v_miolo, 0.45), v_cor, smoothstep(0.04, 0.2, m));
		c = mix(c, v_cor * 0.38, smoothstep(0.16, 0.4, m) * 0.8);
	}
	a *= COLOR.a;
	ALBEDO = c * a * forca;
	ALPHA = clamp(a * 0.8, 0.0, 1.0);
}
