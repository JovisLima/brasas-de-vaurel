## Teste do relatório de erros e da qualidade gráfica (sem tela).
## Uso: godot --headless --path . res://tests/diagnostico_teste.tscn
extends Node

const Qualidade = preload("res://scripts/qualidade.gd")
var falhas := 0


func ok(c: bool, o_que: String) -> void:
	print(("  ok   " if c else "  FALHOU ") + o_que)
	if not c:
		falhas += 1


func _ready() -> void:
	var dg: Node = Game.diagnostico
	ok(dg != null, "Game.diagnostico existe")
	var antes: int = dg.erros_na_sessao()
	for i in 2:
		push_error("erro de teste do relatório")
	push_warning("aviso de teste")
	await get_tree().create_timer(1.5).timeout
	ok(dg.erros_na_sessao() == antes + 1, "erro repetido conta uma vez (%d)" % dg.erros_na_sessao())
	var achou := ""
	for n in dg.arquivos():
		if n.begins_with("erros_"):
			achou = n
	ok(achou != "", "arquivo erros_*.txt criado (%s)" % achou)
	if achou != "":
		var txt := FileAccess.get_file_as_string("user://relatorios/" + achou)
		ok(txt.contains("erro de teste do relatório") and txt.contains("2x"), "erro e contagem no arquivo")
		ok(txt.contains("Placa de vídeo"), "dados da máquina no arquivo")
		print(txt.substr(0, 1200))
	var r: String = dg.salvar_agora()
	ok(FileAccess.file_exists(r), "relato manual salvo")
	# qualidade: luz pontual nova recebe o ajuste
	var raiz := Node3D.new()
	add_child(raiz)
	for nivel in ["baixa", "media", "alta"]:
		Game.settings["qualidade"] = nivel
		Qualidade.aplicar(raiz)
		var l := OmniLight3D.new()
		l.shadow_enabled = true
		raiz.add_child(l)
		var p := GPUParticles3D.new()
		raiz.add_child(p)
		await get_tree().process_frame
		await get_tree().process_frame
		var d: Dictionary = Qualidade.DADOS[nivel]
		ok(l.shadow_enabled == bool(d["luz_sombra"]), "%s: sombra da luz nova = %s" % [nivel, l.shadow_enabled])
		ok(is_equal_approx(p.amount_ratio, float(d["particulas"])), "%s: partículas = %.2f" % [nivel, p.amount_ratio])
		ok(l.distance_fade_enabled == (float(d["luz_longe"]) > 0.0), "%s: luz some de longe = %s" % [nivel, l.distance_fade_enabled])
	# placas Polaris (blocos pretos com MSAA + SSAO): só elas perdem o MSAA
	for placa in ["AMD Radeon RX 580 2048SP", "Radeon RX 580 Series", "Radeon (TM) RX 480 Graphics", "Radeon(TM) RX 460 Graphics", "AMD Radeon RX 590 GME", "Radeon RX 560X", "RX570", "AMD Radeon Pro WX 7100", "AMD Radeon RX 580 Series (RADV POLARIS10)"]:
		ok(Qualidade.eh_polaris(placa), "Polaris: " + placa)
	for placa in ["AMD Radeon RX 5700 XT", "AMD Radeon RX 5500 XT", "AMD Radeon RX 6600", "AMD Radeon RX 6400", "AMD Radeon RX 7800 XT", "Radeon RX Vega 56", "NVIDIA GeForce GTX 1060 6GB", "Intel(R) UHD Graphics 630", "llvmpipe"]:
		ok(not Qualidade.eh_polaris(placa), "não é Polaris: " + placa)
	ok(Qualidade.evitar_msaa() or raiz.get_viewport().msaa_3d == Qualidade.DADOS["alta"]["msaa"], "outras placas continuam com o MSAA da Alta")
	_niveis_por_placa()
	_fsr(raiz)
	_texturas_menores()
	_malha_unica()
	Game.settings["qualidade"] = ""
	print("sugerida para esta máquina: ", Qualidade.sugerida(), " (", RenderingServer.get_video_adapter_name(), ")")
	print("DIAGNOSTICO ", "OK" if falhas == 0 else "FALHOU (%d)" % falhas)
	get_tree().quit(0 if falhas == 0 else 1)


