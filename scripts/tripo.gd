## Personagens gerados no Tripo (assets/modelos/tripo/), com esqueleto no padrão "mixamorig:".
## O Tripo entrega o rig sem animações, então este arquivo reaproveita as animações que o jogo já tem
## (personagens/animacoes, esqueleto da Kenney): copia a rotação de cada osso no espaço do mundo e
## corrige a diferença de pose de descanso (o Tripo vem em A-pose, a Kenney em T-pose) alinhando
## a direção dos ossos de braços e pernas. O resultado fica guardado por modelo.
extends RefCounted

const RAIZ := "res://assets/modelos/"
const Modelos = preload("res://scripts/modelos.gd")
const Iluminacao = preload("res://scripts/iluminacao.gd")
const ArteFosca = preload("res://scripts/arte_fosca.gd")
const VidaNpc = preload("res://scripts/vida_npc.gd")
const Vista = preload("res://scripts/vista.gd")
const ANIMACOES := ["idle", "walk", "run", "attack", "death", "punch"]
const QUADROS_POR_S := 30.0
## O Tripo usa "mixamorig:Hips"; a Godot troca o ":" por "_" ao importar. O prefixo é achado pelo osso do quadril.

## Osso da Kenney -> osso do Tripo (sem o prefixo). O resto tem o mesmo nome.
const NOMES := {"Chest": "Spine1", "UpperChest": "Spine2", "LeftToes": "LeftToeBase", "RightToes": "RightToeBase"}
const OSSOS := ["Hips", "Spine", "Chest", "UpperChest", "Neck", "Head",
	"LeftShoulder", "LeftArm", "LeftForeArm", "LeftHand", "RightShoulder", "RightArm", "RightForeArm", "RightHand",
	"LeftUpLeg", "LeftLeg", "LeftFoot", "LeftToes", "RightUpLeg", "RightLeg", "RightFoot", "RightToes"]
## Ossos cuja direção é alinhada à da Kenney no descanso (osso -> filho que dá a direção).
const ALINHAR := {"LeftShoulder": "LeftArm", "LeftArm": "LeftForeArm", "LeftForeArm": "LeftHand", "LeftHand": "LeftHandIndex1",
	"RightShoulder": "RightArm", "RightArm": "RightForeArm", "RightForeArm": "RightHand", "RightHand": "RightHandIndex1",
	"LeftUpLeg": "LeftLeg", "LeftLeg": "LeftFoot", "LeftFoot": "LeftToes", "RightUpLeg": "RightLeg", "RightLeg": "RightFoot", "RightFoot": "RightToes"}

static var _bibliotecas := {}


## Coloca o personagem `arquivo` (sem ".glb") em `parent`, com `altura` em metros, olhando para -Z.
## Devolve o nó, com um AnimationPlayer "Anim" e as mesmas animações dos outros personagens
## (idle, walk, run, attack, death, punch), para funcionar com Modelos.tocar().
static func personagem(parent: Node3D, arquivo: String, altura: float) -> Node3D:
	var n: Node3D = load(RAIZ + "tripo/" + arquivo + ".glb").instantiate()
	parent.add_child(n)
	var mi := _malha(n)
	var alto := 1.0
	if mi != null:
		if arquivo.begins_with("npc_") and not Vista.em_previa(n):
			mi.mesh = Modelos.leve(mi.mesh, TRIS_GENTE)
		alto = maxf(mi.get_aabb().size.y, 0.01)
		# material próprio (para piscar e tingir) e fosco: a cor pintada do Tripo já traz luz e sombra
		var base := mi.get_active_material(0) as StandardMaterial3D
		if base != null:
			var m := base.duplicate() as StandardMaterial3D
			# textura sem as manchas do gerador, quando existe (tools/limpar_manchas_npc.py)
			var limpa := _textura_limpa(arquivo)
			if limpa != null:
				m.albedo_texture = limpa
			ArteFosca.foscar(m, true)
			# borda clara do lado da luz (sol, lua ou fogo): o personagem "pega" a luz da cena
			m.rim_enabled = true
			m.rim = 0.3
			m.rim_tint = 0.75
			mi.material_override = m
	# recebe o realce das luzes de fogo (Iluminacao.fogo)
	Iluminacao.marcar_personagem(n)
	var esc := altura / alto
	n.scale = Vector3.ONE * esc
	n.rotation.y = PI
	if mi != null:
		# centraliza no chão: o Tripo nem sempre põe a origem no meio da base (o poço, por exemplo)
		var caixa := mi.get_aabb()
		var meio := caixa.get_center()
		n.position = Vector3(meio.x * esc, -caixa.position.y * esc, meio.z * esc)
	var skel := _esqueleto(n)
	if skel != null:
		var ap := AnimationPlayer.new()
		ap.name = "Anim"
		n.add_child(ap)
		ap.add_animation_library("", _biblioteca(arquivo, n, skel))
		var proprio := n.get_node_or_null("AnimationPlayer")
		if proprio != null:
			n.remove_child(proprio)
			proprio.free()
		ap.play("idle")
		if arquivo.begins_with("npc_"):
			VidaNpc.prender(n, ap, skel, arquivo, altura)
			if ap.has_animation("falar"):
				n.set_meta("npc_clipes", true)
	return n


