## Personagem do jogador criado na tela de criação: corpo base (masculino ou feminino, do Tripo, careca e de
## roupa simples), tom de pele, cabelo do kit e cor do cabelo. Fica salvo na conta em Save.account["personagem"].
## O ofício continua sendo escolhido à parte (ele aparece no lenço, na arma e na armadura).
##
## Código curto (para o coop e para comparar): "sexo;cabelo;cor;pele[;barba]", ex. "m;cabelo_03;castanho;pele2;barba_01".
## Corpos: assets/modelos/tripo/jog_base_<masculino|feminino>.glb, com o esqueleto copiado do batedor
## (tools/rig_por_copia.py) e uma textura por tom de pele (tools/pele_jogador.py e
## tools/acalmar_peles.py, peles/calmas/jog_base_<x>_pele<N>.jpg).
## Cabelos: tripo/cabelo_01..12.glb (kits separados com tools/separar_kit_objetos.py), presos no osso da cabeça.
## Barbas: tripo/barba_01..06.glb (kit do Meshy, separado por tools/separar_barbas.py), também na cabeça e na
## cor do cabelo. Elmos escondem o cabelo, mas a barba continua.
extends RefCounted

const Tripo = preload("res://scripts/tripo.gd")
const Equipamento = preload("res://scripts/equipamento.gd")
const CabeloVivo = preload("res://scripts/cabelo_vivo.gd")
const ArmaduraPele = preload("res://scripts/armadura_pele.gd")
const Roupas = preload("res://scripts/roupas.gd")

## Cabelo e barba na pele (corpo animado do Meshy), como as armaduras (ver armadura_pele.gd): a peça vai para o
## mesmo lugar do encaixe abaixo, cada vértice copia os pesos da pele mais perto (ossos de PELE_CABELO /
## PELE_BARBA) e o que entrar na cabeça é empurrado para fora (FOLGA_CABELO). Assim o cabelo comprido acompanha o
## pescoço e as costas e a cabeça careca não fura o cabelo nas animações. As malhas ficam assadas em
## assets/modelos/tripo/pele/<corpo>__<cabelo|barba>.res: rodar tests/assar_cabelos.tscn ao mudar um corpo,
## um cabelo, uma barba ou o encaixe (SEXOS, CABELOS, BARBAS e as constantes de posição).
const PELE_CABELO := ["Head", "HeadTop_End", "Neck", "Spine2", "Spine1", "LeftShoulder", "RightShoulder"]
const PELE_BARBA := ["Head", "Neck"]
const FOLGA_CABELO := 0.006
## Até que distância da pele o cabelo é empurrado para fora (pega o cabelo que entrava fundo no crânio).
const ALCANCE_CABELO := 0.12
## Touca: o couro cabeludo do próprio corpo, um pouco para fora e na cor do cabelo, por baixo do cabelo (tapa os
## buracos dos modelos e a cabeça careca entre as mechas). Linha da touca na testa, nos lados e na nuca, em
## fração da altura da cabeça (medida na pele) a partir do topo. Os cabelos com "touca": false não levam.
## Pontos (graus em volta da cabeça, 0 = testa e 180 = nuca; altura): testa, entrada, costeleta, por cima da
## orelha, nuca.
const LINHA_CABELO := [[0, 0.22], [28, 0.22], [46, 0.27], [60, 0.36], [70, 0.5], [82, 0.55], [89, 0.47], [100, 0.44],
	[112, 0.46], [122, 0.6], [140, 0.68], [180, 0.7]]
## As orelhas ficam de fora: mais para o lado que TOUCA_ORELHA.x (fração da meia largura da cabeça) e mais baixo
## que TOUCA_ORELHA.y (fração da altura, a partir do topo).
const TOUCA_ORELHA := Vector2(0.85, 0.3)
const TOUCA_PARTES := 3
const TOUCA_FOLGA := 0.003
const TOUCA_COR := 0.6
## A touca some aos poucos na linha do cabelo (RENTE_BEIRA, fração da altura da cabeça). "rente" (Raspado): o
## cabelo do kit não aparece, só a touca, com a pele por baixo (RENTE_ALFA).
const RENTE_ALFA := 0.85
const RENTE_BEIRA := 0.05
## Beira dos cabelos (_assentar), em metros no corpo.
const BEIRA_LONGE := 0.06
const BEIRA_RAIO := 0.09
const ABA_FUNDO := 0.012
const COLA_GROSSO := 0.09
const COLA_ATE := 0.68
## Encaixe medido do cabelo na pele (como o elmo): na faixa de cima do crânio (FAIXA_CRANIO, frações da altura da
## cabeça a partir do topo), o cabelo cobre a cabeça medida nos vértices do corpo com esta folga (largura, -,
## fundo) e fica centrado nela; se já for maior, só centra.
const FAIXA_CRANIO := Vector2(0.15, 0.4)
const COBRE_CRANIO := Vector3(1.06, 1.0, 1.08)

