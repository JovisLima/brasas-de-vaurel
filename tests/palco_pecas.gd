## Mostruário da caixa de peças (scripts/vfx_malhas.gd) na luz do jogo, com um boneco de 1,85 m para dar a escala.
##   xvfb-run -a godot --path . --rendering-driver vulkan --fixed-fps 30 --resolution 640x400 \
##     res://tests/palco_pecas.tscn -- <pasta> [dia|noite] [chao=vila] [depois=0.05,0.15,…] <peça>[:<paleta>[:<matéria>]] ...
## `paleta` = nome de um colosso (VfxColossos.paleta). Folha: python3 tools/folha_fotos.py <pasta>
extends "res://tests/palco_colossos.gd"

const Vm = preload("res://scripts/vfx_malhas.gd")
const VfxC = preload("res://scripts/vfx_colossos.gd")

var perto := 1.0


func _process(_d: float) -> void:
	pass


## peça → [quanto de cena ela pede (m), chamada]
func _pecas(pal: Dictionary) -> Dictionary:
	var o := Vector3.ZERO
	var f := Vector3(1, 0, 0.25).normalized()
	return {
		"malhas": [7.0, func():
			for i in 10:
				var nm: String = ["espinho_0", "espinho_1", "espinho_2", "espinho_3", "cristal_0", "cristal_1", "cristal_2", "lasca_0", "pedregulho", "bloco"][i]
				var mi := Vm.solta(palco, nm, 2.0 if i < 7 else 1.6, pal)
				mi.position = Vector3(-6.5 + (i % 5) * 3.2, 0.7 if i >= 7 else 0.0, -2.0 if i < 5 else 2.4)],
		"linha": [9.0, func(): Vm.linha_espinhos(palco, o - f * 6.0, f, pal, {"qtd": 8, "de_altura": 1.3, "ate_altura": 4.0, "intervalo": 0.11})],
		"linha_jogador": [4.0, func(): Vm.linha_espinhos(palco, o - f * 2.6, f, pal, {"qtd": 7, "de_altura": 0.5, "ate_altura": 1.6, "intervalo": 0.07})],
		"leque_jogador": [5.0, func(): Vm.linha_espinhos(palco, o - f * 3.4, f, pal, {"qtd": 8, "de_altura": 0.6, "ate_altura": 1.9, "intervalo": 0.06, "leque": 3})],
		"flor": [7.0, func(): Vm.flor(palco, o, 3.6, pal)],
		"flor_anel": [7.0, func(): Vm.flor(palco, o, 5.0, pal, {"vazio": 0.75, "aneis": 1, "altura": 2.6, "qtd": 14})],
		"flor_jogador": [3.0, func(): Vm.flor(palco, o, 1.2, pal, {"qtd": 9})],
		"lajes": [7.0, func(): Vm.lajes(palco, o, 4.0, pal); Vm.cratera(palco, o, 5.6, pal)],
		"cratera": [7.0, func(): Vm.cratera(palco, o, 5.0, pal)],
		"fenda": [8.0, func(): Vm.fenda(palco, o - f * 7.0, o + f * 7.0, 2.4, pal, {"abre": 0.4})],
		"petalas": [7.0, func(): Vm.petalas(palco, o, 4.0, 2.6, pal)],
		"petalas_lasca": [7.0, func(): Vm.petalas(palco, o, 4.4, 1.4, pal, {"pontas": "lasca", "curva": 1.0})],
		"petalas_agulha": [7.0, func(): Vm.petalas(palco, o, 4.6, 0.8, pal, {"pontas": "agulha", "curva": 0.9})],
		"coluna": [8.0, func(): Vm.coluna(palco, o, 1.3, 8.0, pal)],
		"poeira": [7.0, func(): Vm.poeira(palco, o, 4.0, pal)],
		"estilhacos": [6.0, func(): Vm.estilhacos(palco, o, 2.5, pal)],
		"faiscas": [6.0, func(): Vm.faiscas(palco, o, 3.5, pal)],
		"clarao": [7.0, func(): Vm.clarao(palco, o, 4.0, pal)],
		"impacto": [8.0, func(): Vm.impacto(palco, o, 4.0, pal)],
		"impacto_flor": [8.0, func(): Vm.impacto(palco, o, 4.0, pal, {"flor": true, "coluna": true, "peso": 1.4})],
		"impacto_jogador": [3.6, func(): Vm.impacto(palco, o, 1.5, pal)],
		"projetil": [10.0, func(): Vm.projetil(palco, o + Vector3(-8, 6, -3), o, 0.6, pal, {"tam": 2.2}); Vm.impacto(palco, o, 2.8, pal, {"atraso": 0.6})],
	}


func _rodar(pedidos: Array) -> void:
	seed(7)
	_mostrar(filme)
	var corpo: Node3D = load("res://assets/modelos/tripo/jog_base_masculino.glb").instantiate()
	palco.add_child(corpo)
	for i in 3:
		await get_tree().process_frame
	for pedido in pedidos:
		var nome := String(pedido).get_slice(":", 0)
		var kind := String(pedido).get_slice(":", 1) if ":" in pedido else "eco"
		var pal: Dictionary = VfxC.paleta(kind)
		if String(pedido).count(":") > 1:
			pal["materia"] = String(pedido).get_slice(":", 2)
		var p: Array = _pecas(pal)[nome]
		var d := float(p[0]) * perto
		corpo.position = Vector3(-d * 0.62, 0, d * 0.35)
		cam.global_position = Vector3(0, d * 1.25, d * 1.35)
		cam.look_at(Vector3(0, d * 0.12, 0))
		p[1].call()
		var agora := 0.0
		for s in depois:
			await _passar(float(s) - agora)
			agora = float(s)
			await _foto("%s-%s_%s_d%04d" % [nome, kind, pal.get("materia", "pedra"), int(float(s) * 1000)])
		for n in palco.get_children():
			if n != corpo and n is Node3D and n.name != "Impactos" and not (n is StaticBody3D) and n.get_script() == null:
				n.queue_free()
		await _passar(0.1)
		print("PALCO %s" % pedido)
	print("PALCO FIM")
	get_tree().quit()
