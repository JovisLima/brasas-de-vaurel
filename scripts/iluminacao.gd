## Luz de Vaurel: sol e lua em lados opostos, sombra com penumbra e fogo que ilumina o personagem.
##
## - Sol e lua são duas luzes direcionais. O sol vem sempre da esquerda da tela (sai de trás à esquerda de
##   manhã e vem para a frente à esquerda no fim da tarde, baixo nas pontas do dia = sombra comprida); a lua
##   vem da direita, alta e azulada. Só a que está acesa faz sombra (as duas juntas dividiriam o mapa de
##   sombra e custariam o dobro).
## - Penumbra de verdade (PCSS): cada luz tem um "tamanho" no céu (light_angular_distance). Com isso a sombra
##   sai nítida onde o objeto encosta no chão (pés, base das árvores) e vai borrando conforme a distância
##   entre o objeto e o chão cresce: o pé que sobe na passada borra, quem pula ou voa ganha sombra macia.
## - Fogo (tochas, braseiros, fogueiras, o Sino) ganha uma segunda luz que só acende os personagens
##   (camada PERSONAGEM): quem chega perto do fogo fica bem iluminado, sem estourar o chão em volta.
## Tudo segue a Qualidade gráfica (Opções): na Baixa não há penumbra nem sombra de fogo.
extends RefCounted

const Qualidade = preload("res://scripts/qualidade.gd")

## Camada de render dos personagens (jogadores, moradores, monstros). A camada 1 continua ligada neles.
const PERSONAGEM := 1 << 9
## Camada do que está parado em volta do Sino-Brasa, no lugar da camada 1 (ver `so_quem_se_mexe`).
const PARADO := 1 << 10

## Tamanho aparente do sol e da lua no céu, em graus, por qualidade (0 = sem penumbra, só o desfoque).
## Perto do sol real (0,5°). Com 2,2° o chão fazia sombra nele mesmo: uma trama de pontinhos na tela inteira,
## imagem ~10% mais escura e a sombra do personagem desfeita. Para alargar, medir antes o chão liso ao sol.
const PENUMBRA_SOL := {"alta": 0.6, "media": 0.5, "baixa": 0.0}
const PENUMBRA_LUA := {"alta": 0.6, "media": 0.5, "baixa": 0.0}

## Direção (graus, como rotation_degrees) do sol ao longo do dia: x = altura (negativo), y = giro.
## Giro negativo = a luz vem da esquerda da câmera. t = 0 manhã, 1 entardecer.
const SOL_GIRO_MANHA := -128.0
const SOL_GIRO_TARDE := -58.0
const SOL_ALTO_PONTAS := -20.0
const SOL_ALTO_MEIO := -52.0
## A lua: da direita, um pouco de trás, alta o bastante para a sombra não atravessar a vila inteira.
const LUA_ROTACAO := Vector3(-46.0, 62.0, 0.0)
const LUA_COR := Color(0.6, 0.7, 1.0)


## O clima de cada bioma por cima da hora do dia. "sol", "ambiente" e "ceu" multiplicam a cor; "nevoa" a
## densidade; "claro" a luz ambiente de dia; "noite" a luz ambiente à noite (as copas fecham o luar).
const LUZ_BIOMA := {
	"vila": {},
	"campina": {"sol": Color(1.0, 0.98, 0.92)},
	"bosque": {"sol": Color(0.98, 1.0, 0.86), "ambiente": Color(0.86, 1.0, 0.92), "ceu": Color(0.9, 1.0, 0.93), "nevoa": 1.4, "claro": 1.1, "noite": 1.9},
	"pedreira": {"sol": Color(1.0, 0.97, 0.92), "ambiente": Color(0.96, 0.98, 1.05)},
	"salinas": {"sol": Color(0.86, 0.84, 0.81), "ambiente": Color(0.95, 1.0, 1.08), "claro": 0.85, "nevoa": 0.8},
	"canion": {"sol": Color(1.0, 0.9, 0.74), "ambiente": Color(1.06, 0.95, 0.94), "ceu": Color(1.1, 0.97, 0.86), "nevoa": 1.3, "claro": 1.1, "noite": 1.35},
	"cinzas": {"sol": Color(0.92, 0.82, 0.74), "ambiente": Color(0.96, 0.92, 0.96), "ceu": Color(0.95, 0.86, 0.84), "nevoa": 1.15, "claro": 0.75},
	"gelo": {"sol": Color(0.8, 0.87, 0.97), "ambiente": Color(0.86, 0.98, 1.16), "ceu": Color(0.92, 1.0, 1.1), "nevoa": 1.3, "claro": 0.78},
	"charco": {"sol": Color(0.94, 0.97, 0.82), "ambiente": Color(0.9, 1.0, 0.95), "ceu": Color(0.84, 0.94, 0.86), "nevoa": 2.0, "claro": 1.2, "noite": 2.1},
}