## "cabeca": escala dos cabelos (largura, altura, fundo) para a cabeça do corpo (os cabelos foram medidos nos
## corpos antigos do Tripo; os do Meshy têm a cabeça mais funda da testa à nuca); "olhos": altura dos olhos
## (fração da altura, troca OLHOS); "frente_a"/"frente_b": os cabelos de cada kit vão mais para trás (m).
const SEXOS := {
	"m": {"nome": "Masculino", "arquivo": "jog_base_masculino", "altura": 1.0, "cabeca": Vector3(1.04, 1.04, 1.22), "olhos": 0.95, "frente_a": -0.015, "frente_b": -0.025, "cabeca_d": Vector3(1.36, 1.3, 1.32), "frente_d": -0.013, "cabeca_e": Vector3(1.03, 0.9, 1.02), "frente_e": -0.013, "olhos_e": 0.952},
	"f": {"nome": "Feminino", "arquivo": "jog_base_feminino", "altura": 0.95, "cabeca": Vector3(1.04, 1.04, 1.22), "olhos": 0.965, "frente_a": -0.015, "frente_b": -0.025, "cabeca_d": Vector3(1.32, 1.3, 1.32), "frente_c": -0.03, "olhos_c": 0.953, "frente_d": -0.055, "olhos_d": 0.952, "cabeca_e": Vector3(1.0, 0.9, 0.99), "frente_e": -0.039, "olhos_e": 0.951},
}
const PELES := {
	"pele1": {"nome": "Clara", "cor": Color(0.97, 0.81, 0.67)},
	"pele2": {"nome": "Dourada", "cor": Color(0.74, 0.48, 0.37)},
	"pele3": {"nome": "Morena", "cor": Color(0.69, 0.44, 0.29)},
	"pele4": {"nome": "Escura", "cor": Color(0.48, 0.29, 0.18)},
	"pele5": {"nome": "Retinta", "cor": Color(0.32, 0.2, 0.13)},
}
## Cabelos do kit. "kit": tamanho da maior medida do cabelo no kit original (a escala entre as peças do mesmo
## kit é a mesma); "giro": graus para a frente do cabelo ficar para a frente do rosto; "dy"/"dz": ajuste fino
## em metros (para cima / para a frente), com o personagem de 1,85 m; "aba": a faixa de baixo da peça (m) assenta na
## cabeça (_assentar), para não ficar com cara de gorro; "mechas": como balança (cabelo_vivo.gd);
## "cola": quanto da grossura do kit fica (_colar); "testa": quanto a linha do cabelo desce na
## testa (m), porque a testa do personagem é mais alta que a do manequim.
const CABELOS := {
	"": {"nome": "Careca"},
	"cabelo_01": {"rente": true, "nome": "Raspado", "kit": 0.253, "k": "a", "giro": 0.0, "dy": -0.01, "dz": 0.0},
	"cabelo_02": {"cola": 0.80, "testa": 0.040, "arq": "cabelo_02c", "olho": 0.303, "nome": "Arrepiado", "kit": 0.318, "k": "e", "giro": -90.0, "dy": 0.0, "dz": -0.003},
	"cabelo_03": {"cola": 0.75, "arq": "cabelo_03c", "olho": 0.413, "nome": "Franja de lado", "kit": 0.356, "k": "e", "giro": -90.0, "dy": 0.0, "dz": -0.006},
	"cabelo_04": {"cola": 0.75, "arq": "cabelo_04c", "olho": 0.311, "nome": "Cacheado", "kit": 0.344, "k": "e", "giro": -90.0, "dy": 0.0, "dz": -0.002},
	"cabelo_05": {"cola": 0.75, "testa": 0.045, "arq": "cabelo_05c", "olho": 0.253, "nome": "Topete", "kit": 0.348, "k": "e", "giro": -90.0, "dy": 0.0, "dz": -0.004},
	"cabelo_06": {"cola": 0.70, "arq": "cabelo_06c", "olho": 0.440, "nome": "Chanel", "kit": 0.367, "k": "e", "giro": -90.0, "dy": 0.0, "dz": 0.001},
	"cabelo_07": {"cola": 0.50, "mechas": "solto", "testa": 0.010, "arq": "cabelo_07b", "olho": 0.649, "nome": "Longo solto", "kit": 0.411, "k": "d", "giro": -90.0, "dy": -0.025, "dz": 0.025},
	"cabelo_08": {"cola": 0.50, "mechas": "rabo", "testa": 0.035, "arq": "cabelo_08b", "olho": 0.456, "nome": "Rabo de cavalo", "kit": 0.329, "k": "d", "giro": -90.0, "dy": -0.025, "dz": -0.051},
	"cabelo_09": {"cola": 0.50, "testa": 0.035, "arq": "cabelo_09b", "olho": 0.299, "nome": "Coque", "kit": 0.271, "k": "d", "giro": -90.0, "dy": -0.025, "dz": -0.013},
	"cabelo_10": {"cola": 0.60, "testa": 0.075, "mechas": "rabo", "arq": "cabelo_10c", "olho": 0.552, "nome": "Trança", "kit": 0.454, "k": "e", "giro": -90.0, "dy": 0.0, "dz": -0.030},
	"cabelo_11": {"cola": 0.50, "mechas": "trancas", "testa": 0.030, "arq": "cabelo_11b", "olho": 0.597, "nome": "Duas tranças", "kit": 0.385, "k": "d", "giro": -90.0, "dy": -0.025, "dz": -0.004},
	"cabelo_12": {"cola": 0.35, "mechas": "solto", "testa": 0.015, "arq": "cabelo_12b", "olho": 0.577, "nome": "Ondulado", "kit": 0.350, "k": "d", "giro": -90.0, "dy": -0.025, "dz": 0.001},
}
## Metros no jogo por unidade do kit (personagem de 1,85 m). Cada kit veio de uma imagem, com escala própria.
## "c" (22/12, tools/separar_kit_tripo.py): mesma cabeça de manequim em todas as peças, já tirada da malha; no
## CABELOS, "arq" é o arquivo da peça quando não é o próprio id (o id fica salvo na conta, por isso não muda).
## "d" (22/12, tools/separar_cabelos_tripo.py): os compridos, sem manequim; a escala por eixo é a "cabeca_d" do
## corpo (cabeça do personagem / cabeça do manequim do kit) e o que ainda entrar na cabeça é empurrado para fora.
## "e" (mesmo script, "curtos"): os curtos e a trança, igual ao "d" com a "cabeca_e".
const KIT_ESC := {"a": 0.95, "c": 1.0, "d": 1.0, "e": 1.0}
## Altura dos olhos do personagem (fração da altura): nos kits "c" e "d" os olhos do manequim
## ficam no mesmo lugar dos olhos do personagem ("olho" = altura dos
## olhos do manequim, em fração da altura da peça).
const OLHOS := 0.925
## O osso da cabeça fica atrás do meio do crânio: o cabelo vai um pouco para a frente (m, personagem de 1,85 m).
const FRENTE_CABECA := 0.035
## Os cabelos vêm cinza-areia claro: a cor multiplica (por isso os tons já vêm mais claros que o resultado).
const CORES_CABELO := {
	"preto": {"nome": "Preto", "cor": Color(0.2, 0.17, 0.16)},
	"castanho": {"nome": "Castanho", "cor": Color(0.55, 0.36, 0.22)},
	"ruivo": {"nome": "Ruivo", "cor": Color(1.0, 0.5, 0.25)},
	"loiro": {"nome": "Loiro", "cor": Color(1.25, 1.05, 0.6)},
	"grisalho": {"nome": "Grisalho", "cor": Color(0.95, 0.95, 0.97)},
	"branco": {"nome": "Branco", "cor": Color(1.35, 1.35, 1.35)},
	"nevoa": {"nome": "Azul-névoa", "cor": Color(0.55, 0.8, 1.2)},
	"brasa": {"nome": "Brasa", "cor": Color(1.3, 0.4, 0.15)},
}
## Barbas do kit. "kit": maior medida da peça no kit (unidades do kit; todas na mesma escala); "topo": quanto o
## alto da peça fica abaixo da altura dos olhos (m, personagem de 1,85 m); "dz": ajuste para a frente (m).
const BARBAS := {
	"": {"nome": "Sem barba"},
	"barba_01": {"nome": "Barba curta", "kit": 0.227, "topo": 0.04, "dz": 0.0},
	"barba_02": {"nome": "Barba longa", "kit": 0.318, "topo": 0.04, "dz": 0.0},
	"barba_03": {"nome": "Cavanhaque", "kit": 0.2, "topo": 0.075, "dz": 0.03},
	"barba_04": {"nome": "Bigode", "kit": 0.259, "topo": 0.072, "dz": 0.0},
	"barba_05": {"nome": "Barba trançada", "kit": 0.325, "topo": 0.04, "dz": 0.0},
	"barba_06": {"nome": "Costeletas", "kit": 0.279, "topo": 0.035, "dz": 0.0},
}
## Metros por unidade do kit de barbas (personagem de 1,85 m) e quanto a frente do rosto fica à frente do
## osso da cabeça (m).
const BARBA_ESC := 0.64
const BARBA_FRENTE := 0.095
const PADRAO := {"sexo": "m", "cabelo": "cabelo_03", "cor": "castanho", "pele": "pele2", "barba": ""}


