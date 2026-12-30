## Fotografa o que se vende e o que se melhora para os quadros da vitrine dos NPCs (scripts/conversa.gd): cada arma, cada
## peitoral e cada nível dos vigias, do Sino, da muralha e da torre, sozinhos, sem aro e com fundo transparente, do próprio modelo do
## jogo. Grava assets/interface/vitrine/arma_<id>.png, armadura_<id>.png, vigia_<n>.png, sino_<n>.png, muro_<n>.png, torre_<n>.png e montaria_<espécie>.png.
## Precisa de tela:
## xvfb-run -a godot --path . --rendering-driver opengl3 res://tests/assar_vitrine.tscn -- <pasta> [gravar] [id...]
## Sem "gravar" só deixa as fotos em <pasta>, para conferir. Sem ids, faz todas (as obras: vigia_1, sino_2, muro_3...; as montarias: montaria_corcel...).
## Arma ou armadura nova: rodar com o id dela (enquanto não tiver foto, a vitrine usa o ícone).
extends Node

const Equipamento = preload("res://scripts/equipamento.gd")
const Elementos = preload("res://scripts/elementos.gd")
const BichoScript = preload("res://scripts/bicho.gd")
const InimigoTripo = preload("res://scripts/inimigo_tripo.gd")
const Previa3D = preload("res://scripts/previa_3d.gd")
const DESTINO := "res://assets/interface/vitrine/%s.png"
const LADO := 224
## Para onde fica virado cada um (graus): o vigia, de modo que a lança não passe na frente do rosto.
const GIRO_VIGIA := 155.0
const GIRO_OBRA := {"sino": -20.0, "muro": 150.0, "torre": 150.0}
const GIRO_MONTARIA := 145.0
const FOTO := 640
## Por arma, só o que foge do padrão: [giro na folha, giro em volta dela mesma, inclinação para a câmera, quanto engrossa].
const PADRAO := [-45.0, 0.0, 12.0, 1.0]
const POSES := {
	"lanca_sal": [-45.0, 0.0, 8.0, 1.6],
	"lanca_mare": [-45.0, 0.0, 8.0, 1.5],
	"fuso_cinza": [-45.0, 0.0, 8.0, 1.45],
	"cajado_aprendiz": [-45.0, 0.0, 8.0, 1.5],
	"cajado_triade": [-45.0, 0.0, 8.0, 1.5],
	"cetro_brasa_negra": [-45.0, 0.0, 10.0, 1.3],
	"foice_nevoa": [-40.0, 0.0, 8.0, 1.3],
	"montante_caldeira": [-45.0, 0.0, 12.0, 1.2],
	"punhos_rocha": [-12.0, 0.0, 20.0, 1.0],
	"presas_eco": [0.0, 0.0, 8.0, 1.25],
	"cetro_sal": [-45.0, 0.0, 10.0, 1.35],
	"bastao_andarilho": [-45.0, 0.0, 8.0, 1.5],
	"maca_sino": [-45.0, 0.0, 12.0, 1.2],
	"funda_batedor": [-24.0, 24.0, 10.0, 1.0],
	"harpa_bardo": [-14.0, 0.0, 8.0, 1.0],
}


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	var pasta: String = args[0]
	DirAccess.make_dir_recursive_absolute(pasta)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DESTINO.get_base_dir()))
	var so := args.slice(1)
	var gravar := "gravar" in so
	so.erase("gravar")
	for id in Game.WEAPONS:
		if not Game.WEAPONS[id].get("oculta", false) and (so.is_empty() or id in so):
			await _foto("arma_" + id, id, "arma", pasta, gravar)
	for id in Game.ARMORS:
		if id != "nenhuma" and (so.is_empty() or id in so):
			await _foto("armadura_" + id, id, "armadura", pasta, gravar)
	for obra in ["vigia", "sino", "muro", "torre"]:
		for n in [1, 2, 3]:
			if so.is_empty() or "%s_%d" % [obra, n] in so:
				await _foto("%s_%d" % [obra, n], str(n), obra, pasta, gravar)
	for esp in BichoScript.ESPECIES:
		if BichoScript.ESPECIES[esp]["montaria"] and (so.is_empty() or "montaria_" + esp in so):
			await _foto("montaria_" + esp, esp, "montaria", pasta, gravar)
	get_tree().quit()


