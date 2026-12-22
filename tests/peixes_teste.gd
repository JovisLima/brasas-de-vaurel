## Peixes (peixes.gd): nadam de cabeça para a frente e param quando a água congela, no lago e no mar.
## Não monta o mapa. Precisa de tela ou xvfb (sem tela os peixes não existem):
## godot --path . --resolution 960x540 res://tests/peixes_teste.tscn -- [pasta das fotos]
extends Node3D

class Clima:
	var gelo := 0.0
	var seca := 0.0
	var fervura := 0.0

class Relevo:
	var ilhas := [1]
	func nivel_lago(_i: int) -> float:
		return RelevoScript.MAR_NIVEL
	func no_mar(q: Vector3, _folga: float) -> bool:
		return q.x > 14.0 and absf(q.z) < 9.0

class Mundo:
	const MAPA_RAIO := 400.0
	var semente := 7
	var lagos := [[Vector3(-12, 0, 0), 7.0]]
	var relevo := Relevo.new()
	var clima := Clima.new()
	var player: Node3D
	func altura(_p: Vector3) -> float:
		return RelevoScript.MAR_NIVEL - 2.0

const RelevoScript = preload("res://scripts/relevo.gd")
const ChaoScript = preload("res://scripts/chao.gd")
const PeixesScript = preload("res://scripts/peixes.gd")

var mundo := Mundo.new()
var peixes
var falhas := 0


func _ready() -> void:
	mundo.player = Node3D.new()
	add_child(mundo.player)
	peixes = PeixesScript.new()
	peixes.main = mundo
	add_child(peixes)
	peixes.montar()
	_cena()
	await _quadros(90)
	_conferir_rumo("água solta")
	await _foto("solta")
	_gelo(1.0)
	await _segundos(PeixesScript.GELO_MAR + 1.0)
	var antes := _posicoes()
	await _segundos(1.0)
	var depois := _posicoes()
	for mar in [false, true]:
		var maior := 0.0
		for i in antes[mar].size():
			maior = maxf(maior, antes[mar][i].distance_to(depois[mar][i]))
		# no mar sobra só o balanço das placas
		_ver(antes[mar].size() > 0 and maior < (0.08 if mar else 0.001), "%s congelado: peixes presos (andaram %.3f m em 1 s)" % ["mar" if mar else "lago", maior])
	_conferir_rumo("gelo")
	await _foto("gelo")
	_gelo(0.0)
	await _segundos(1.0)
	var solto := _posicoes()
	await _segundos(1.0)
	var nadou := _posicoes()
	for mar in [false, true]:
		# a média: um peixe dando a volta quase para por um instante
		var soma := 0.0
		for i in solto[mar].size():
			soma += solto[mar][i].distance_to(nadou[mar][i])
		var media := soma / maxf(solto[mar].size(), 1.0)
		_ver(media > 0.2, "%s degelou: voltam a nadar (média de %.2f m em 1 s)" % ["mar" if mar else "lago", media])
	print("PEIXES OK" if falhas == 0 else "PEIXES FALHOU: %d" % falhas)
	get_tree().quit(1 if falhas > 0 else 0)


func _ver(ok: bool, texto: String) -> void:
	print(("ok: " if ok else "FALHA: ") + texto)
	if not ok:
		falhas += 1


func _gelo(v: float) -> void:
	mundo.clima.gelo = v
	RenderingServer.global_shader_parameter_set("clima_agua", Vector4(v, 0, 0, 0))


func _quadros(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _segundos(s: float) -> void:
	await get_tree().create_timer(s).timeout


func _posicoes() -> Dictionary:
	var r := {false: [], true: []}
	for c in peixes.cardumes:
		for i in c["peixes"].size():
			r[c["mar"]].append(c["mmi"].global_transform * c["mmi"].multimesh.get_instance_transform(i).origin)
	return r


## A cabeça do modelo (-X) tem de apontar para onde o peixe vai.
func _conferir_rumo(quando: String) -> void:
	var pior := 1.0
	for c in peixes.cardumes:
		for i in c["peixes"].size():
			var p: Dictionary = c["peixes"][i]
			var t := float(c["t"])
			var vai: Vector3 = peixes._nado(p, t + 0.05, c["raio"], 0.0) - peixes._nado(p, t, c["raio"], 0.0)
			var cabeca: Vector3 = -c["mmi"].multimesh.get_instance_transform(i).basis.x
			cabeca.y = 0.0
			pior = minf(pior, cabeca.normalized().dot(vai.normalized()))
	_ver(pior > 0.9, "%s: nadam de cabeça para a frente (pior alinhamento %.2f)" % [quando, pior])


func _cena() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for v in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		st.set_color(Color(0.8, 0.9, 0))
		st.set_normal(Vector3.UP)
		st.add_vertex(Vector3(v.x * 80.0, RelevoScript.MAR_NIVEL, v.y * 80.0))
	var agua := MeshInstance3D.new()
	agua.mesh = st.commit()
	agua.material_override = ChaoScript.material_mar()
	add_child(agua)
	var sol := DirectionalLight3D.new()
	sol.rotation_degrees = Vector3(-60, 30, 0)
	add_child(sol)
	var cam := Camera3D.new()
	cam.fov = 50.0
	add_child(cam)
	cam.current = true


func _foto(nome: String) -> void:
	var args := OS.get_cmdline_user_args()
	if args.is_empty():
		return
	var alvo: Vector3 = peixes.cardumes[-1]["centro"]
	alvo.y = RelevoScript.MAR_NIVEL
	get_viewport().get_camera_3d().look_at_from_position(alvo + Vector3(0, 11, 8), alvo)
	await _quadros(3)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(args[0].path_join("peixes_%s.png" % nome))