static func dados_da_conta() -> Dictionary:
	var d = Save.account.get("personagem", null)
	return normalizar(d) if d is Dictionary else {}


static func tem_personagem() -> bool:
	return Save.account.get("personagem", null) is Dictionary


static func normalizar(d: Dictionary) -> Dictionary:
	var r := PADRAO.duplicate()
	if SEXOS.has(String(d.get("sexo", ""))):
		r["sexo"] = String(d["sexo"])
	if CABELOS.has(String(d.get("cabelo", "-"))):
		r["cabelo"] = String(d["cabelo"])
	if CORES_CABELO.has(String(d.get("cor", ""))):
		r["cor"] = String(d["cor"])
	if PELES.has(String(d.get("pele", ""))):
		r["pele"] = String(d["pele"])
	if BARBAS.has(String(d.get("barba", "-"))):
		r["barba"] = String(d["barba"])
	return r


static func codigo(d: Dictionary) -> String:
	if d.is_empty():
		return ""
	var n := normalizar(d)
	var c := "%s;%s;%s;%s" % [n["sexo"], n["cabelo"], n["cor"], n["pele"]]
	return c + (";" + String(n["barba"]) if n["barba"] != "" else "")


static func de_codigo(c: String) -> Dictionary:
	var p := c.split(";")
	if p.size() < 4:
		return {}
	return normalizar({"sexo": p[0], "cabelo": p[1], "cor": p[2], "pele": p[3], "barba": p[4] if p.size() > 4 else ""})


static func codigo_da_conta() -> String:
	return codigo(dados_da_conta())


## O corpo e o cabelo existem nos arquivos (sem eles, o jogo usa o modelo do ofício).
static func disponivel(d: Dictionary) -> bool:
	return not d.is_empty() and ResourceLoader.exists(Tripo.RAIZ + "tripo/" + String(SEXOS[d["sexo"]]["arquivo"]) + ".glb")