## O nível da primeira abertura, com os nomes que o driver do Windows dá.
func _niveis_por_placa() -> void:
	var quais := {
		"baixa": ["NVIDIA GeForce GTX 560", "NVIDIA GeForce GTX 560 Ti", "NVIDIA GeForce GTX 650 Ti", "NVIDIA GeForce GTX 750 Ti", "NVIDIA GeForce GT 1030", "NVIDIA GeForce 940MX",
			"NVIDIA GeForce MX150", "AMD Radeon HD 7700 Series", "AMD Radeon HD 7800 Series", "AMD Radeon R7 200 Series", "Radeon RX 560 Series", "AMD Radeon RX 550", "AMD Radeon(TM) Vega 8 Graphics",
			"AMD Radeon(TM) Graphics", "Intel(R) UHD Graphics 630", "Intel(R) HD Graphics 4000", "llvmpipe (LLVM 15.0.7, 256 bits)"],
		"media": ["NVIDIA GeForce GTX 760", "NVIDIA GeForce GTX 780", "NVIDIA GeForce GTX 960", "NVIDIA GeForce GTX 1050 Ti", "NVIDIA GeForce GTX 1060 3GB", "NVIDIA GeForce GTX 1650", "AMD Radeon HD 7900 Series",
			"AMD Radeon R9 200 Series", "AMD Radeon (TM) R9 380 Series", "Radeon RX 570 Series", "AMD Radeon RX 6400"],
		"alta": ["NVIDIA GeForce GTX 780 Ti", "NVIDIA GeForce GTX 970", "NVIDIA GeForce GTX 1060 6GB", "NVIDIA GeForce GTX 1070", "NVIDIA GeForce GTX 1660 SUPER", "NVIDIA GeForce RTX 3050", "NVIDIA GeForce RTX 4060",
			"AMD Radeon (TM) R9 390 Series", "Radeon (TM) RX 480 Graphics", "AMD Radeon RX 580 2048SP", "AMD Radeon RX 5500 XT", "AMD Radeon RX 5700 XT", "AMD Radeon RX 6600", "Radeon RX Vega 56", "Intel(R) Arc(TM) A750 Graphics"],
	}
	for nivel in quais:
		for placa in quais[nivel]:
			ok(Qualidade.nivel_da_placa(placa) == nivel, "%s começa na %s (deu %s)" % [placa, nivel, Qualidade.nivel_da_placa(placa)])


## O FSR segue o nível no automático, e a escolha do jogador vale em qualquer nível.
func _fsr(raiz: Node) -> void:
	var vp := raiz.get_viewport()
	for nivel in Qualidade.NIVEIS:
		Game.settings["qualidade"] = nivel
		for modo in Qualidade.FSR:
			Game.settings["fsr"] = modo
			Qualidade.aplicar(raiz)
			var quer: float = Qualidade.DADOS[nivel]["escala"] if modo == "auto" else Qualidade.FSR[modo]
			ok(is_equal_approx(vp.scaling_3d_scale, quer), "%s, FSR %s: resolução 3D em %d%%" % [nivel, modo, roundi(vp.scaling_3d_scale * 100.0)])
	Game.settings["fsr"] = "auto"


## Um .ctex como o do executável (DXT1 de 64x64, cada tamanho cheio do seu número): o carregador entrega só do limite para baixo.
func _texturas_menores() -> void:
	var f := FileAccess.open("user://teste.ctex", FileAccess.WRITE)
	f.store_buffer("GST2".to_ascii_buffer())
	for v in [1, 64, 64, 0, 0xFFFFFFFF, 0, 0, 0, 0]:
		f.store_32(v)
	f.store_16(64)
	f.store_16(64)
	f.store_32(6)
	f.store_32(Image.FORMAT_DXT1)
	for i in 7:
		var lado := maxi(64 >> i, 1)
		var b := PackedByteArray()
		b.resize(maxi((lado + 3) / 4, 1) ** 2 * 8)
		b.fill(i + 1)
		f.store_buffer(b)
	f.close()
	var cfg := ConfigFile.new()
	cfg.set_value("remap", "path.s3tc", "user://teste.ctex")
	cfg.save("user://teste.jpg.import")
	var img: Image = Qualidade.TexturasLeves.reduzida("user://teste.jpg", 16)
	ok(img != null and img.get_width() == 16 and img.get_height() == 16 and img.get_format() == Image.FORMAT_DXT1, "textura de 64 chega em 16, ainda comprimida")
	ok(img != null and img.has_mipmaps() and img.get_data()[0] == 3 and img.get_data()[-1] == 7, "com os tamanhos certos, do terceiro ao último")
	ok(Qualidade.TexturasLeves.reduzida("user://teste.jpg", 64) == null, "textura que já cabe segue pelo caminho normal")
	for a in ["teste.ctex", "teste.jpg.import"]:
		DirAccess.remove_absolute("user://" + a)
	ok(Qualidade.textura_de({"qualidade": "alta"}) == 0 and Qualidade.textura_de({"qualidade": "baixa"}) > 0, "só a Alta usa a textura cheia")


## A peça repetida é uma malha só: antes cada monstro, muro e grupo de árvores levava uma cópia para a placa de vídeo.
func _malha_unica() -> void:
	var Modelos: GDScript = load("res://scripts/modelos.gd")
	var vistas := []
	for i in 2:
		var n: Node3D = load("res://assets/modelos/tripo/ini_bruto.glb").instantiate()
		var m: Mesh = n.find_children("*", "MeshInstance3D", true, false)[0].mesh
		vistas.append(Modelos.leve(m, 1500))
		n.free()  # ninguém mais segura o arquivo: ele volta do disco com outro RID
	ok(vistas[0] == vistas[1], "a malha leve do mesmo arquivo é feita uma vez só")
	var a: Array = vistas[0].surface_get_arrays(0)
	var usados := {}
	for i in a[Mesh.ARRAY_INDEX]:
		usados[i] = true
	ok(usados.size() == a[Mesh.ARRAY_VERTEX].size(), "e sem vértice sobrando (%d)" % usados.size())
	var pai := Node3D.new()
	add_child(pai)
	for i in 2:
		Modelos.multi(pai, "tripo/nat_toco", [Transform3D(Basis(), Vector3(i * 400.0, 0, 0))], Color.WHITE, 400)
	var mms := pai.get_children().filter(func(x): return x is MultiMeshInstance3D)
	ok(mms.size() == 2 and mms[0].multimesh.mesh == mms[1].multimesh.mesh, "dois grupos da mesma peça usam a mesma malha")
	pai.queue_free()