static var _limpas := {}

## Limite de triângulos de cada arquivo quando quem chama não escolhe um. As peças vêm com 19 a 24 mil, que na câmera do
## jogo ficam menores que um pixel: pesam na tela e na sombra e ainda cintilam. Os limites saíram de fotos lado a lado com
## a malha cheia (tests/malhas_leves.tscn): na distância do jogo não dá para ver a diferença. Quem não está aqui usa a
## malha cheia. Ficam de fora de propósito: a praça do sino (vil_praca: qualquer versão mais leve borra as lajes) e o
## portão (vil_portao: some a cumeeira do telhado).
const TRIS := {
	"vil_muro_n1": 4950, "vil_muro_n2": 4950, "vil_muro_n3": 4950, "vil_muro_pilar": 4950,
	"vil_torre_n1": 9900, "vil_torre_n2": 9900, "vil_torre_n3": 9900, "vil_base_torre": 4950,
	"vil_forja": 6500, "vil_serraria": 6500, "vil_pedreira": 6500, "vil_curtume": 6500, "vil_altar": 6500, "vil_banca": 6500,
	"vil_quadro": 6500, "vil_bau_partida": 6500, "vil_poco": 6500, "vil_espelho": 6500, "vil_barraca": 6500,
}
## O mesmo para moradores e vigias (npc_*), que vêm com 29 mil. O personagem do jogador (ofc_*) fica com a malha cheia.
const TRIS_GENTE := 9900
## Modelos que vieram com um recorte de chão colado embaixo (grama escura, calçada, terra), que em cima do gramado
## parece papelão: a fração da altura que entra na terra, o bastante para o recorte sumir.
const ENTERRA := {"vil_casa_pequena": 0.022, "vil_casa_dupla": 0.031, "vil_serraria": 0.038}
## Peças de acampamento que vieram com a textura quase preta: na câmera do jogo eram um monte escuro sem leitura, de dia
## e de noite. Quanto clarear cada uma (ganho igual ao de `tom`, que vale no lugar deste), medido em foto: o bastante
## para se ler a pintura sem lavar o que já era claro nela.
const CLAREAR := {
	"acp_tenda_sino": 1.2, "acp_tenda_bosque": 1.45, "acp_tenda_charco": 1.75,
	"acp_totem_sino": 1.3, "acp_totem_bosque": 1.45, "acp_totem_charco": 1.65,
	"cz_obelisco": 1.5, "cz_pilar_braseiro": 1.5, "cz_pedra_correntes": 1.5,
}


## assets/modelos/tripo/peles/limpas/<arquivo>.jpg com mipmaps (as opções de importação não vão para o Git, e
## sem mipmap a roupa cintila de longe), ou null.
static func _textura_limpa(arquivo: String) -> Texture2D:
	var caminho := RAIZ + "tripo/peles/limpas/" + arquivo + ".jpg"
	if not _limpas.has(arquivo) and ResourceLoader.exists(caminho):
		var img := (load(caminho) as Texture2D).get_image()
		if img.is_compressed():
			img.decompress()
		img.generate_mipmaps()
		_limpas[arquivo] = ImageTexture.create_from_image(img)
	return _limpas.get(arquivo)