static func arquivo(d: Dictionary) -> String:
	return String(SEXOS[d["sexo"]]["arquivo"])


## Monta o personagem em `parent` (que já precisa estar na árvore) com `altura` metros (para o masculino).
static func montar(parent: Node3D, d: Dictionary, altura: float) -> Node3D:
	var sx: Dictionary = SEXOS[d["sexo"]]
	var alto := altura * float(sx["altura"])
	var n := Tripo.personagem(parent, String(sx["arquivo"]), alto)
	n.set_meta("personagem", codigo(d))
	n.set_meta("corpo", String(sx["arquivo"]))
	var mi := _malha(n)
	if mi != null:
		var tex_path := "%stripo/peles/calmas/%s_%s.jpg" % [Tripo.RAIZ, sx["arquivo"], d["pele"]]
		var m := mi.material_override as StandardMaterial3D
		if m != null and ResourceLoader.exists(tex_path):
			m.albedo_texture = load(tex_path)
	Roupas.vestir(n, Roupas.INICIAL)
	var cab := String(d["cabelo"])
	if cab != "" and ResourceLoader.exists(Tripo.RAIZ + "tripo/" + cab + ".glb"):
		_por_cabelo(n, parent, cab, CORES_CABELO[d["cor"]]["cor"], alto, sx)
	var barba := String(d.get("barba", ""))
	if barba != "" and ResourceLoader.exists(Tripo.RAIZ + "tripo/" + barba + ".glb"):
		_por_barba(n, parent, barba, CORES_CABELO[d["cor"]]["cor"], alto, sx)
	return n


static func _malha(n: Node) -> MeshInstance3D:
	for c in n.find_children("*", "MeshInstance3D", true, false):
		return c
	return null


## Prende o cabelo no osso da cabeça: monta na pose de descanso, no lugar certo em volta da cabeça, e passa
## para dentro de um BoneAttachment3D mantendo a posição (assim ele segue a cabeça nas animações).
static func _por_cabelo(n: Node3D, parent: Node3D, cab: String, cor: Color, alto: float, sx: Dictionary = {}) -> void:
	var cabeca: Vector3 = sx.get("cabeca", Vector3.ONE)
	var skel: Skeleton3D = null
	for s in n.find_children("*", "Skeleton3D", true, false):
		skel = s
		break
	if skel == null:
		return
	var osso := skel.find_bone("mixamorig_Head")
	if osso < 0:
		return
	var c: Dictionary = CABELOS[cab]
	var k := alto / 1.85
	var tam := float(c["kit"]) * float(KIT_ESC[c["k"]]) * k
	var h := Node3D.new()
	h.name = "Cabelo"
	# a peça vem com a maior medida = 1, base em y = 0 e centrada: a escala é o tamanho em metros
	var obj: Node3D = load(Tripo.RAIZ + "tripo/" + String(c.get("arq", cab)) + ".glb").instantiate()
	h.add_child(obj)
	if c["k"] in ["d", "e"]:
		cabeca = sx.get("cabeca_" + String(c["k"]), Vector3.ONE * 1.3)
	if absf(float(c["giro"])) == 90.0:
		cabeca = Vector3(cabeca.z, cabeca.y, cabeca.x)  # peça deitada de lado no kit: o fundo dela é o x
	obj.scale = cabeca * tam
	for mi in obj.find_children("*", "MeshInstance3D", true, false):
		var base := (mi as MeshInstance3D).get_active_material(0) as StandardMaterial3D
		if base != null:
			var m := base.duplicate() as StandardMaterial3D
			m.metallic = 0.0
			m.roughness = 0.85
			m.albedo_color = cor
			(mi as MeshInstance3D).material_override = m
	var alt_peca: float = _altura_peca(obj) * tam * cabeca.y
	# cabeça: centro (x, z) pelo osso, topo pela altura do personagem; frente = +Z do arquivo do Tripo
	var glob_osso := skel.global_transform * skel.get_bone_global_rest(osso)
	var frente := n.global_transform.basis.z
	frente.y = 0.0
	frente = frente.normalized() if frente.length() > 0.01 else Vector3.BACK
	var topo := parent.global_position.y + alto * parent.global_transform.basis.get_scale().y
	var centro := glob_osso.origin
	var giro := atan2(frente.x, frente.z) + deg_to_rad(float(c["giro"]))
	var base_y := topo + 0.012 * k - alt_peca
	if c.has("olho"):
		base_y = parent.global_position.y + alto * float(sx.get("olhos_" + String(c["k"]), sx.get("olhos", OLHOS))) * parent.global_transform.basis.get_scale().y - float(c["olho"]) * alt_peca
	var desejado := Transform3D(Basis(Vector3.UP, giro), Vector3(centro.x, base_y + float(c["dy"]) * k, centro.z) + frente * (FRENTE_CABECA + float(c["dz"]) + float(sx.get("frente_" + String(c["k"]), 0.0))) * k)
	if _na_pele(n, skel, h, obj, desejado, cab, PELE_CABELO, c["k"] == "a", c["k"] == "c", c.get("touca", true), c.get("rente", false), 0.0 if c["k"] in ["c", "d", "e"] else float(c.get("aba", -1.0)), float(c.get("testa", 0.0)), String(c.get("mechas", "")), float(c.get("cola", 1.0))):
		return
	var anexo := BoneAttachment3D.new()
	anexo.bone_name = "mixamorig_Head"
	skel.add_child(anexo)
	anexo.add_child(h)
	h.transform = glob_osso.affine_inverse() * desejado


