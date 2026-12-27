## Ícones dos dois cajados do Mago, na mesma moldura do cetro (tools/gerar_cetro.gd), com o orbe do jogo no vão da ponta.
## xvfb-run -a godot --path . --rendering-driver opengl3 --script res://tools/icones_cajados.gd -- <pasta> [gravar]
## Sem "gravar" só deixa os dois em <pasta>, para conferir; com ele, troca assets/interface/icones/arma_cajado_*.png e os
## grandes de arte-interface/icones-armas.
extends "res://tools/gerar_cetro.gd"

const MODELO := "res://assets/modelos/tripo/arm_%s.glb"
const ICONES := "res://assets/interface/icones/arma_%s.png"
const GRANDES := "/mnt/project-files/arte-interface/icones-armas/grande_arma_%s.png"
## Onde fica o orbe no modelo (x para o lado do gancho, y a partir do pé; a maior medida do modelo é 1), raio e cor.
const QUAIS := {
	"cajado_aprendiz": [Vector3(0.092, 0.893, 0.0), 0.058, Color("ff7a2a")],
	"cajado_triade": [Vector3(0.0, 0.905, 0.0), 0.066, Color("9fd8ff")],
}
## Do tamanho do cetro, para o gancho da ponta não sair do quadro da câmera.
const MENOR := 0.92


func _rodar() -> void:
	var args := OS.get_cmdline_user_args()
	DirAccess.make_dir_recursive_absolute(args[0])
	for id in QUAIS:
		var no: Node = load(MODELO % id).instantiate()
		var mi: MeshInstance3D = no.find_children("*", "MeshInstance3D", true, false)[0]
		var s := SurfaceTool.new()
		s.append_from(mi.mesh, 0, Transform3D(Basis.from_scale(Vector3.ONE * COMP * MENOR), Vector3(0, COMP * (1.0 - MENOR) * 0.5, 0)))
		var mesh := s.commit()
		var mat := (mi.get_active_material(0) as StandardMaterial3D).duplicate() as StandardMaterial3D
		mat.roughness = 0.9
		mesh.surface_set_material(0, mat)
		no.free()
		var tam := 512
		var arma := await _render(tam, mesh, false, true)
		# o cajado é mais comprido e mais largo na ponta que o cetro: encolhe para a coroa caber na moldura
		const CABE := 0.9
		arma.resize(int(tam * CABE), int(tam * CABE), Image.INTERPOLATE_LANCZOS)
		var folga := Image.create(tam, tam, false, Image.FORMAT_RGBA8)
		var canto := Vector2(0.3, 0.7) * tam * (1.0 - CABE)
		folga.blit_rect(arma, Rect2i(Vector2i.ZERO, arma.get_size()), Vector2i(canto))
		var final := _compor(await _render(tam, mesh, true, false), folga)
		_orbe(final, id, canto, CABE)
		final.save_png(String(args[0]).path_join(id + ".png"))
		if args.has("gravar"):
			final.save_png(GRANDES % id)
			final.resize(64, 64, Image.INTERPOLATE_LANCZOS)
			final.save_png(ProjectSettings.globalize_path(ICONES % id))
	quit()


## Bola de luz no vão da ponta: o ponto do modelo passa pela mesma conta de _render.
func _orbe(img: Image, id: String, canto: Vector2, cabe: float) -> void:
	var tam := img.get_width()
	var h := Basis.from_euler(Vector3(0.25, 0.0, -PI / 4.0)).scaled(Vector3.ONE * 1.6 / COMP * 1.42)
	var q: Vector3 = ((QUAIS[id][0] as Vector3) - Vector3(0, 0.5, 0)) * COMP * MENOR * Vector3(1.55, 1.0, 1.55)
	q = h * q + Vector3(-0.07, -0.07, 0)
	var c := canto + Vector2(q.x * 0.5 + 0.5, 0.5 - q.y * 0.5) * tam * cabe
	var r := float(QUAIS[id][1]) * tam
	var cor: Color = QUAIS[id][2]
	for y in range(maxi(0, int(c.y - r * 3.0)), mini(tam, int(c.y + r * 3.0))):
		for x in range(maxi(0, int(c.x - r * 3.0)), mini(tam, int(c.x + r * 3.0))):
			var d := Vector2(x, y).distance_to(c) / r
			var p := img.get_pixel(x, y)
			var halo := exp(-d * d * 0.55) * 0.75
			var n := Color(p.r + cor.r * halo, p.g + cor.g * halo, p.b + cor.b * halo, maxf(p.a, halo * 0.9))
			n = n.lerp(Color(cor, 1.0), 1.0 - smoothstep(0.85, 1.05, d))
			n = n.lerp(Color(cor.lightened(0.8), 1.0), 1.0 - smoothstep(0.1, 0.85, Vector2(x, y).distance_to(c + Vector2(-0.2, -0.2) * r) / r))
			img.set_pixel(x, y, n.clamp())