static func penumbra(tabela: Dictionary) -> float:
	return float(tabela.get(Qualidade.atual(), 0.0))


## Sol e lua da cena. Devolve [sol, lua].
static func montar_ceu(main: Node3D) -> Array:
	var sol := DirectionalLight3D.new()
	sol.name = "Sol"
	sol.rotation_degrees = Vector3(SOL_ALTO_MEIO, lerpf(SOL_GIRO_MANHA, SOL_GIRO_TARDE, 0.4), 0)
	sol.shadow_enabled = true
	sol.light_energy = 1.0
	sol.light_color = Color(1.0, 0.93, 0.82)
	_sombra(sol)
	main.add_child(sol)
	var lua := DirectionalLight3D.new()
	lua.name = "Lua"
	lua.rotation_degrees = LUA_ROTACAO
	lua.shadow_enabled = false
	lua.light_energy = 0.0
	lua.light_color = LUA_COR
	lua.visible = false
	_sombra(lua)
	main.add_child(lua)
	return [sol, lua]


## Ajustes de sombra que valem para as duas: pouco afastamento (sem "vão" entre o pé e a sombra) e
## a borda que a penumbra pede. Os valores da Qualidade (distância, faixas) entram em Qualidade.aplicar.
static func _sombra(l: DirectionalLight3D) -> void:
	l.shadow_bias = 0.05
	l.shadow_normal_bias = 1.5
	l.directional_shadow_blend_splits = true
	l.directional_shadow_fade_start = 0.85


## Quanto a sombra passa do ponto mais fundo que aparece (a medida de alcance_camera.gd já vai um pouco além da tela): o
## fim dela some aos poucos fora da vista.
const FOLGA_FOCO := 1.05


## Sombra só no que a câmera do jogo vê. `fundo` = profundidade (m) do chão mais longe na tela. É um mapa só, do
## tamanho da vista, no lugar das faixas até 70 m: cada coisa é desenhada na sombra uma vez (antes até quatro) e o
## mapa inteiro cai no que aparece, então a sombra perto do personagem e dos colossos sai mais nítida, não menos.
static func focar_sombra(sol: DirectionalLight3D, lua: DirectionalLight3D, fundo: float) -> void:
	# de 2 em 2 m: mudar o tamanho do mapa a cada passo faria a borda das sombras tremer em morro
	var ate := minf(ceilf(fundo * FOLGA_FOCO * 0.5) * 2.0, float(Qualidade.DADOS[Qualidade.atual()]["sombra"]))
	for l in [sol, lua]:
		if l == null:
			continue
		if l.directional_shadow_mode != DirectionalLight3D.SHADOW_ORTHOGONAL:
			l.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
			l.directional_shadow_fade_start = 0.92
		if absf(l.directional_shadow_max_distance - ate) > 0.1:
			l.directional_shadow_max_distance = ate


## Sombra larga, em faixas (cenas, modo foto, tela principal): a câmera baixa vê longe e de perto ao mesmo tempo.
static func abrir_sombra(sol: DirectionalLight3D, lua: DirectionalLight3D) -> void:
	var d: Dictionary = Qualidade.DADOS[Qualidade.atual()]
	for l in [sol, lua]:
		if l == null:
			continue
		l.directional_shadow_max_distance = float(d["sombra"])
		l.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS if int(d["faixas"]) == 4 else DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
		l.directional_shadow_fade_start = 0.85


## Reaplica a penumbra (troca de qualidade).
static func aplicar(sol: DirectionalLight3D, lua: DirectionalLight3D) -> void:
	if sol != null:
		sol.light_angular_distance = penumbra(PENUMBRA_SOL)
		# com penumbra o próprio PCSS amacia; sem ela, um desfoque leve evita a borda em degraus
		sol.shadow_blur = 1.0 if sol.light_angular_distance > 0.0 else 1.5
	if lua != null:
		lua.light_angular_distance = penumbra(PENUMBRA_LUA)
		lua.shadow_blur = 0.9 if lua.light_angular_distance > 0.0 else 2.0