## Prende a barba no osso da cabeça, na frente do rosto: o alto da peça fica na altura dos olhos menos
## "topo", encostada na frente do rosto (BARBA_FRENTE). Segue a cabeça nas animações como o cabelo.
static func _por_barba(n: Node3D, parent: Node3D, barba: String, cor: Color, alto: float, sx: Dictionary) -> void:
	var skel: Skeleton3D = null
	for s in n.find_children("*", "Skeleton3D", true, false):
		skel = s
		break
	if skel == null or skel.find_bone("mixamorig_Head") < 0:
		return
	var osso := skel.find_bone("mixamorig_Head")
	var c: Dictionary = BARBAS[barba]
	var k := alto / 1.85
	var tam := float(c["kit"]) * BARBA_ESC * k
	var h := Node3D.new()
	h.name = "Barba"
	# a peça vem com a maior medida = 1 e centrada (tools/separar_barbas.py)
	var obj: Node3D = load(Tripo.RAIZ + "tripo/" + barba + ".glb").instantiate()
	h.add_child(obj)
	obj.scale = Vector3.ONE * tam
	for mi in obj.find_children("*", "MeshInstance3D", true, false):
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(0.8, 0.77, 0.72) * cor
		m.albedo_color.a = 1.0
		m.metallic = 0.0
		m.roughness = 0.85
		(mi as MeshInstance3D).material_override = m
	var mi0 := _malha(obj)
	var caixa := mi0.get_aabb() if mi0 != null else AABB(Vector3(-0.5, -0.5, -0.5), Vector3.ONE)
	var glob_osso := skel.global_transform * skel.get_bone_global_rest(osso)
	var frente := n.global_transform.basis.z
	frente.y = 0.0
	frente = frente.normalized() if frente.length() > 0.01 else Vector3.BACK
	var esc_y := parent.global_transform.basis.get_scale().y
	var olhos_y := parent.global_position.y + alto * float(sx.get("olhos", OLHOS)) * esc_y
	var topo_peca := (caixa.position.y + caixa.size.y) * tam
	var fundo_peca := caixa.position.z * tam  # o lado de trás da peça encosta no rosto
	var centro := glob_osso.origin
	var pos := Vector3(centro.x, olhos_y - (float(c["topo"]) * k) - topo_peca, centro.z) \
		+ frente * ((BARBA_FRENTE + float(c["dz"])) * k - fundo_peca)
	var desejado := Transform3D(Basis(Vector3.UP, atan2(frente.x, frente.z)), pos)
	if _na_pele(n, skel, h, obj, desejado, barba, PELE_BARBA):
		return
	var anexo := BoneAttachment3D.new()
	anexo.bone_name = "mixamorig_Head"
	skel.add_child(anexo)
	anexo.add_child(h)
	h.transform = glob_osso.affine_inverse() * desejado


static func _altura_peca(obj: Node3D) -> float:
	var mi := _malha(obj)
	return mi.get_aabb().size.y if mi != null else 1.0


