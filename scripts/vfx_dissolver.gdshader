// Dissolução/erosão genérica (componente de VFX reutilizável). Só visual.
// Mantém a aparência original (textura + cor + cor de vértice) e vai "comendo" o corpo ao longo de uma direção
// (padrão: de baixo para cima no mundo), com ruído de pedaços grandes, borda emissiva e faixa queimada antes do corte.
// Iluminado e fosco (sem especular) para o corpo não "achatar" ao trocar o material; a borda vem da emissão.
// `progresso`, `altura_min` e `altura_max` são por instância: um material serve a todos os corpos com a mesma textura.
// Uso por código: scripts/magia_profana.gd (desintegrar). Sem SCREEN_TEXTURE.
shader_type spatial;
render_mode cull_disabled, specular_disabled, depth_draw_opaque;

// --- aparência original ---
uniform sampler2D textura : source_color, filter_linear_mipmap, repeat_enable;
uniform bool usar_textura = false;
uniform vec4 cor_original : source_color = vec4(1.0);
uniform bool usar_cor_vertice = false;
uniform vec2 uv_escala = vec2(1.0);
uniform vec2 uv_desloc = vec2(0.0);
uniform float corte_alfa : hint_range(0.0, 1.0) = 0.0; // > 0: recorta a transparência da textura (folhas, cabelo)

// --- erosão ---
instance uniform float progresso : hint_range(0.0, 1.0) = 0.0; // 0 = inteiro, 1 = sumiu
instance uniform float altura_min = 0.0; // medido ao longo de `direcao` (mundo)
instance uniform float altura_max = 2.0;
uniform vec3 direcao = vec3(0.0, 1.0, 0.0); // por onde a erosão sobe (normalizada no shader)
uniform sampler2D ruido : filter_linear_mipmap, repeat_enable;
uniform float escala_ruido = 0.9; // ciclos por metro (baixo = pedaços grandes)
uniform float forca_ruido : hint_range(0.0, 1.0) = 0.45; // 0 = linha reta, 1 = só ruído
uniform vec2 rolagem = vec2(0.0, 0.0); // o ruído "escorre" (m/s em UV do ruído)

// --- borda ---
uniform vec4 cor_borda : source_color = vec4(0.604, 0.294, 0.878, 1.0); // #9A4BE0
uniform vec4 cor_miolo_borda : source_color = vec4(0.922, 0.867, 1.0, 1.0); // #EBDDFF
uniform float largura_borda : hint_range(0.0, 0.3) = 0.06;
uniform float intensidade : hint_range(0.0, 8.0) = 1.8;
uniform vec4 cor_queimado : source_color = vec4(0.078, 0.047, 0.11, 1.0); // #140C1C
uniform float largura_queimado : hint_range(0.0, 0.5) = 0.14;

void fragment() {
	// posição no mundo medida no fragmento (já com o esqueleto aplicado: em malhas com ossos, no renderizador
	// Compatibility, MODEL_MATRIX × VERTEX no vertex() não batia com a altura real e o corpo quase não sumia)
	vec3 mundo = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 v_rel = mundo - NODE_POSITION_WORLD; // relativo à origem do objeto: o ruído não "desliza" se ele se mover
	float v_h = dot(mundo, normalize(direcao));
	vec4 base = cor_original;
	if (usar_textura) {
		base *= texture(textura, UV * uv_escala + uv_desloc);
	}
	if (usar_cor_vertice) {
		base *= COLOR;
	}
	if (corte_alfa > 0.0 && base.a < corte_alfa) {
		discard;
	}
	// ruído em dois planos (barato, sem FBM): pedaços grandes que não esticam nas laterais
	vec2 r = rolagem * TIME;
	float n = texture(ruido, v_rel.xz * escala_ruido + r).r * 0.5
			+ texture(ruido, v_rel.xy * escala_ruido + vec2(0.37, 0.71) - r).r * 0.5;
	float h = clamp((v_h - altura_min) / max(0.001, altura_max - altura_min), 0.0, 1.0);
	float valor = mix(h, n, forca_ruido);
	float margem = largura_borda + largura_queimado + 0.001;
	float corte = mix(-margem, 1.0 + margem, progresso);
	float d = valor - corte;
	if (d < 0.0) {
		discard;
	}
	float borda = 1.0 - smoothstep(0.0, max(0.0005, largura_borda), d);
	float queimado = 1.0 - smoothstep(0.0, max(0.0005, largura_borda + largura_queimado), d);
	vec3 alb = mix(base.rgb, cor_queimado.rgb, queimado * 0.9);
	if (!FRONT_FACING) {
		alb = cor_queimado.rgb; // o "oco" que aparece pelos buracos é escuro
	}
	ALBEDO = alb;
	ROUGHNESS = 1.0;
	// miolo claro só bem rente ao corte (fino); o resto da borda é roxo
	vec3 emis = mix(cor_borda.rgb, cor_miolo_borda.rgb, pow(borda, 6.0));
	EMISSION = emis * borda * intensidade;
}
