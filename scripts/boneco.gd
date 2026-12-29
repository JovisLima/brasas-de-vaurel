## Personagem vestido fora do mapa: corpo, armadura, capa, arma e escudo, na pose parada do jogo. Serve à prévia 3D
## dos menus (previa_3d.gd) e aos personagens do lobby (boneco_lobby.gd). `v` é o Dictionary de main._visual_de:
## arma, armadura, conjunto (visuais.gd), pele, tinta (Color), pintura, capa, oficio e personagem (o código de visual_jogador.gd). Com
## "escudo": false, sai sem a peça da classe (o escudo do Baluarte, a harpa do Bardo); com "nas_costas": true, arma e
## escudo vão nas costas e as mãos ficam livres.
extends RefCounted

const Modelos = preload("res://scripts/modelos.gd")
const Equipamento = preload("res://scripts/equipamento.gd")
const Util = preload("res://scripts/util.gd")
const Tripo = preload("res://scripts/tripo.gd")
const CorpoScript = preload("res://scripts/corpo.gd")
const VisualJogador = preload("res://scripts/visual_jogador.gd")
const Escudo = preload("res://scripts/escudo.gd")
const Harpa = preload("res://scripts/camada_harpa.gd")
const Visuais = preload("res://scripts/visuais.gd")

const ALTURA := 1.85


## Monta em `pivo`. Devolve {"corpo": o modelo, "pose": o Corpo que o anima (null no boneco da Kenney), "tripo"}.
## Com "tripo", o modelo olha para -Z: quem quer ver o rosto vira o pivô.
static func montar(pivo: Node3D, v: Dictionary) -> Dictionary:
	# o mesmo modelo do jogo: o personagem criado (corpo, pele e cabelo) ou, sem ele, o do Tripo do ofício
	# (ofc_<ofício>); sem o arquivo, o boneco da Kenney com a pele escolhida
	var oficio := String(v.get("oficio", ""))
	var arq := "ofc_" + (String(Game.OFICIOS[oficio].get("modelo", oficio)) if Game.OFICIOS.has(oficio) else oficio)
	var tem_ofc := oficio != "" and ResourceLoader.exists(Tripo.RAIZ + "tripo/" + arq + ".glb")
	var corpo: Node3D
	var criado: Dictionary = VisualJogador.de_codigo(String(v.get("personagem", ""))) if String(v.get("personagem", "")) != "" else {}
	if VisualJogador.disponivel(criado):
		# sem lenço, como no jogo
		corpo = VisualJogador.montar(pivo, criado, ALTURA)
	elif tem_ofc:
		corpo = Tripo.personagem(pivo, arq, ALTURA)
		var mt := Modelos.malha(corpo)
		if mt != null and mt.material_override is StandardMaterial3D:
			var tinta: Color = v.get("tinta", Color.WHITE)
			(mt.material_override as StandardMaterial3D).albedo_color = Color.WHITE.lerp(tinta, 0.35) if tinta != Color.WHITE else Color.WHITE
		# lenço no pescoço com a cor do ofício, como no jogo
		if Game.OFICIOS.has(oficio) and String(v.get("armadura", "nenhuma")) in ["nenhuma", "couraca_pedra"]:
			Util.mesh(Equipamento.anexo(corpo, "UpperChest"), Util.cyl(0.2, 0.25, 0.09, 10), Game.OFICIOS[oficio]["cor"], Vector3(0, 0.15, 0.02))
	else:
		corpo = Modelos.personagem(pivo, "character-medium", "adventurer", ALTURA, v.get("tinta", Color.WHITE))
		var mi := Modelos.malha(corpo)
		if mi != null and mi.material_override is StandardMaterial3D:
			(mi.material_override as StandardMaterial3D).albedo_texture = Modelos._pele(String(v.get("pele", "adventurer")))
	var de_gente: bool = VisualJogador.disponivel(criado) or tem_ofc
	var arma_id := String(v.get("arma", ""))
	var pintura := String(v.get("pintura", ""))
	var guardada: bool = de_gente and v.get("nas_costas", false)
	var na_mao := "maos" if guardada else arma_id
	_arma(corpo, na_mao, pintura)
	var armadura := Visuais.veste(String(v.get("conjunto", "")), String(v.get("armadura", "nenhuma")))
	if Game.ARMORS.has(armadura) or Visuais.CONJUNTOS.has(armadura):
		Equipamento.armadura(corpo, armadura)
	Equipamento.capa(corpo, String(v.get("capa", "")))
	if not de_gente:
		return {"corpo": corpo, "pose": null, "tripo": false}
	var pose = _de_pe(pivo, corpo, na_mao)
	if guardada and pose != null:
		Equipamento.nas_costas(pose, arma_id, pintura, false, true)
	if v.get("escudo", true):
		Escudo.vestir(corpo, pose, oficio, arma_id, pintura, String(v.get("cinto", "")), guardada)
		if oficio == "bardo" and pose != null:
			Harpa.nas_costas(pose, null, pintura)
	if pose != null:
		pose.guarda = "vitrine"
	return {"corpo": corpo, "pose": pose, "tripo": true}


static func _arma(corpo: Node3D, id: String, pintura: String) -> void:
	if not Game.WEAPONS.has(id):
		return
	var mao := Equipamento.punho(corpo)
	Equipamento.arma(mao, id)
	Equipamento.pintar(mao, pintura)


## A pose parada do jogo (corpo.gd): de pé, ereto e olhando para a frente. Só com o clipe "idle" da Kenney
## ele ficava de joelhos dobrados e cabeça baixa.
static func _de_pe(pivo: Node3D, corpo: Node3D, arma_id: String):
	var antes: bool = CorpoScript.golpes_novos
	CorpoScript.golpes_novos = false  # sem a camada de golpes nem o pé no chão, que precisam do mapa
	var c = CorpoScript.montar(corpo, pivo, Equipamento.punho(corpo))
	CorpoScript.golpes_novos = antes
	if c != null and Game.WEAPONS.has(arma_id):
		c.set_arma(arma_id)
	return c
