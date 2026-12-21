// Energia/orbe genérico (componente de VFX reutilizável). Só visual, sem luz.
// Um só passe faz miolo escuro em MISTURA ALFA + aro/halo em SOMA: usa alfa pré-multiplicado
// (alfa 0 = soma, alfa 1 = cobre). Assim a mesma malha mostra "disco escuro com aro claro" sem dois quads.
// forma 0: disco em quad virado para a câmera (billboard opcional); forma 1: esfera/malha qualquer (fresnel).
// Opacidade, erosão e semente são por instância: um material em cache serve a vários orbes ao mesmo tempo.
// Uso por código: scripts/magia_profana.gd (acúmulo, orbe). Sem SCREEN_TEXTURE.
shader_type spatial;
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

uniform int forma : hint_range(0, 1) = 0;
uniform bool billboard = true;

// --- miolo (mistura alfa) ---
uniform vec4 cor_miolo : source_color = vec4(0.078, 0.047, 0.11, 0.85); // #140C1C
uniform float raio_miolo : hint_range(0.0, 0.5) = 0.26; // em UV (0,5 = borda do quad)
uniform float suave_miolo : hint_range(0.001, 0.3) = 0.05;

// --- aro e halo (soma, controlada por `aditivo`) ---
uniform vec4 cor_aro : source_color = vec4(0.922, 0.867, 1.0, 1.0); // #EBDDFF
uniform vec4 cor_energia : source_color = vec4(0.604, 0.294, 0.878, 1.0); // #9A4BE0
uniform float largura_aro : hint_range(0.0, 0.2) = 0.035;
uniform float alcance_halo : hint_range(0.0, 0.5) = 0.22; // quanto o halo passa do miolo
uniform float intensidade : hint_range(0.0, 4.0) = 0.55; // de dia ~0,45–0,6
uniform float brilho_centro : hint_range(0.0, 2.0) = 0.0; // pontinho claro no meio (projétil)
uniform float aditivo : hint_range(0.0, 1.0) = 1.0; // 1 = halo soma; 0 = halo em mistura alfa (sem estouro)

// --- movimento ---
uniform sampler2D ruido : filter_linear_mipmap, repeat_enable;
uniform float escala_ruido = 1.6;
uniform vec2 rolagem = vec2(0.15, -0.35); // UV/s
uniform float forca_ruido : hint_range(0.0, 0.3) = 0.08; // quanto o ruído torce as bordas
uniform float giro = 1.2; // rad/s do ruído em volta do centro

instance uniform float opacidade : hint_range(0.0, 1.0) = 1.0;
instance uniform float erosao : hint_range(0.0, 1.0) = 0.0; // 1 = some em pedaços
instance uniform float semente = 0.0;

void vertex() {
	if (billboard && forma == 0) {
		MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
		MODELVIEW_MATRIX = MODELVIEW_MATRIX * mat4(
				vec4(length(MODEL_MATRIX[0].xyz), 0.0, 0.0, 0.0),
				vec4(0.0, length(MODEL_MATRIX[1].xyz), 0.0, 0.0),
				vec4(0.0, 0.0, length(MODEL_MATRIX[2].xyz), 0.0),
				vec4(0.0, 0.0, 0.0, 1.0));
		MODELVIEW_NORMAL_MATRIX = mat3(MODELVIEW_MATRIX);
	}
}

void fragment() {
	float t = TIME + semente * 17.0;
	// distância ao centro: radial no disco; no modo esfera, 0 de frente e 0,5 na silhueta (fresnel)
	float dist;
	vec2 p = UV - 0.5;
	if (forma == 0) {
		dist = length(p);
	} else {
		dist = 0.5 * (1.0 - clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0));
		p = vec2(dist, 0.0);
	}
	float a = t * giro;
	mat2 gira = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a)));
	vec2 q = gira * p * escala_ruido + rolagem * t + vec2(semente);
	float n = texture(ruido, q).r;
	float n2 = texture(ruido, q * 2.1 - rolagem * t * 0.7).r;
	float torto = dist + (n - 0.5) * forca_ruido * 2.0;

	// miolo escuro
	float miolo = 1.0 - smoothstep(raio_miolo - suave_miolo, raio_miolo, torto);
	// aro fino claro, colado na borda do miolo
	float aro = 1.0 - smoothstep(0.0, max(0.001, largura_aro), abs(torto - raio_miolo));
	// halo roxo que se desfaz em fiapos fora do miolo
	float fora = clamp((torto - raio_miolo) / max(0.001, alcance_halo), 0.0, 1.0);
	float halo = (1.0 - fora) * (1.0 - fora) * step(raio_miolo - suave_miolo, torto) * mix(0.55, 1.0, n2);
	float centro = brilho_centro * (1.0 - smoothstep(0.0, raio_miolo * 0.45, dist));

	// erosão: o ruído decide quais pedaços somem primeiro
	float vivo = erosao <= 0.0 ? 1.0 : smoothstep(erosao - 0.08, erosao + 0.02, n) * (1.0 - step(0.999, erosao));
	float o = clamp(opacidade, 0.0, 1.0) * vivo;

	float a_miolo = cor_miolo.a * miolo * o;
	vec3 brilho = (cor_aro.rgb * aro + cor_energia.rgb * halo * (1.0 - miolo * 0.6)) * intensidade + cor_aro.rgb * centro * intensidade;
	brilho *= o;
	// pré-multiplicado: cor do miolo * alfa + brilho somado; a parte "não aditiva" do brilho entra no alfa
	float a_brilho = clamp(max(aro, halo) * intensidade, 0.0, 1.0) * o * (1.0 - aditivo);
	ALBEDO = cor_miolo.rgb * a_miolo * (1.0 - clamp(aro + centro, 0.0, 1.0)) + brilho;
	ALPHA = clamp(a_miolo + a_brilho, 0.0, 1.0);
}
