## Lanternas acesas de noite: os postes da beira das estradas, os cais e as barcas. Os modelos já têm a chama pintada, mas
## nenhum deles clareava nada: a noite ficava num tom só e o caminho sumia. Um punhado de luzes acompanha o jogador e vai para
## as lanternas mais perto dele; as de longe continuam só pintadas. Assim o mapa tem centenas de lanternas e a placa de vídeo
## calcula poucas. Só visual: cada jogador tem as suas, sem rede. De dia não sobra nada ligado.
##
## Lanterna nova: `Lanternas.marcar(pai, lugar)` em qualquer nó, parado ou andando (a barca).
extends Node3D

const Qualidade = preload("res://scripts/qualidade.gd")

const GRUPO := "lanternas"
## Quantas luzes ao mesmo tempo: "lanternas" em qualidade.gd. Todas sem sombra.
## Até onde (m) uma lanterna pode estar do jogador para acender: um pouco além do que a câmera mostra.
const ALCANCE := 30.0
const COR := Color(1.0, 0.64, 0.32)
const ENERGIA := 2.6
const RAIO := 9.0
## Onde fica a chama em cada peça de estrada.gd POSTES e CANTOS (no espaço do arquivo) e o tamanho (m) da chama que se põe
## nela: 0 = a peça já tem a chama pintada.
const PECAS := {
	"est_poste_lanterna": [Vector3(0.049, 0.215, 0.042), 0.0],
	"est_lanterna_pedra": [Vector3(0.0, 0.194, 0.0), 0.0],
	"est_lanterna_neve": [Vector3(-0.01, 0.6, 0.0), 0.3],
	"est_lanterna_musgo": [Vector3(0.0, 0.59, 0.0), 0.26],
	"est_braseiro": [Vector3(0.0, 0.265, 0.0), 0.75],
}
const CELULA := 32.0

var main
## {Vector2i: [[lugar, tamanho da chama, ao ar livre], ...]} das lanternas da estrada
var _paradas := {}
var _luzes: Array = []  # [{no, luz, halo, chama, alvo, forca, fase}]
var _conta := 0.0
var _t := 0.0


## Marca em `pai` uma lanterna que se acende de noite, com a chama em `lugar` (no espaço dele).
static func marcar(pai: Node3D, lugar: Vector3) -> Marker3D:
	var m := Marker3D.new()
	m.name = "Lanterna"
	m.position = lugar
	m.add_to_group(GRUPO)
	pai.add_child(m)
	return m


func montar() -> void:
	name = "Lanternas"
	if main.estradas != null:
		for chave in main.estradas.pecas:
			var item: Array = main.estradas.pecas[chave]
			if not PECAS.has(item[0]):
				continue
			var d: Array = PECAS[item[0]]
			for t in item[2]:
				var lugar: Vector3 = (t as Transform3D) * (d[0] as Vector3)
				var cel := Vector2i(floori(lugar.x / CELULA), floori(lugar.z / CELULA))
				if not _paradas.has(cel):
					_paradas[cel] = []
				_paradas[cel].append([lugar, d[1], item[0] == "est_braseiro"])
	for i in Qualidade.NIVEIS.map(func(n): return int(Qualidade.DADOS[n]["lanternas"])).max():
		_luzes.append(_nova(i))


func _nova(i: int) -> Dictionary:
	var no := Node3D.new()
	no.visible = false
	add_child(no)
	var luz := OmniLight3D.new()
	luz.light_color = COR
	luz.omni_range = RAIO
	luz.omni_attenuation = 1.1
	luz.light_specular = 0.6
	luz.shadow_enabled = false
	no.add_child(luz)
	var halo := MeshInstance3D.new()
	halo.mesh = _malha_halo()
	halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	no.add_child(halo)
	return {"no": no, "luz": luz, "halo": halo, "chama": null, "alvo": null, "forca": 0.0, "fase": i * 2.1}


static var _halo: QuadMesh


