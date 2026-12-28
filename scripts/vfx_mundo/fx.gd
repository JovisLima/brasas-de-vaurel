## Mostruário dos efeitos de uso geral (scripts/vfx_basico.gd) para o palco `tests/palco_mundo.tscn`.
extends RefCounted

const B = preload("res://scripts/vfx_basico.gd")
const Combate = preload("res://scripts/combate.gd")
const Util = preload("res://scripts/util.gd")

const MOSTRA := ["burst_madeira", "burst_pedra", "burst_agua", "burst_brasa", "burst_premio", "burst_poeira", "burst_magia", "burst_pena", "burst_muro", "burst_some",
	"smoke_rola", "smoke_alto", "smoke", "smoke_colosso", "faiscas", "faiscas_forte", "anel", "anel_grande", "cuspe_fogo", "cuspe_gelo", "cuspe_lodo",
	"arma_rara", "rastro", "rastro_forte", "borda_leve", "borda", "desintegra"]


static func mostra(raiz: Node, nome: String, pos: Vector3) -> void:
	var peito := pos + Vector3(0, 1.0, 0)
	match nome:
		"burst_madeira":
			Fx.burst(peito, Color(0.55, 0.38, 0.2), 8, 4.0, 0.12, 0.6)
		"burst_pedra":
			Fx.burst(peito, Color(0.55, 0.52, 0.5), 8, 4.0, 0.12, 0.6)
		"burst_agua":
			Fx.burst(pos + Vector3(0, 0.1, 0), Color(0.86, 0.93, 0.95), 10, 3.0, 0.09, 0.6)
		"burst_brasa":
			Fx.burst(peito, Color(1.0, 0.6, 0.25), 6, 4.0, 0.08, 0.35)
		"burst_premio":
			Fx.burst(peito, Color(1.0, 0.8, 0.35), 24, 4.0, 0.12, 0.8)
		"burst_poeira":
			Fx.burst(pos + Vector3(0, 0.5, 0), Color(0.6, 0.55, 0.48, 0.55), 12, 3.5, 0.9, 1.6, 0.6)
		"burst_magia":
			Fx.burst(peito, Color(0.6, 0.45, 1.0), 24, 6.0, 0.25, 1.0)
		"burst_pena":
			Fx.burst(pos + Vector3(0, 0.6, 0), Color(0.85, 0.72, 0.55), 6, 1.6, 0.05, 0.7, -2.0)
		"burst_muro":
			Fx.burst(pos + Vector3(0, 1.8, 0), Color(0.62, 0.57, 0.5), 18, 6.0, 0.22, 0.9)
		"burst_some":
			Fx.burst(peito, Color(0.75, 0.72, 0.8), 18, 2.5, 0.1, 0.8)
		"smoke_rola":
			Fx.smoke(pos + Vector3(0, 0.2, 0), 0.4)
		"smoke_alto":
			Fx.smoke(pos + Vector3(0, 3.6, 0), 0.6)
		"smoke":
			Fx.smoke(pos + Vector3(0, 0.8, 0), 1.0)
		"smoke_colosso":
			Fx.smoke(pos + Vector3(0, 2.0, 0), 3.0)
		"faiscas", "faiscas_forte":
			Fx.faiscas(peito, pos + Vector3(-1.5, 1.0, 0), Color(1.0, 0.8, 0.45), nome == "faiscas_forte")
		"anel":
			Util.ring(raiz, pos, Color(1.0, 0.6, 0.25), 2.4)
		"anel_grande":
			Util.ring(raiz, pos, Color(1.0, 0.55, 0.2), 6.0)
		"cuspe_fogo", "cuspe_gelo", "cuspe_lodo":
			var cor: Color = {"cuspe_fogo": Color(1.0, 0.45, 0.15), "cuspe_gelo": Color(0.55, 0.85, 1.0), "cuspe_lodo": Color(0.6, 0.85, 0.3)}[nome]
			load("res://scripts/enemy.gd").desenhar_cuspe(raiz, pos + Vector3(-3.2, 1.1, 0), pos + Vector3(2.4, 0.2, 0.6), cor)
		"rastro", "rastro_forte":
			var no := Node3D.new()
			raiz.add_child(no)
			no.global_position = pos
			Combate.rastro(no, Vector3(0, 0, 1), 2.2, Combate.cor_da_arma({"raridade": "raro"}, nome == "rastro_forte"), nome == "rastro_forte")
			no.queue_free()
		"borda", "borda_leve":
			Combate.borda_de_dano(raiz, 0.4 if nome == "borda" else 0.08)
		"desintegra":
			var quem: Node3D = load("res://assets/modelos/tripo/jog_base_masculino.glb").instantiate()
			raiz.add_child(quem)
			quem.global_position = pos
			load("res://scripts/magia_profana.gd").desintegrar(quem, 1.4)
		"arma_rara":
			load("res://scripts/equipamento.gd").faiscas(raiz, peito, Color(0.4, 0.72, 1.0), 0.25, 10)
