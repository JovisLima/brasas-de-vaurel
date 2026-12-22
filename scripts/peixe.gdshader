// Peixe dos lagos e da beira do mar (peixes.gd): nada ondulando o corpo; dentro d'água fica com a cor
// da água e é desenhado por cima dela (a superfície é quase opaca), preso no gelo fica azulado e duro.
// COLOR da instância: r = quanto está debaixo d'água, g = quanto se debate, b = fase, a = preso no gelo.
shader_type spatial;
render_mode blend_mix, diffuse_burley, specular_schlick_ggx, cull_back, depth_draw_always, skip_vertex_transform;

uniform sampler2D textura : source_color, filter_linear_mipmap;
uniform vec3 agua : source_color = vec3(0.24, 0.37, 0.4);
uniform vec3 gelo : source_color = vec3(0.33, 0.47, 0.54);
// metade do comprimento do peixe no modelo e o eixo do comprimento (1 = x, 0 = z)
uniform float meio = 0.5;
uniform float eixo_x = 1.0;

varying vec4 estado;

void vertex() {
	estado = COLOR;
	float ao_longo = mix(VERTEX.z, VERTEX.x, eixo_x) / meio;
	float f = estado.b * 40.0;
	// congelado, o corpo para no meio da curva
	float nada = mix(sin(TIME * mix(6.0, 19.0, estado.g) + f - ao_longo * 2.6), sin(f - ao_longo * 2.6), estado.a);
	float onda = nada * mix(0.09, 0.2, estado.g) * meio * (0.35 + 0.65 * abs(ao_longo));
	VERTEX.z += onda * eixo_x;
	VERTEX.x += onda * (1.0 - eixo_x);
	vec4 v = MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	VERTEX = v.xyz;
	NORMAL = normalize((MODELVIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	// debaixo d'água: puxa a profundidade para a frente da superfície (só ela, a peça não muda de tamanho)
	vec4 frente = v;
	frente.xyz *= 1.0 - 0.9 * estado.r / max(length(v.xyz), 1.0);
	vec4 cl = PROJECTION_MATRIX * v;
	vec4 cf = PROJECTION_MATRIX * frente;
	cl.z = cf.z / cf.w * cl.w;
	POSITION = cl;
}

void fragment() {
	vec3 c = texture(textura, UV).rgb;
	c = mix(c, agua, estado.r * 0.42);
	c = mix(c, gelo, estado.a * 0.5);
	ALBEDO = c;
	ROUGHNESS = mix(0.55, 0.9, estado.r);
	SPECULAR = 0.2;
	ALPHA = mix(1.0, 0.82, estado.r) * mix(1.0, 0.95, estado.a);
}
