## As cores de cada colosso (e das variantes elementais), o que escapa do corpo dele na fase 2 e a morte. SÓ VISUAL: roda
## em cada máquina, não mexe em vida, dano nem IA. O desenho de cada golpe, da fúria e da morte está em
## scripts/vfx_golpes/<colosso>.gd.
## Orçamento (Qualidade alta/média; "baixa" = metade das partículas e sem luz): fúria e morte ≤ 150 partículas e ≤ 2 luzes
## curtas sem sombra por efeito.
extends RefCounted

const C = preload("res://scripts/vfx_camadas.gd")
const MagiaProfana = preload("res://scripts/magia_profana.gd")
const Elementos = preload("res://scripts/elementos.gd")

const AURA := "AuraFase2"


# ---------------------------------------------------------------- paletas

## Paleta do colosso: chaves de vfx_camadas + "aviso" (a cor do aviso no chão), "queimado" (faixa da desintegração) e
## "materia" (peças 3D).
## `kind` pode trazer a variante elemental ("carapacu:fogo", boss.kind_fx): aí a cor é a do elemento.
static func paleta(kind: String) -> Dictionary:
	if ":" in kind:
		return Elementos.paleta(kind.get_slice(":", 1))
	match kind:
		"carapacu": # gelo e casco verde-água
			return C.paleta(Color(0.34, 0.74, 0.72), {"nucleo": Color(0.86, 1.0, 0.98), "borda": Color(0.1, 0.3, 0.3),
					"fumaca": Color(0.62, 0.7, 0.72), "acento": Color(0.82, 0.95, 1.0), "aviso": Color(0.25, 0.85, 0.8),
					"queimado": Color(0.06, 0.12, 0.13), "materia": "gelo"})
		"mae_lodo": # lodo seco com brasa por dentro
			return C.paleta(Color(0.55, 0.42, 0.22), {"nucleo": Color(1.0, 0.8, 0.5), "borda": Color(0.22, 0.15, 0.07),
					"fumaca": Color(0.42, 0.36, 0.26), "acento": Color(1.0, 0.55, 0.18), "aviso": Color(0.9, 0.62, 0.25),
					"queimado": Color(0.1, 0.07, 0.03), "materia": "lodo",
					# o barro e o musgo do corpo dela
					"materia_a": Color(0.12, 0.092, 0.058), "materia_b": Color(0.335, 0.285, 0.175), "materia_c": Color(0.53, 0.5, 0.28)})
		"tecelao": # brasa e fios sobre cinza
			return C.paleta(Color(1.0, 0.48, 0.16), {"nucleo": Color(1.0, 0.88, 0.65), "borda": Color(0.34, 0.12, 0.04),
					"fumaca": Color(0.3, 0.29, 0.31), "acento": Color(1.0, 0.8, 0.45), "aviso": Color(1.0, 0.55, 0.2),
					"queimado": Color(0.08, 0.06, 0.06), "materia": "fio"})
		"arauto": # sino dourado e ferrugem
			return C.paleta(Color(0.96, 0.74, 0.3), {"nucleo": Color(1.0, 0.95, 0.75), "borda": Color(0.4, 0.22, 0.08),
					"fumaca": Color(0.4, 0.3, 0.22), "acento": Color(0.9, 0.45, 0.2), "aviso": Color(1.0, 0.8, 0.35),
					"queimado": Color(0.12, 0.07, 0.03), "materia": "bronze"})
		"eco": # pedra e poeira do cânion com veios de brasa
			return C.paleta(Color(0.78, 0.62, 0.45), {"nucleo": Color(1.0, 0.86, 0.62), "borda": Color(0.3, 0.22, 0.15),
					"fumaca": Color(0.58, 0.5, 0.4), "acento": Color(1.0, 0.5, 0.15), "aviso": Color(1.0, 0.62, 0.3),
					"queimado": Color(0.1, 0.07, 0.05), "materia": "pedra",
					# o arenito do corpo dele: é também a pedra que ele arranca, atira e faz subir do chão
					"materia_a": Color(0.215, 0.12, 0.078), "materia_b": Color(0.6, 0.395, 0.27), "materia_faixa": Color(0.82, 0.58, 0.4)})
		"sentinela": # pedra do Sino Velho e badalo de bronze
			return C.paleta(Color(0.86, 0.66, 0.36), {"nucleo": Color(1.0, 0.92, 0.7), "borda": Color(0.34, 0.27, 0.19),
					"fumaca": Color(0.56, 0.52, 0.46), "acento": Color(1.0, 0.75, 0.35), "aviso": Color(1.0, 0.78, 0.4),
					"queimado": Color(0.1, 0.08, 0.06), "materia": "bronze"})
		"silencio": # escuridão fria; a única brasa é o acento
			return C.paleta(Color(0.6, 0.66, 0.74), {"nucleo": Color(0.9, 0.94, 1.0), "borda": Color(0.05, 0.05, 0.07),
					"fumaca": Color(0.05, 0.05, 0.06), "acento": Color(1.0, 0.6, 0.25), "aviso": Color(0.5, 0.4, 0.9),
					"queimado": Color(0.02, 0.02, 0.03), "materia": "sombra",
					# tinta: o preto, o que aparece entre as cerdas, e o lodo das poças (vfx_tinta.gd, lodo.gdshaderinc)
					"tinta_a": Color(0.018, 0.014, 0.032), "tinta_b": Color(0.13, 0.1, 0.22),
					"materia_a": Color(0.02, 0.018, 0.035), "materia_b": Color(0.07, 0.055, 0.12), "materia_c": Color(0.3, 0.24, 0.5)})
	# colosso novo: brasa âmbar (assinatura do jogo)
	return C.paleta(Color(1.0, 0.5, 0.2), {"aviso": Color(1.0, 0.35, 0.2), "queimado": Color(0.08, 0.05, 0.04)})


# ---------------------------------------------------------------- fase 2

## O que fica no corpo depois da virada (a virada em si é o golpe "furia" de cada um): chamado por boss._virar_fase nas
## duas máquinas, e serve ao convidado que entra com o colosso já enfurecido.
static func aura(boss) -> void:
	if boss == null or not is_instance_valid(boss):
		return
	var visual: Node3D = boss.visual
	if visual == null or not C.ok(visual) or visual.has_node(AURA):
		return
	# o que escapa do corpo dele daqui em diante (scripts/vfx_golpes/<colosso>.gd, `em_furia`)
	var no: Node = load("res://scripts/vfx_golpes/base.gd").aura(boss)
	if no != null:
		no.name = AURA
		visual.add_child(no)


# ---------------------------------------------------------------- morte

## O fim de cada um, no lugar em que caiu, igual no anfitrião (enemy._remove) e no convidado (main._aplicar_inimigos):
## a animação "morrer" e o que o corpo vira estão em scripts/vfx_golpes/<colosso>.gd, função `morre`.
static func morte(visual: Node3D, kind: String, main: Node = null) -> void:
	if visual == null or not is_instance_valid(visual) or not visual.is_inside_tree():
		return
	if main == null or not is_instance_valid(main):
		main = visual.get_tree().current_scene
	if main == null:
		return
	var aura_no := visual.get_node_or_null(AURA)
	if aura_no != null:
		aura_no.queue_free()
	if main.has_method("colosso_caiu"):
		main.colosso_caiu(visual.global_position)
	if not load("res://scripts/vfx_golpes/base.gd").morrer(visual, kind, main):
		MagiaProfana.desintegrar(visual, 3.5, paleta(kind))