## Coloca o objeto `arquivo` (sem ".glb", sem esqueleto) em `parent`, apoiado no chão e centrado.
## `tam` é o tamanho final em metros (largura, altura, fundo); um eixo com 0 segue a escala da altura.
## `giro` gira em volta de Y (o Tripo entrega a frente do objeto virada para +Z).
## Guarda a altura final em meta "altura", para pôr chamas e luzes no topo.
## `max_tris` > 0 troca a malha por uma versão mais leve (para objetos repetidos, como recursos): a lev_ da peça, se ela
## está em Modelos.LEVES, ou o nível de detalhe da importação; 0 usa o limite do arquivo (TRIS), se houver.
static func objeto(parent: Node3D, arquivo: String, tam: Vector3, giro: float = 0.0, max_tris: int = 0) -> Node3D:
	if max_tris <= 0:
		max_tris = int(TRIS.get(arquivo, 0))
	var fonte := Modelos.leve_de("tripo/" + arquivo) if max_tris > 0 else "tripo/" + arquivo
	var n: Node3D = load(RAIZ + fonte + ".glb").instantiate()
	parent.add_child(n)
	var mi := _malha(n)
	var caixa := AABB(Vector3(-0.5, 0, -0.5), Vector3.ONE)
	if mi != null:
		caixa = mi.get_aabb()
		if max_tris > 0 and fonte.ends_with("/" + arquivo):
			mi.mesh = Modelos.leve(mi.mesh, max_tris)
		var base := mi.get_active_material(0) as StandardMaterial3D
		if base != null:
			var m := base.duplicate() as StandardMaterial3D
			ArteFosca.foscar(m)
			if ArteFosca.construido(arquivo):
				m.normal_scale = ArteFosca.RELEVO_CONSTRUIDO
			if arquivo.begins_with("acf_"):
				load("res://scripts/forte_acampamento.gd").pintar(m)  # sem o atlas do kit a peça sai de barro liso
			if Modelos.saturacao_de(arquivo) < 1.0:
				m.albedo_texture = Modelos.textura_desbotada(m.albedo_texture, Modelos.saturacao_de(arquivo))
			var claro: float = CLAREAR.get(arquivo, 1.0)
			m.albedo_color *= Color(claro, claro, claro) * Modelos.tom_da_terra(arquivo)
			Modelos.some_perto(m, arquivo)
			# passe fosco por cima: escuro no pé, manchas de tom e fissuras (arte_fosca.gd)
			ArteFosca.camada(m, arquivo)
			mi.material_override = m
	var t := caixa.size
	var ey := tam.y / maxf(t.y, 0.001) if tam.y > 0.0 else (tam.x / maxf(t.x, 0.001) if tam.x > 0.0 else tam.z / maxf(t.z, 0.001))
	var esc := Vector3(tam.x / maxf(t.x, 0.001) if tam.x > 0.0 else ey, ey, tam.z / maxf(t.z, 0.001) if tam.z > 0.0 else ey)
	n.scale = esc
	n.rotation.y = giro
	var meio := caixa.get_center() * esc
	n.position = Vector3(-meio.x, -(caixa.position.y + t.y * float(ENTERRA.get(arquivo, 0.0))) * esc.y, -meio.z).rotated(Vector3.UP, giro)
	n.set_meta("altura", t.y * esc.y)
	if mi != null and Modelos.eh_pedra_avulsa(arquivo):
		n.set_meta("modelo", "tripo/" + arquivo)
		n.add_to_group("pedras_avulsas")  # pedras.gd dá colisão às do mapa
	var solido = load("res://scripts/acampamento_solido.gd")
	if mi != null and solido.eh_solida(arquivo):
		solido.marcar(n, arquivo)  # cerca, portão, tenda: ganha colisão depois do mapa montado
	return n


