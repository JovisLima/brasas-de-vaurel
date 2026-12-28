## Teste das luzes que se vestem num corpo ou numa arma (vfx_cortes.gd, classe Luz): três ao mesmo tempo, no corpo inteiro e na
## mão, com a silhueta de quem fica atrás das coisas por baixo. Cada malha ganha um passe por luz que lhe cabe, e, na ordem em que
## elas se apagarem, volta exatamente aos materiais que tinha: passe esquecido é desenhado até o fim da partida.
## godot --headless --path . res://tests/luzes_teste.tscn
extends Node

const K = preload("res://scripts/vfx_cortes.gd")
const C = preload("res://scripts/vfx_camadas.gd")
const Util = preload("res://scripts/util.gd")

## Quais das três luzes acendem o corpo inteiro (as outras, só a mão) e em que ordem se apagam.
const LUGARES := [[true, true, true], [false, false, false], [true, false, true], [false, true, false], [true, false, false], [false, true, true]]
const ORDENS := [[0, 1, 2], [0, 2, 1], [1, 0, 2], [1, 2, 0], [2, 0, 1], [2, 1, 0]]


func _ready() -> void:
	var pal := C.paleta(Color.ORANGE)
	var falhas := 0
	for lugar in LUGARES:
		for ordem in ORDENS:
			var corpo := Node3D.new()
			add_child(corpo)
			var punho := Node3D.new()
			corpo.add_child(punho)
			var malhas := _caixas(corpo, 3) + _caixas(punho, 2)
			Util.silhueta(corpo, Color.RED, [punho])
			malhas += _caixas(corpo, 1)  # e uma peça sem silhueta
			var antes := malhas.map(_fila)
			var luzes := []
			for i in 3:
				luzes.append(K.acesa(corpo if lugar[i] else punho, pal, {"junto": lugar[i]}))
				luzes[i].forca(0.5)
			for mi in malhas:
				var tem := _fila(mi).filter(func(x) -> bool: return x is ShaderMaterial and x.shader == K.ACESA).size()
				var quer: int = lugar.count(true) + (lugar.count(false) if punho.is_ancestor_of(mi) else 0)
				if tem != quer:
					falhas += 1
					print("FALHA: %d passes acesos em vez de %d (lugares %s)" % [tem, quer, lugar])
			for i in ordem:
				luzes[i].apagar()
				await get_tree().process_frame
			if malhas.map(_fila) != antes:
				falhas += 1
				print("FALHA: sobrou passe depois de apagar na ordem %s (lugares %s)" % [ordem, lugar])
			corpo.queue_free()
			await get_tree().process_frame
	print("LUZES: %d falhas em %d combinações" % [falhas, LUGARES.size() * ORDENS.size()])
	get_tree().quit(1 if falhas > 0 else 0)


func _caixas(pai: Node3D, qtd: int) -> Array:
	var l := []
	for i in qtd:
		var mi := MeshInstance3D.new()
		mi.mesh = BoxMesh.new()
		pai.add_child(mi)
		l.append(mi)
	return l


## Os materiais desenhados por cima da malha, na ordem (até 20: uma fila em laço não prende o teste).
func _fila(mi: MeshInstance3D) -> Array:
	var r := []
	var f := mi.material_overlay
	while f != null and r.size() < 20:
		r.append(f)
		f = f.next_pass
	return r