## O clarão em volta do vidro: um disco macio virado para a câmera.
static func _malha_halo() -> QuadMesh:
	if _halo != null:
		return _halo
	var g := Gradient.new()
	g.colors = PackedColorArray([Color(1, 0.86, 0.6, 0.55), Color(1, 0.6, 0.25, 0.16), Color(1, 0.45, 0.12, 0)])
	g.offsets = PackedFloat32Array([0.0, 0.35, 1.0])
	var tex := GradientTexture2D.new()
	tex.gradient = g
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(0.5, 0.0)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.billboard_keep_scale = true
	m.disable_fog = true
	m.albedo_texture = tex
	_halo = QuadMesh.new()
	_halo.size = Vector2(1.5, 1.5)
	_halo.material = m
	return _halo


func _process(delta: float) -> void:
	if main == null or main.player == null:
		return
	var noite: float = main._noite_luz if main.is_night else minf(main._noite_luz, 0.6)
	_t += delta
	_conta -= delta
	if _conta <= 0.0:
		_conta = 0.4
		if noite > 0.01:
			_espalhar()
	for l in _luzes:
		var alvo = l["alvo"]
		if alvo is Marker3D and (not is_instance_valid(alvo) or not (alvo as Marker3D).is_visible_in_tree()):
			alvo = null
			l["alvo"] = null
		l["forca"] = move_toward(float(l["forca"]), noite if alvo != null else 0.0, delta * 1.2)
		var f: float = l["forca"]
		l["no"].visible = f > 0.01
		if f <= 0.01:
			continue
		if alvo is Marker3D:
			l["no"].global_position = (alvo as Marker3D).global_position
		var treme := 0.93 + 0.05 * sin(_t * 6.1 + float(l["fase"])) + 0.03 * sin(_t * 11.7 + float(l["fase"]) * 1.7)
		l["luz"].light_energy = ENERGIA * f * treme
		l["halo"].scale = Vector3.ONE * maxf(f * treme, 0.01)


## Põe as luzes nas lanternas mais perto do jogador; a luz que já está numa delas fica onde está.
func _espalhar() -> void:
	var p: Vector3 = main.player.global_position
	var boas: Array = []  # [distância, alvo (Marker3D ou o lugar), lugar, chama]
	for m in get_tree().get_nodes_in_group(GRUPO):
		if m.is_visible_in_tree():
			var d := p.distance_to(m.global_position)
			if d < ALCANCE:
				boas.append([d, m, m.global_position, 0.0])
	var chove: bool = main.clima != null and main.clima.chuva > 0.3
	var c0 := Vector2i(floori(p.x / CELULA), floori(p.z / CELULA))
	for dx in [-1, 0, 1]:
		for dz in [-1, 0, 1]:
			for q in _paradas.get(c0 + Vector2i(dx, dz), []):
				var d := p.distance_to(q[0])
				if d < ALCANCE and not (chove and q[2]):
					boas.append([d, q[0], q[0], q[1]])
	boas.sort_custom(func(a, b): return a[0] < b[0])
	boas = boas.slice(0, int(Qualidade.dados()["lanternas"]))
	var livres: Array = []
	for l in _luzes:
		var ja := -1
		for i in boas.size():
			if l["alvo"] != null and is_same(typeof(l["alvo"]), typeof(boas[i][1])) and l["alvo"] == boas[i][1]:
				ja = i
				break
		if ja >= 0:
			boas.remove_at(ja)
		else:
			livres.append(l)
	for l in livres:
		if l["alvo"] != null:
			l["alvo"] = null  # apaga aos poucos onde está; só depois vai para outra
		if float(l["forca"]) > 0.01 or boas.is_empty():
			continue
		var b: Array = boas.pop_front()
		l["alvo"] = b[1]
		l["no"].global_position = b[2]
		if l["chama"] != null:
			l["chama"].queue_free()
			l["chama"] = null
		if float(b[3]) > 0.0:
			l["chama"] = Fx.fogo(l["no"], Vector3.ZERO, float(b[3]))
			if l["chama"] != null:
				l["chama"].remove_from_group("chamas")  # quem a apaga na chuva é `_espalhar`