## Peça de kit do Tripo (objetos soltos, tamanho 1 na maior medida no arquivo) com `alt` metros de
## altura, em `pos` e girada `giro` dentro de `parent`. As peças vêm com ~10 mil triângulos: `max_tris` escolhe
## o nível de detalhe (LOD da importação). Devolve o nó que segura a peça.
static func peca(parent: Node3D, arquivo: String, alt: float, pos: Vector3 = Vector3.ZERO, giro: float = 0.0, max_tris: int = 2500) -> Node3D:
	var h := Node3D.new()
	h.name = arquivo
	h.position = pos
	h.rotation.y = giro
	parent.add_child(h)
	objeto(h, arquivo, Vector3(0, alt, 0), 0.0, max_tris)
	return h


## Muda o tom de uma peça já posta (`objeto` ou `peca`): `saturacao` = quanto da cor da textura fica,
## `cor` = multiplica por cima. Para a mesma peça servir a biomas diferentes.
static func tom(n: Node3D, saturacao: float, cor: Color) -> void:
	var mi := _malha(n)
	var m := mi.material_override as StandardMaterial3D if mi != null else null
	if m == null:
		return
	# saturação cheia: usa a textura original (a cópia desbotada ocupa ~22 MB numa de 2048)
	if saturacao < 0.99:
		m.albedo_texture = Modelos.textura_desbotada(m.albedo_texture, saturacao)
	m.albedo_color = cor


static func _malha(n: Node) -> MeshInstance3D:
	if n is MeshInstance3D:
		return n
	for c in n.get_children():
		var r := _malha(c)
		if r != null:
			return r
	return null


static func _esqueleto(n: Node) -> Skeleton3D:
	if n is Skeleton3D:
		return n
	for c in n.get_children():
		var r := _esqueleto(c)
		if r != null:
			return r
	return null


## Transformação do nó `de` até `raiz` (sem precisar estar na árvore).
static func _ate_raiz(de: Node3D, raiz: Node) -> Transform3D:
	var t := Transform3D.IDENTITY
	var n: Node = de
	while n != null and n != raiz:
		if n is Node3D:
			t = (n as Node3D).transform * t
		n = n.get_parent()
	return t


static func _biblioteca(arquivo: String, raiz: Node3D, alvo: Skeleton3D) -> AnimationLibrary:
	if _bibliotecas.has(arquivo):
		return _bibliotecas[arquivo]
	var lib := AnimationLibrary.new()
	if _clipes_de_npc(raiz, lib):
		_bibliotecas[arquivo] = lib
		return lib
	var caminho_alvo := String(raiz.get_path_to(alvo)) if raiz.is_ancestor_of(alvo) else "."
	var mt := _ate_raiz(alvo, raiz).basis
	var mt_q := mt.get_rotation_quaternion()
	for nome in ANIMACOES:
		var tmp: Node = load(RAIZ + "personagens/animacoes/" + nome + ".glb").instantiate()
		var ap := tmp.get_node_or_null("AnimationPlayer") as AnimationPlayer
		var fonte := _esqueleto(tmp)
		var chave := String(nome).capitalize()
		if ap != null and fonte != null and ap.has_animation(chave):
			var a := _converter(ap.get_animation(chave), tmp, fonte, alvo, mt, mt_q, caminho_alvo)
			if nome in ["idle", "walk", "run"]:
				a.loop_mode = Animation.LOOP_LINEAR
			lib.add_animation(nome, a)
		tmp.free()
	_clipes_proprios(raiz, lib)
	_bibliotecas[arquivo] = lib
	return lib


## NPC da vila feito em tools/blender/npcs.py: já traz todos os clipes com os nomes do jogo. Nada é convertido
## (carrega mais rápido) e o quadril fica como está, senão quem cai ou senta escorregaria.
static func _clipes_de_npc(raiz: Node3D, lib: AnimationLibrary) -> bool:
	var ap := raiz.get_node_or_null("AnimationPlayer") as AnimationPlayer
	if ap == null or not ap.has_animation("idle") or not ap.has_animation("falar"):
		return false
	for nome in ap.get_animation_list():
		if nome == "RESET":
			continue
		var a := ap.get_animation(nome).duplicate(true) as Animation
		a.loop_mode = Animation.LOOP_LINEAR if nome in VidaNpc.LACOS else Animation.LOOP_NONE
		lib.add_animation(nome, a)
	return true