## Veste `obj` (dentro de `h`, que iria para `desejado` no mundo) na pele do corpo animado: uma MeshInstance3D
## chamada como `h` ("Cabelo"/"Barba") no esqueleto, com a skin do corpo. Sem corpo animado, devolve false e a
## peça fica presa no osso da cabeça como antes.
## `medir`: encaixe medido no crânio (_cobrir_cranio); `manequim`: a peça traz uma cabeça de manequim dentro;
## `touca`: põe a touca por baixo (_por_touca).
static func _na_pele(n: Node3D, skel: Skeleton3D, h: Node3D, obj: Node3D, desejado: Transform3D, id: String, pele: Array, medir := false, manequim := false, touca := false, rente := false, aba := -1.0, testa := 0.0, mechas := "", cola := 1.0) -> bool:
	if not Tripo.tem_clipes(n):
		return false
	var corpo_mi: MeshInstance3D = null
	for c in skel.get_children():
		if c is MeshInstance3D and (c as MeshInstance3D).skin != null and not (String(c.name).begins_with("Pele") or String(c.name).begins_with("Roupa") or c.name in ["Cabelo", "Barba"]):
			corpo_mi = c
			break
	if corpo_mi == null:
		return false
	var fontes: Array[MeshInstance3D] = []
	for mi in obj.find_children("*", "MeshInstance3D", true, false):
		if (mi as MeshInstance3D).mesh != null:
			fontes.append(mi)
	if fontes.is_empty():
		return false
	var corpo := String(n.get_meta("corpo", "corpo%d" % corpo_mi.mesh.get_rid().get_id()))
	var malha := ArmaduraPele.malha_do_kit(corpo, id)
	if malha == null:
		var giro_sk := Equipamento._giro_esqueleto(n, skel)
		# espaço do corpo (o mesmo das armaduras): eixos do modelo, unidade do arquivo
		var para_corpo := Transform3D(giro_sk, Vector3.ZERO) * corpo_mi.transform
		var do_mundo := para_corpo * corpo_mi.global_transform.affine_inverse()
		var d := ArmaduraPele.dados(corpo_mi, para_corpo)
		malha = ArrayMesh.new()
		var locais := []
		for mi in fontes:
			var no_h := Transform3D.IDENTITY
			var x: Node = mi
			while x != null and x != h:
				no_h = (x as Node3D).transform * no_h
				x = x.get_parent()
			locais.append(do_mundo * desejado * no_h)
		var ajuste := _cobrir_cranio(fontes, locais, d) if medir else Transform3D.IDENTITY
		var so_tira := Callable()
		if manequim or aba > 0.0:
			# nada é empurrado para fora (resto de manequim, fundo chato da peça): o que está dentro da cabeça sai
			# e a touca tapa onde o cabelo entrava no crânio
			so_tira = func(_j: int) -> bool: return true
		for i in fontes.size():
			var mi := fontes[i]
			var fonte := mi.mesh
			var local: Transform3D = ajuste * (locais[i] as Transform3D)
			if aba >= 0.0:
				fonte = _assentar(fonte, local, d, aba, testa, cola)
				local = Transform3D.IDENTITY
			var m := ArmaduraPele.vestir(fonte, local, d, pele, para_corpo.affine_inverse(), FOLGA_CABELO, ALCANCE_CABELO, so_tira)
			if m == null:
				continue
			for s in m.get_surface_count():
				malha.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, m.surface_get_arrays(s))
		if mechas != "":
			var cab := -1
			for b in corpo_mi.skin.get_bind_count():
				if String(corpo_mi.skin.get_bind_name(b)).ends_with("Head") or corpo_mi.skin.get_bind_bone(b) == skel.find_bone("mixamorig_Head"):
					cab = b
			CabeloVivo.preparar(malha, mechas, d, para_corpo, corpo_mi.skin.get_bind_count(), cab)
		if touca:
			if rente:
				malha.clear_surfaces()
			_por_touca(malha, corpo_mi.mesh, d, para_corpo.affine_inverse())
		ArmaduraPele.guardar(corpo + "|" + id, malha)
	if malha.get_surface_count() == 0:
		return false
	var nova := MeshInstance3D.new()
	nova.name = h.name
	nova.mesh = malha
	skel.add_child(nova)
	nova.transform = corpo_mi.transform
	nova.skin = corpo_mi.skin
	nova.skeleton = nova.get_path_to(skel)
	CabeloVivo.ligar(skel, nova)
	var mat := fontes[0].material_override
	if mat == null:
		mat = fontes[0].get_active_material(0)
	var mat_touca: Material = null
	if mat is StandardMaterial3D:
		var t := (mat as StandardMaterial3D).duplicate() as StandardMaterial3D
		t.albedo_texture = null
		t.albedo_color = Color((mat as StandardMaterial3D).albedo_color * TOUCA_COR, 1.0)
		# a beira da touca some na pele (alfa por vértice)
		t.albedo_color.a = RENTE_ALFA if rente else 1.0
		t.vertex_color_use_as_albedo = true
		t.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat_touca = t
	for s in malha.get_surface_count():
		nova.set_surface_override_material(s, mat_touca if malha.surface_get_name(s) == "touca" and mat_touca != null else mat)
	h.free()
	return true


## Ajuste do cabelo (no espaço do corpo) para ele cobrir o crânio: mede a cabeça e o cabelo na mesma faixa de
## altura e estica o cabelo na largura e no fundo (só para mais) em volta do centro da cabeça.
static func _cobrir_cranio(fontes: Array[MeshInstance3D], locais: Array, d: Dictionary) -> Transform3D:
	var r := ArmaduraPele.caixa(d, ArmaduraPele.regiao(d, ["Head", "HeadTop_End"]))
	var y0 := r.end.y - r.size.y * FAIXA_CRANIO.y
	var y1 := r.end.y - r.size.y * FAIXA_CRANIO.x
	var na_faixa := func(p: Vector3) -> bool: return p.y >= y0 and p.y <= y1
	var cab := ArmaduraPele.caixa(d, ArmaduraPele.regiao(d, ["Head", "HeadTop_End"]), na_faixa)
	var q := AABB()
	var tem := false
	for i in fontes.size():
		var t: Transform3D = locais[i]
		var m := fontes[i].mesh
		for sf in m.get_surface_count():
			for v in (m.surface_get_arrays(sf)[Mesh.ARRAY_VERTEX] as PackedVector3Array):
				var w := t * v
				if not na_faixa.call(w):
					continue
				if not tem:
					q = AABB(w, Vector3.ZERO)
					tem = true
				else:
					q = q.expand(w)
	if not tem or q.size.x < 0.01 or q.size.z < 0.01:
		return Transform3D.IDENTITY
	var ex := maxf(1.0, cab.size.x * COBRE_CRANIO.x / q.size.x)
	var ez := maxf(1.0, cab.size.z * COBRE_CRANIO.z / q.size.z)
	# o centro da faixa do cabelo vai para o centro da cabeça; a escala é em volta dele
	var c := Vector3(cab.get_center().x, 0.0, cab.get_center().z)
	var qc := Vector3(q.get_center().x, 0.0, q.get_center().z)
	return Transform3D(Basis.from_scale(Vector3(ex, 1.0, ez)), c - Basis.from_scale(Vector3(ex, 1.0, ez)) * qc)