func _foto(nome: String, id: String, o_que: String, pasta: String, gravar: bool) -> void:
	var vp := SubViewport.new()
	vp.size = Vector2i(FOTO, FOTO)
	vp.transparent_bg = true
	vp.msaa_3d = Viewport.MSAA_8X
	vp.own_world_3d = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(vp)
	var env := Environment.new()
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.66, 0.6, 0.6)
	env.ambient_light_energy = 0.8
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	var we := WorldEnvironment.new()
	we.environment = env
	vp.add_child(we)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 2.6
	cam.position = Vector3(0, 0, 6)
	vp.add_child(cam)
	# luz quente de frente e o contorno por trás: na arma, da cor do elemento dela
	var el := Elementos.da_arma(id) if o_que == "arma" else ""
	var frente := Color(1.0, 0.9, 0.78) if o_que in ["arma", "armadura"] else Color(1.0, 0.96, 0.9)
	for l in [[frente, 1.9, Vector3(-35, -40, 0)], [Elementos.cor(el) if el != "" else Color(0.7, 0.8, 1.0), 1.2, Vector3(15, 145, 0)]]:
		var sol := DirectionalLight3D.new()
		sol.light_color = l[0]
		sol.light_energy = l[1]
		sol.rotation_degrees = l[2]
		vp.add_child(sol)
	var folha := Node3D.new()
	vp.add_child(folha)
	var peca := Node3D.new()
	folha.add_child(peca)
	if o_que == "arma":
		var p: Array = POSES.get(id, PADRAO)
		Equipamento.arma(peca, id)
		folha.basis = Basis(Vector3.BACK, deg_to_rad(p[0])) * Basis(Vector3.RIGHT, deg_to_rad(p[2])) * Basis(Vector3.UP, deg_to_rad(p[1]))
		peca.scale = Vector3(p[3], 1.0, p[3])
	elif o_que == "armadura":
		Equipamento.peca_do_kit(peca, id, "peitoral", 2.0, Vector3.ZERO)
		folha.basis = Basis(Vector3.RIGHT, deg_to_rad(8.0)) * Basis(Vector3.UP, deg_to_rad(-20.0))
	elif o_que == "vigia":
		Previa3D.vigia(peca, int(id))
		folha.basis = Basis(Vector3.RIGHT, deg_to_rad(6.0)) * Basis(Vector3.UP, deg_to_rad(GIRO_VIGIA))
	elif o_que == "montaria":
		InimigoTripo.criar(peca, id, 1.0, 0.3)
		folha.basis = Basis(Vector3.RIGHT, deg_to_rad(8.0)) * Basis(Vector3.UP, deg_to_rad(GIRO_MONTARIA))
	else:
		Previa3D.obra(peca, "vil_%s_n%s" % [o_que, id])
		folha.basis = Basis(Vector3.RIGHT, deg_to_rad(10.0)) * Basis(Vector3.UP, deg_to_rad(GIRO_OBRA[o_que]))
	for solto in peca.find_children("*", "CPUParticles3D", true, false) + peca.find_children("*", "OmniLight3D", true, false):
		solto.free()  # fagulhas soltas estragam o corte rente
	var cx := _caixa(peca, Transform3D.IDENTITY)
	if o_que in ["vigia", "montaria"]:  # a caixa da malha com esqueleto não vale: um cubo folgado, que o corte rente acerta
		var alto := 2.4 if o_que == "vigia" else 1.5 * float(peca.get_child(0).altura)
		cx = AABB(Vector3(-alto / 2.0, 0.0, -alto / 2.0), Vector3.ONE * alto)
	var s := 2.0 / maxf(cx.size.x, maxf(cx.size.y, cx.size.z))
	folha.scale = Vector3.ONE * s
	folha.position = -(folha.basis * cx.get_center())
	for i in 8:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var img := vp.get_texture().get_image()
	img.convert(Image.FORMAT_RGBA8)
	vp.queue_free()
	# corta rente e centra num quadrado, com uma folga igual para todas
	var usado := img.get_used_rect()
	var lado := int(maxi(usado.size.x, usado.size.y) * 1.06)
	var quadro := Image.create_empty(lado, lado, false, Image.FORMAT_RGBA8)
	quadro.blit_rect(img, usado, (Vector2i(lado, lado) - usado.size) / 2)
	quadro.resize(LADO, LADO, Image.INTERPOLATE_LANCZOS)
	quadro.fix_alpha_edges()
	quadro.save_png(pasta.path_join(nome + ".png"))
	if gravar:
		quadro.save_png(ProjectSettings.globalize_path(DESTINO % nome))
	print("vitrine: ", nome, " ", usado.size)


func _caixa(n: Node, t: Transform3D) -> AABB:
	var tn := t * (n as Node3D).transform if n is Node3D else t
	var total := AABB()
	if n is MeshInstance3D and (n as MeshInstance3D).mesh != null:
		total = tn * (n as MeshInstance3D).get_aabb()
	for c in n.get_children():
		var b := _caixa(c, tn)
		if b.size != Vector3.ZERO:
			total = b if total.size == Vector3.ZERO else total.merge(b)
	return total