## Animações que vieram dentro do próprio arquivo (personagem do jogador animado no Meshy, esqueleto mixamo).
## Entram na biblioteca com o nome de CLIPES (as de andar, correr e morrer trocam as da Kenney); o resto
## entra com o nome original. O deslocamento do quadril para os lados e para a frente sai (quem anda é o
## jogador, pela física), menos nas de SOLTO. O AnimationPlayer do arquivo é apagado.
const CLIPES := {"Walking": "walk", "Walking_Woman": "walk", "Running": "run", "dying_backwards": "death"}
## A escalada fica em laço e sem subir o quadril: quem sobe a rocha é o jogador, pela física (player._escalar).
const CLIPES_LOOP := ["Walking", "Walking_Woman", "Running", "climbing_up_wall"]
const SOLTO := ["dying_backwards", "Climb_Attempt_and_Fall_1", "Climb_Attempt_and_Fall_2"]
## Clipes em que o quadril sai do lugar de verdade, mas o corpo já está lá pela física: o quadril termina
## no lugar do último quadro e faz só uma fração do caminho (chegar no alto da rocha vem de baixo e de trás).
## Na queda da rocha quem cai é o jogador: o quadril fica parado (fração 0).
const RELATIVO := {"Ladder_Climb_Finish": 0.45, "Climb_Attempt_and_Fall": 0.0}


static func _clipes_proprios(raiz: Node3D, lib: AnimationLibrary) -> void:
	var ap := raiz.get_node_or_null("AnimationPlayer") as AnimationPlayer
	if ap == null:
		return
	var nomes := ap.get_animation_list()
	for nome in nomes:
		if nome == "Walking" and nomes.has("Walking_Woman"):
			continue  # a personagem feminina tem um andar próprio
		var a := ap.get_animation(nome).duplicate(true) as Animation
		if RELATIVO.has(nome):
			_quadril_relativo(a, float(RELATIVO[nome]), _quadril_descanso(raiz))
		elif not (nome in SOLTO):
			for t in a.get_track_count():
				if a.track_get_type(t) != Animation.TYPE_POSITION_3D or not String(a.track_get_path(t)).ends_with("Hips"):
					continue
				var k0: Vector3 = a.track_get_key_value(t, 0)
				for k in a.track_get_key_count(t):
					var v: Vector3 = a.track_get_key_value(t, k)
					a.track_set_key_value(t, k, Vector3(k0.x, k0.y if nome == "climbing_up_wall" else v.y, k0.z))
		a.loop_mode = Animation.LOOP_LINEAR if nome in CLIPES_LOOP else Animation.LOOP_NONE
		var chave := String(CLIPES.get(nome, nome))
		if lib.has_animation(chave):
			lib.remove_animation(chave)
		lib.add_animation(chave, a)


static func _quadril_descanso(raiz: Node3D) -> Vector3:
	for sk in raiz.find_children("*", "Skeleton3D", true, false):
		var s := sk as Skeleton3D
		for i in s.get_bone_count():
			if s.get_bone_name(i).ends_with("Hips"):
				return s.get_bone_rest(i).origin
	return Vector3.ZERO


static func _quadril_relativo(a: Animation, fracao: float, descanso: Vector3) -> void:
	for t in a.get_track_count():
		if a.track_get_type(t) != Animation.TYPE_POSITION_3D or not String(a.track_get_path(t)).ends_with("Hips"):
			continue
		var n := a.track_get_key_count(t)
		var fim: Vector3 = a.track_get_key_value(t, n - 1)
		for k in n:
			var v: Vector3 = a.track_get_key_value(t, k)
			var d := (v - fim) * fracao
			a.track_set_key_value(t, k, Vector3(descanso.x, descanso.y + d.y, descanso.z + d.z))


## O arquivo traz animações próprias (o corpo é animado por elas, não pelo corpo.gd).
static func tem_clipes(n: Node) -> bool:
	var ap := n.get_node_or_null("Anim") as AnimationPlayer
	return ap != null and ap.has_animation("Weapon_Combo_1")


