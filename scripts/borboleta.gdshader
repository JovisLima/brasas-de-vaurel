// Borboletas (bichos_vila.gd): um MultiMesh só; cada cópia fica em volta de uma moita de flores.
// O voo (voltas tortas, sobe e desce) e o bater das asas são feitos aqui. INSTANCE_CUSTOM = (fase,
// raio do voo em metros, tom, 0). De noite "dia" vai a 0 e elas encolhem até sumir.
shader_type spatial;
render_mode cull_disabled, specular_disabled;

uniform float dia = 1.0;
varying vec3 tom;
varying float perto;

void vertex() {
	float f = INSTANCE_CUSTOM.x * 60.0;
	float t = TIME * 0.7 + f;
	float r = INSTANCE_CUSTOM.y;
	// de tempos em tempos pousa: as asas quase param e ela desce na flor
	float pousa = smoothstep(0.55, 0.8, sin(t * 0.31 + f));
	vec3 onde = vec3(sin(t * 0.9) + 0.5 * sin(t * 2.3 + 1.0), 0.0, cos(t * 0.7) + 0.5 * sin(t * 1.9)) * r * (1.0 - pousa * 0.85);
	onde.y = mix(0.75 + 0.3 * sin(t * 1.7) + 0.12 * sin(t * 6.0), 0.42, pousa);
	vec3 vel = vec3(0.9 * cos(t * 0.9) + 1.15 * cos(t * 2.3 + 1.0), 0.0, -0.7 * sin(t * 0.7) + 0.95 * cos(t * 1.9));
	float g = atan(vel.x, vel.z);
	float bate = mix(sin(TIME * 22.0 + f) * 1.05, 0.9 + 0.35 * sin(TIME * 2.2 + f), pousa);
	vec3 v = VERTEX * dia;
	float lado = sign(v.x);
	v = vec3(cos(bate) * abs(v.x) * lado, sin(bate) * abs(v.x), v.z);
	float c = cos(g);
	float s = sin(g);
	v = vec3(v.x * c + v.z * s, v.y, -v.x * s + v.z * c);
	VERTEX = v + onde;
	NORMAL = vec3(0.0, 1.0, 0.0);
	float k = INSTANCE_CUSTOM.z;
	tom = k < 0.34 ? vec3(0.86, 0.5, 0.16) : (k < 0.67 ? vec3(0.9, 0.86, 0.68) : vec3(0.36, 0.5, 0.78));
}

void fragment() {
	// asa pintada: um lobo grande na frente e um menor atrás; UV.x sai do corpo para a ponta
	vec2 p = UV;
	float a = length((p - vec2(0.44, 0.33)) / vec2(0.46, 0.3));
	float b = length((p - vec2(0.33, 0.74)) / vec2(0.33, 0.24));
	float d = min(a, b);
	if (d > 1.0) {
		discard;
	}
	vec3 c = mix(tom, tom * 0.65, smoothstep(0.0, 0.5, p.x) * 0.4);
	c = mix(c, vec3(0.13, 0.09, 0.07), smoothstep(0.72, 0.84, d));
	c = mix(c, vec3(0.92, 0.88, 0.8), (1.0 - smoothstep(0.045, 0.06, length(p - vec2(0.72, 0.24)))) * 0.9);
	ALBEDO = c;
	ROUGHNESS = 0.95;
	BACKLIGHT = c * 0.4;
}