## Afina o cabelo contra a cabeça (o do kit é grosso e, na cabeça do personagem, ficava com cara de capacete): a
## distância até a pele encolhe para `cola` dela até COLA_GROSSO, e o que passa disso (coque, rabo) vem junto sem
## deformar. Abaixo de `ate` o efeito some aos poucos (mechas soltas).
static func _colar(p: Vector3, d: Dictionary, grade: Dictionary, idx: PackedInt32Array, cola: float, ate: float) -> Vector3:
	var pos: PackedVector3Array = d["pos"]
	var nor: PackedVector3Array = d["nor"]
	var n := Vector3.ZERO
	var h := 0.0
	var peso := 0.0
	for par in ArmaduraPele._perto(d, grade, p, 10, idx):
		var w := 1.0 / (float(par[0]) + 0.0002)
		n += nor[par[1]] * w
		h += (p - pos[par[1]]).dot(nor[par[1]]) * w
		peso += w
	if peso <= 0.0:
		return p
	h /= peso
	if h <= 0.0:
		return p
	return p - n.normalized() * minf(h, COLA_GROSSO) * (1.0 - cola) * smoothstep(ate - 0.05, ate, p.y)


## Assenta a beira do cabelo aberto (kits "c" e "d") na pele: cada vértice da beira que está a menos de BEIRA_LONGE da
## cabeça vai até ela, e o cabelo em volta acompanha, cada vez menos, até BEIRA_RAIO. Nas peças fechadas (kit "a")
## a beira é a faixa de baixo, com `aba` metros, e entra na pele (ABA_FUNDO): o fundo chato da peça some. A malha volta no espaço do corpo.
static func _assentar(fonte: Mesh, local: Transform3D, d: Dictionary, aba := 0.0, testa := 0.0, cola := 1.0) -> ArrayMesh:
	var am := ArrayMesh.new()
	var idx := ArmaduraPele.regiao(d, ["Head", "HeadTop_End", "Neck"])
	var grade: Dictionary = ArmaduraPele._grade(d, "Head,HeadTop_End,Neck", idx)
	var pos: PackedVector3Array = d["pos"]
	var nor: PackedVector3Array = d["nor"]
	var cx := ArmaduraPele.caixa(d, ArmaduraPele.regiao(d, ["Head", "HeadTop_End"]))
	var linha := cx.end.y - cx.size.y * 0.15
	var nb := local.basis.inverse().transposed()
	for s in fonte.get_surface_count():
		var arr := fonte.surface_get_arrays(s)
		var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var ns: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
		var ix: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
		# os vértices se repetem nas emendas da textura: a beira é medida pela posição
		var num := {}
		var de := PackedInt32Array()
		de.resize(vs.size())
		for i in vs.size():
			var k := Vector3i((vs[i] * 20000.0).round())
			if not num.has(k):
				num[k] = num.size()
			de[i] = num[k]
			vs[i] = local * vs[i]
			# desce a linha do cabelo: só na frente, tudo na beira e nada no alto da cabeça
			var frente := smoothstep(-0.02, cx.size.z * 0.25, vs[i].z - cx.get_center().z)
			vs[i].y -= testa * frente * clampf((cx.end.y + 0.02 - vs[i].y) / (cx.end.y + 0.02 - linha), 0.0, 1.0)
			if cola < 1.0:
				vs[i] = _colar(vs[i], d, grade, idx, cola, cx.end.y - cx.size.y * COLA_ATE)
			ns[i] = (nb * ns[i]).normalized()
		var arestas := {}
		for t in ix.size() / 3:
			for k in 3:
				var a := ix[t * 3 + k]
				var b := ix[t * 3 + (k + 1) % 3]
				var c := Vector2i(mini(de[a], de[b]), maxi(de[a], de[b]))
				arestas[c] = [a, b] if not arestas.has(c) else []
		if aba > 0.0:
			var baixo := INF
			for v in vs:
				baixo = minf(baixo, v.y)
			arestas = {0: range(vs.size()).filter(func(i): return vs[i].y < baixo + aba)}
		var puxa := {}
		for c in arestas:
			for v in arestas[c]:
				if puxa.has(de[v]):
					continue
				var viz := ArmaduraPele._perto(d, grade, vs[v], 1, idx)
				if viz.is_empty():
					continue
				var j: int = viz[0][1]
				var alvo := pos[j] + nor[j] * (FOLGA_CABELO if aba == 0.0 else -ABA_FUNDO)
				var mov := nor[j] * (alvo - vs[v]).dot(nor[j])
				if sqrt(float(viz[0][0])) < (BEIRA_LONGE if aba == 0.0 else BEIRA_LONGE * 2.0):
					puxa[de[v]] = [vs[v], mov]
		var beira := puxa.values()
		var saida := vs.duplicate()
		for i in vs.size():
			var soma := Vector3.ZERO
			var peso := 0.0
			var perto := BEIRA_RAIO
			for b in beira:
				var dist: float = vs[i].distance_to(b[0])
				if dist < BEIRA_RAIO:
					var w := 1.0 / (dist * dist + 0.00002)
					soma += (b[1] as Vector3) * w
					peso += w
					perto = minf(perto, dist)
			if peso > 0.0:
				saida[i] = vs[i] + soma / peso * (1.0 - smoothstep(0.0, BEIRA_RAIO, perto))
		arr[Mesh.ARRAY_VERTEX] = saida
		arr[Mesh.ARRAY_NORMAL] = ns
		am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return am


## Altura da linha do cabelo (LINHA_CABELO) no ângulo `g`.
static func _linha_do_cabelo(g: float) -> float:
	for i in range(1, LINHA_CABELO.size()):
		var a: Array = LINHA_CABELO[i - 1]
		var b: Array = LINHA_CABELO[i]
		if g <= b[0]:
			return lerpf(a[1], b[1], smoothstep(0.0, 1.0, (g - a[0]) / float(b[0] - a[0])))
	return LINHA_CABELO[-1][1]