static func _prefixo(s: Skeleton3D) -> String:
	for i in s.get_bone_count():
		var nome := s.get_bone_name(i)
		if nome.ends_with("Hips"):
			return nome.trim_suffix("Hips")
	return ""


static func _globais_descanso(s: Skeleton3D) -> Array:
	var g := []
	for i in s.get_bone_count():
		g.append(s.get_bone_global_rest(i))
	return g


## Converte todas as animações de `ap` (cena `raiz_fonte`, de outra biblioteca) para o esqueleto `alvo` do modelo `raiz`.
## `nomes`: nome do osso na Kenney (OSSOS) -> nome na biblioteca de origem. Devolve {nome do clipe: Animation}.
static func converter_de(raiz_fonte: Node, ap: AnimationPlayer, raiz: Node3D, alvo: Skeleton3D, nomes: Dictionary) -> Dictionary:
	var r := {}
	var fonte := _esqueleto(raiz_fonte)
	if ap == null or fonte == null:
		return r
	var mt := _ate_raiz(alvo, raiz).basis
	for nome in ap.get_animation_list():
		r[nome] = _converter(ap.get_animation(nome), raiz_fonte, fonte, alvo, mt, mt.get_rotation_quaternion(), String(raiz.get_path_to(alvo)), nomes)
	return r


## A Godot troca o "." do nome do osso por "_" em alguns arquivos: tenta os dois.
static func _osso_fonte(s: Skeleton3D, nome: String, nomes: Dictionary) -> int:
	var n := String(nomes.get(nome, nome))
	var i := s.find_bone(n)
	return i if i >= 0 else s.find_bone(n.replace(".", "_"))


