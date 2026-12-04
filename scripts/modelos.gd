## Modelos 3D dos pacotes da Kenney (CC0) em assets/modelos/.
## Carrega cenas .glb, monta personagens com pele e animações.
extends RefCounted

const RAIZ := "res://assets/modelos/"
const ANIMACOES := ["idle", "walk", "run", "attack", "death", "punch"]
## Altura do personagem-padrão no arquivo (em pé, antes da escala).
const ALTURA_BASE := 3.76

static var _cenas := {}
static var _biblioteca: AnimationLibrary = null
static var _peles := {}


static func cena(caminho: String) -> PackedScene:
	if not _cenas.has(caminho):
		_cenas[caminho] = load(RAIZ + caminho + ".glb")
	return _cenas[caminho]


## Coloca um modelo dentro de `parent`. `caminho` é relativo a assets/modelos, sem ".glb".
static func add(parent: Node3D, caminho: String, escala: Variant = 1.0, pos: Vector3 = Vector3.ZERO, giro: float = 0.0) -> Node3D:
	var n: Node3D = cena(caminho).instantiate()
	n.position = pos
	n.rotation.y = giro
	if escala is Vector3:
		n.scale = escala
	else:
		n.scale = Vector3.ONE * float(escala)
	parent.add_child(n)
	return n


## Primeira malha dentro de um modelo (para piscar ao levar dano).
static func malha(n: Node) -> MeshInstance3D:
	if n is MeshInstance3D:
		return n
	for c in n.get_children():
		var m := malha(c)
		if m != null:
			return m
	return null


## Escurece/tinge todas as malhas de um modelo (ex.: torre apagada, colunas antigas).
static func tingir(n: Node, cor: Color) -> void:
	if n is MeshInstance3D:
		var mi := n as MeshInstance3D
		for s in mi.mesh.get_surface_count():
			var base := mi.mesh.surface_get_material(s) as StandardMaterial3D
			if base == null:
				continue
			var m := base.duplicate() as StandardMaterial3D
			m.albedo_color = base.albedo_color * cor
			mi.set_surface_override_material(s, m)
	for c in n.get_children():
		tingir(c, cor)


static func _animacoes() -> AnimationLibrary:
	if _biblioteca != null:
		return _biblioteca
	_biblioteca = AnimationLibrary.new()
	for nome in ANIMACOES:
		var tmp: Node = cena("personagens/animacoes/" + nome).instantiate()
		var ap: AnimationPlayer = tmp.get_node("AnimationPlayer")
		var chave := String(nome).capitalize()
		if ap.has_animation(chave):
			var a: Animation = ap.get_animation(chave).duplicate()
			if nome in ["idle", "walk", "run"]:
				a.loop_mode = Animation.LOOP_LINEAR
			_biblioteca.add_animation(nome, a)
		tmp.free()
	return _biblioteca


static func _pele(nome: String) -> Texture2D:
	if not _peles.has(nome):
		_peles[nome] = load(RAIZ + "personagens/peles/" + nome + ".png")
	return _peles[nome]


## Personagem animado. `corpo`: character-medium, -feminine, -large, -small.
## `pele`: adventurer, criminal-masculine, cyborg-feminine, skater-feminine, skater-masculine.
## O modelo olha para -Z, como o resto do jogo. Devolve o nó; a malha fica com material próprio.
static func personagem(parent: Node3D, corpo: String, pele: String, altura: float = 1.85, tinta: Color = Color.WHITE) -> Node3D:
	var n := add(parent, "personagens/" + corpo, altura / ALTURA_BASE, Vector3.ZERO, PI)
	var mi := malha(n)
	if mi != null:
		var m := StandardMaterial3D.new()
		m.albedo_texture = _pele(pele)
		m.albedo_color = tinta
		m.roughness = 0.9
		mi.material_override = m
	var ap := AnimationPlayer.new()
	ap.name = "Anim"
	n.add_child(ap)
	ap.add_animation_library("", _animacoes())
	ap.play("idle")
	return n


static func tocar(personagem_no: Node3D, anim: String, mistura: float = 0.15) -> void:
	if personagem_no == null:
		return
	var ap := personagem_no.get_node_or_null("Anim") as AnimationPlayer
	if ap == null or not ap.has_animation(anim):
		return
	if ap.current_animation == anim:
		if ap.get_animation(anim).loop_mode == Animation.LOOP_NONE:
			ap.seek(0.0, true)
		return
	ap.play(anim, mistura)