## Quanto da touca aparece no ponto `p` da pele (0 = fora do cabelo). `r`: caixa da cabeça.
static func _beira_da_touca(p: Vector3, r: AABB) -> float:
	var c := r.get_center()
	var linha := _linha_do_cabelo(rad_to_deg(atan2(absf(p.x - c.x), p.z - c.z)))
	# a orelha fica de fora
	if absf(p.x - c.x) > r.size.x * 0.5 * TOUCA_ORELHA.x and p.y < r.end.y - r.size.y * TOUCA_ORELHA.y:
		return 0.0
	return clampf((p.y - r.end.y + r.size.y * linha) / (r.size.y * RENTE_BEIRA), 0.0, 1.0)


## Touca: os triângulos do couro cabeludo do corpo (acima da linha da touca, que desce da testa para a nuca),
## um pouco para fora da pele e com os mesmos ossos e pesos dela. Vai como a superfície "touca" do cabelo.
static func _por_touca(malha: ArrayMesh, corpo: Mesh, d: Dictionary, de_corpo: Transform3D) -> void:
	var pos: PackedVector3Array = d["pos"]
	var nor: PackedVector3Array = d["nor"]
	var dom: PackedStringArray = d["dom"]
	var r := ArmaduraPele.caixa(d, ArmaduraPele.regiao(d, ["Head", "HeadTop_End"]))
	var arr := corpo.surface_get_arrays(0)
	var bs: PackedInt32Array = arr[Mesh.ARRAY_BONES]
	var ws: PackedFloat32Array = arr[Mesh.ARRAY_WEIGHTS]
	var por := bs.size() / maxi(pos.size(), 1)
	var ix: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
	var cabeca := ["Head", "HeadTop_End"]
	var novo := {}
	var vs := PackedVector3Array()
	var ns := PackedVector3Array()
	var co := PackedColorArray()
	var ob := PackedInt32Array()
	var pe := PackedFloat32Array()
	var tri := PackedInt32Array()
	for t in ix.size() / 3:
		var q := [ix[t * 3], ix[t * 3 + 1], ix[t * 3 + 2]]
		if not (dom[q[0]] in cabeca and dom[q[1]] in cabeca and dom[q[2]] in cabeca):
			continue
		# a linha do cabelo é mais fina que os triângulos da pele: cada um vira TOUCA_PARTES² e a beira é medida
		# em cada ponto novo
		var num := {}
		var alguma := false
		for u in TOUCA_PARTES + 1:
			for v in TOUCA_PARTES + 1 - u:
				var peso := [float(u) / TOUCA_PARTES, float(v) / TOUCA_PARTES, float(TOUCA_PARTES - u - v) / TOUCA_PARTES]
				var ch := []
				for k in 3:
					if peso[k] > 0.0:
						ch.append([q[k], peso[k]])
				ch.sort_custom(func(x, y): return x[0] < y[0])
				var chave := str(ch)
				if not novo.has(chave):
					var p := Vector3.ZERO
					var no := Vector3.ZERO
					var soma := {}
					for par in ch:
						p += pos[par[0]] * float(par[1])
						no += nor[par[0]] * float(par[1])
						for k in por:
							var o := bs[int(par[0]) * por + k]
							soma[o] = float(soma.get(o, 0.0)) + ws[int(par[0]) * por + k] * float(par[1])
					novo[chave] = vs.size()
					vs.append(de_corpo * (p + no.normalized() * TOUCA_FOLGA))
					ns.append((de_corpo.basis * no).normalized())
					co.append(Color(1, 1, 1, _beira_da_touca(p, r)))
					var lista := soma.keys()
					lista.sort_custom(func(x, y): return soma[x] > soma[y])
					var total := 0.0
					for k in mini(4, lista.size()):
						total += float(soma[lista[k]])
					for k in 4:
						ob.append(int(lista[k]) if k < lista.size() else 0)
						pe.append(float(soma[lista[k]]) / total if k < lista.size() and total > 0.0 else 0.0)
				num[Vector2i(u, v)] = novo[chave]
				alguma = alguma or co[novo[chave]].a > 0.0
		if not alguma:
			continue
		for u in TOUCA_PARTES:
			for v in TOUCA_PARTES - u:
				tri.append_array([num[Vector2i(u + 1, v)], num[Vector2i(u, v + 1)], num[Vector2i(u, v)]])
				if u + v < TOUCA_PARTES - 1:
					tri.append_array([num[Vector2i(u + 1, v)], num[Vector2i(u + 1, v + 1)], num[Vector2i(u, v + 1)]])
	if tri.is_empty():
		return
	var t_arr := []
	t_arr.resize(Mesh.ARRAY_MAX)
	t_arr[Mesh.ARRAY_VERTEX] = vs
	t_arr[Mesh.ARRAY_NORMAL] = ns
	t_arr[Mesh.ARRAY_COLOR] = co
	t_arr[Mesh.ARRAY_BONES] = ob
	t_arr[Mesh.ARRAY_WEIGHTS] = pe
	t_arr[Mesh.ARRAY_INDEX] = tri
	malha.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, t_arr)
	malha.surface_set_name(malha.get_surface_count() - 1, "touca")