static func _converter(src: Animation, raiz_fonte: Node, fonte: Skeleton3D, alvo: Skeleton3D, mt: Basis, mt_q: Quaternion, caminho_alvo: String, nomes_fonte: Dictionary = {}) -> Animation:
	var ms := _ate_raiz(fonte, raiz_fonte).basis
	var ms_q := ms.get_rotation_quaternion()
	var gs_rest := _globais_descanso(fonte)
	var gt_rest := _globais_descanso(alvo)
	var prefixo := _prefixo(alvo)
	# trilhas da fonte, por osso
	var rot_tr := {}
	var pos_tr := {}
	for t in src.get_track_count():
		var osso := String(src.track_get_path(t).get_concatenated_subnames())
		var i := fonte.find_bone(osso)
		if i < 0:
			continue
		match src.track_get_type(t):
			Animation.TYPE_ROTATION_3D:
				rot_tr[i] = t
			Animation.TYPE_POSITION_3D:
				pos_tr[i] = t
	# par fonte -> alvo e o desvio de descanso de cada osso. Braços e pernas são "endireitados" em cadeia
	# (ombro, braço, antebraço, mão; coxa, perna, pé): cada osso herda a correção do pai e ganha só o
	# giro que falta para apontar como o da Kenney. Assim a dobra do cotovelo e do joelho fica no eixo certo.
	var pares := {}  # alvo -> fonte
	var desvio := {}  # alvo -> Quaternion
	var acumulado := {}  # alvo -> correção de pose (no mundo)
	for nome in OSSOS:
		var i := _osso_fonte(fonte, nome, nomes_fonte)
		var j := alvo.find_bone(prefixo + String(NOMES.get(nome, nome)))
		if i < 0 or j < 0:
			continue
		pares[j] = i
		var pai_j := alvo.get_bone_parent(j)
		while pai_j >= 0 and not acumulado.has(pai_j):
			pai_j = alvo.get_bone_parent(pai_j)
		var alinha: Quaternion = acumulado[pai_j] if pai_j >= 0 else Quaternion.IDENTITY
		if ALINHAR.has(nome):
			var fi := _osso_fonte(fonte, ALINHAR[nome], nomes_fonte)
			var fj := alvo.find_bone(prefixo + String(NOMES.get(ALINHAR[nome], ALINHAR[nome])))
			if fi >= 0 and fj >= 0:
				var ds: Vector3 = ms * (gs_rest[fi].origin - gs_rest[i].origin)
				var dt: Vector3 = alinha * (mt * (gt_rest[fj].origin - gt_rest[j].origin))
				if ds.length() > 0.0001 and dt.length() > 0.0001:
					alinha = Quaternion(dt.normalized(), ds.normalized()) * alinha
		acumulado[j] = alinha
		var rs: Quaternion = ms_q * gs_rest[i].basis.get_rotation_quaternion()
		var rt: Quaternion = mt_q * gt_rest[j].basis.get_rotation_quaternion()
		desvio[j] = rs.inverse() * alinha * rt
	# quadril: deslocamento proporcional à altura do quadril de cada um
	var quadril_s := _osso_fonte(fonte, "Hips", nomes_fonte)
	var quadril_t := alvo.find_bone(prefixo + "Hips")
	var razao := 1.0
	if quadril_s >= 0 and quadril_t >= 0:
		var hs: float = (ms * gs_rest[quadril_s].origin).y
		var ht: float = (mt * gt_rest[quadril_t].origin).y
		if absf(hs) > 0.0001:
			razao = ht / hs
	var a := Animation.new()
	a.length = src.length
	a.loop_mode = src.loop_mode
	var trilha := {}
	for j in alvo.get_bone_count():
		if not pares.has(j):
			continue
		var t := a.add_track(Animation.TYPE_ROTATION_3D)
		a.track_set_path(t, NodePath(caminho_alvo + ":" + alvo.get_bone_name(j)))
		trilha[j] = t
	var trilha_pos := -1
	if quadril_t >= 0 and quadril_s >= 0:
		trilha_pos = a.add_track(Animation.TYPE_POSITION_3D)
		a.track_set_path(trilha_pos, NodePath(caminho_alvo + ":" + alvo.get_bone_name(quadril_t)))
	var mt_inv := mt.inverse()
	var quadros := maxi(1, int(ceil(src.length * QUADROS_POR_S)))
	for q in quadros + 1:
		var tempo := minf(q / QUADROS_POR_S, src.length)
		# pose global da fonte neste instante
		var gs := []
		gs.resize(fonte.get_bone_count())
		for i in fonte.get_bone_count():
			var local := fonte.get_bone_rest(i)
			var rot := local.basis.get_rotation_quaternion()
			var pos := local.origin
			if rot_tr.has(i):
				rot = src.rotation_track_interpolate(rot_tr[i], tempo)
			if pos_tr.has(i):
				pos = src.position_track_interpolate(pos_tr[i], tempo)
			var lt := Transform3D(Basis(rot).scaled(local.basis.get_scale()), pos)
			var p := fonte.get_bone_parent(i)
			gs[i] = lt if p < 0 else gs[p] * lt
		# pose do alvo: rotação no mundo copiada da fonte, desfeita a cadeia dos pais
		var gt_rot := []
		gt_rot.resize(alvo.get_bone_count())
		for j in alvo.get_bone_count():
			var p := alvo.get_bone_parent(j)
			var pai: Quaternion = Quaternion.IDENTITY if p < 0 else gt_rot[p]
			if pares.has(j):
				var mundo: Quaternion = ms_q * (gs[pares[j]] as Transform3D).basis.get_rotation_quaternion() * desvio[j]
				var g: Quaternion = mt_q.inverse() * mundo
				gt_rot[j] = g
				a.rotation_track_insert_key(trilha[j], tempo, (pai.inverse() * g).normalized())
			else:
				gt_rot[j] = pai * alvo.get_bone_rest(j).basis.get_rotation_quaternion()
		if trilha_pos >= 0:
			var delta: Vector3 = ms * ((gs[quadril_s] as Transform3D).origin - (gs_rest[quadril_s] as Transform3D).origin) * razao
			var pos_t: Vector3 = (gt_rest[quadril_t] as Transform3D).origin + mt_inv * delta
			var pq := alvo.get_bone_parent(quadril_t)
			if pq >= 0:
				pos_t = (gt_rest[pq] as Transform3D).affine_inverse() * pos_t
			a.position_track_insert_key(trilha_pos, tempo, pos_t)
	return a
