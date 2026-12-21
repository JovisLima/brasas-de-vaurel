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
	Game.settings["qualidade"] = ""
	print("sugerida para esta máquina: ", Qualidade.sugerida(), " (", RenderingServer.get_video_adapter_name(), ")")
	print("DIAGNOSTICO ", "OK" if falhas == 0 else "FALHOU (%d)" % falhas)
	get_tree().quit(0 if falhas == 0 else 1)