## Direção do sol na hora `t` (0 manhã, 1 entardecer).
static func giro_do_sol(t: float) -> Vector3:
	var alto := sin(clampf(t, 0.0, 1.0) * PI)
	return Vector3(lerpf(SOL_ALTO_PONTAS, SOL_ALTO_MEIO, alto), lerpf(SOL_GIRO_MANHA, SOL_GIRO_TARDE, t), 0.0)


## Troca de dia para noite e de volta: a que apaga perde a sombra só quando já está fraca.
## `noite` vai de 0 (dia) a 1 (noite) aos poucos; as energias finais já vêm calculadas.
static func cruzar(sol: DirectionalLight3D, lua: DirectionalLight3D, noite: float, energia_sol: float, energia_lua: float) -> void:
	sol.light_energy = energia_sol * (1.0 - noite)
	lua.light_energy = energia_lua * noite
	sol.visible = sol.light_energy > 0.01
	lua.visible = lua.light_energy > 0.01
	# só uma faz sombra por vez (a mais forte)
	var sol_manda := sol.light_energy >= lua.light_energy
	sol.shadow_enabled = sol_manda
	lua.shadow_enabled = not sol_manda


## Marca um personagem (todas as malhas dentro de `n`) para receber o realce das luzes de fogo.
static func marcar_personagem(n: Node) -> void:
	if n is VisualInstance3D:
		(n as VisualInstance3D).layers |= PERSONAGEM
	for c in n.get_children():
		marcar_personagem(c)


## Deixa uma luz de fogo com cara de fogo e acrescenta o realce nos personagens.
## `forte` = fogueira grande ou o Sino: faz sombra dos personagens na Alta.
static func fogo(l: OmniLight3D, forte: bool = false) -> OmniLight3D:
	# cai mais rápido perto da borda: um círculo de luz quente bem marcado, não um borrão
	l.omni_attenuation = 1.6
	l.light_specular = 0.25
	l.distance_fade_enabled = true
	l.distance_fade_begin = 55.0
	l.distance_fade_length = 15.0
	if forte and Qualidade.atual() == "alta":
		l.shadow_enabled = true
		l.shadow_bias = 0.08
		l.shadow_normal_bias = 1.5
		l.light_size = 0.25  # penumbra das sombras do fogo
		l.distance_fade_shadow = 30.0
	var r := OmniLight3D.new()
	r.name = "RealcePersonagem"
	r.light_color = l.light_color.lerp(Color(1.0, 0.85, 0.65), 0.2)
	r.light_energy = maxf(l.light_energy, 0.8) * 1.3
	r.omni_range = l.omni_range * 1.15
	r.omni_attenuation = 1.3
	r.light_cull_mask = PERSONAGEM
	r.light_specular = 0.4
	r.distance_fade_enabled = true
	r.distance_fade_begin = 40.0
	r.distance_fade_length = 10.0
	l.add_child(r)
	return l


## Tira da sombra de uma luz de fogo o que está parado em volta dela: relevo, lajes, casas, arbustos. A sombra de
## uma luz pontual é refeita em volta inteira (seis vistas) a cada quadro em que alguém anda por perto, e na praça
## sempre tem alguém: eram 595 mil triângulos por quadro, 40% só das lajes, sem mudar a imagem (27/12/2026).
## Gente, bicho, monstro e o que estiver dentro de `menos` (o próprio Sino) continuam fazendo sombra. Chamar com o
## cenário montado e antes de chegar quem anda; o que for construído depois faz sombra como antes, só custa mais.
static func so_quem_se_mexe(luz: OmniLight3D, cenario: Node, alcance: float, menos: Node) -> void:
	luz.shadow_caster_mask = 0xFFFFFFFF ^ PARADO
	var o := luz.global_position
	for no in cenario.find_children("*", "GeometryInstance3D", true, false):
		var g := no as GeometryInstance3D
		if g.layers & PERSONAGEM or menos.is_ancestor_of(g) or _tem_esqueleto(g):
			continue
		var caixa: AABB = g.global_transform * g.get_aabb()
		if o.distance_to(o.clamp(caixa.position, caixa.end)) <= alcance:
			g.layers = (g.layers & ~1) | PARADO


## Ferramenta na mão, chapéu, pano: segue um personagem.
static func _tem_esqueleto(no: Node) -> bool:
	var p := no.get_parent()
	while p != null:
		if p is Skeleton3D:
			return true
		p = p.get_parent()
	return false
