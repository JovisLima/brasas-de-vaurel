// Luz por cima de um corpo: a arma acesa na carga e na habilidade, e o contorno de 0,15 s de quem foi acertado.
// Vai em material_overlay, então não mexe na cor de verdade do modelo. Só visual. Uso: vfx_cortes.acesa / contorno.
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_back, shadows_disabled, fog_disabled;

uniform sampler2D ruidos : filter_linear_mipmap, repeat_enable;
uniform float forca = 0.0;       // 0–1
uniform float beira = 2.2;       // expoente do contorno: menor = mais largo
uniform float veios = 1.0;       // 0 = só o contorno
uniform float incha = 0.004;     // m para fora, para não brigar com a superfície
uniform float brilho = 1.0;
uniform vec3 cor_miolo : source_color = vec3(1.0, 0.93, 0.8);
uniform vec3 cor_luz : source_color = vec3(1.0, 0.5, 0.16);

varying vec3 v_l;

void vertex() {
	VERTEX += NORMAL * incha;
	v_l = VERTEX;
}

void fragment() {
	float f = pow(1.0 - clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0), beira);
	float v = texture(ruidos, vec2(v_l.x + v_l.z, v_l.y * 0.8 - TIME * 0.35) * 1.3).a;
	float n = texture(ruidos, vec2(v_l.x - v_l.z, v_l.y - TIME * 0.6) * 0.7).b;
	float l = f * 1.1 + veios * (smoothstep(0.72, 0.98, v) * 0.9 + n * n * 0.35);
	l *= forca;
	float m = smoothstep(0.75, 1.3, l);
	ALBEDO = mix(cor_luz, cor_miolo, m) * l * brilho;
}
