## Personagem do jogador criado na tela de criação: corpo base (masculino ou feminino, do Tripo, careca e de
## roupa simples), tom de pele, cabelo do kit e cor do cabelo. Fica salvo na conta em Save.account["personagem"].
## O ofício continua sendo escolhido à parte (ele aparece no lenço, na arma e na armadura).
##
## Código curto (para o coop e para comparar): "sexo;cabelo;cor;pele[;barba]", ex. "m;cabelo_03;castanho;pele2;barba_01".
## Corpos: assets/modelos/tripo/jog_base_<masculino|feminino>.glb, com o esqueleto copiado do batedor
## (tools/rig_por_copia.py) e uma textura por tom de pele (tools/pele_jogador.py, peles/jog_base_<x>_pele<N>.jpg).
## Cabelos: tripo/cabelo_01..12.glb (kits separados com tools/separar_kit_objetos.py), presos no osso da cabeça.
## Barbas: tripo/barba_01..06.glb (kit do Meshy, separado por tools/separar_barbas.py), também na cabeça e na
## cor do cabelo. Elmos escondem o cabelo, mas a barba continua.
extends RefCounted

const Tripo = preload("res://scripts/tripo.gd")

## "cabeca": escala dos cabelos (largura, altura, fundo) para a cabeça do corpo (os cabelos foram medidos nos
## corpos antigos do Tripo; os do Meshy têm a cabeça mais funda da testa à nuca); "olhos": altura dos olhos
## (fração da altura, troca OLHOS); "frente_a"/"frente_b": os cabelos de cada kit vão mais para trás (m).
const SEXOS := {
	"m": {"nome": "Masculino", "arquivo": "jog_base_masculino", "altura": 1.0, "cabeca": Vector3(1.04, 1.04, 1.22), "olhos": 0.95, "frente_a": -0.015, "frente_b": -0.025},
	"f": {"nome": "Feminino", "arquivo": "jog_base_feminino", "altura": 0.95, "cabeca": Vector3(1.04, 1.04, 1.22), "olhos": 0.965, "frente_a": -0.015, "frente_b": -0.025},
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
## em metros (para cima / para a frente), com o personagem de 1,85 m.
const CABELOS := {
	"": {"nome": "Careca"},
	"cabelo_01": {"nome": "Raspado", "kit": 0.253, "k": "a", "giro": 0.0, "dy": -0.01, "dz": 0.0},
	"cabelo_02": {"nome": "Arrepiado", "kit": 0.309, "k": "a", "giro": 0.0, "dy": 0.05, "dz": -0.02},
	"cabelo_03": {"nome": "Franja de lado", "kit": 0.281, "k": "a", "giro": 0.0, "dy": 0.0, "dz": 0.0},
	"cabelo_04": {"nome": "Cacheado", "kit": 0.312, "k": "a", "giro": 0.0, "dy": 0.015, "dz": 0.0},
	"cabelo_05": {"nome": "Topete", "kit": 0.287, "k": "a", "giro": 90.0, "dy": 0.02, "dz": 0.0},
	"cabelo_06": {"nome": "Chanel", "kit": 0.254, "k": "a", "giro": 0.0, "dy": 0.0, "dz": 0.0},
	"cabelo_07": {"olho": 0.445, "nome": "Longo solto", "kit": 0.268, "k": "b", "giro": 180.0, "dy": 0.05, "dz": -0.035},
	"cabelo_08": {"nome": "Rabo de cavalo", "kit": 0.285, "k": "b", "giro": -90.0, "dy": 0.02, "dz": 0.0},
	"cabelo_09": {"olho": 0.27, "nome": "Coque", "kit": 0.243, "k": "b", "giro": 180.0, "dy": 0.005, "dz": -0.015},
	"cabelo_10": {"olho": 0.456, "nome": "Trança", "kit": 0.307, "k": "b", "giro": 180.0, "dy": 0.025, "dz": -0.02},
	"cabelo_11": {"olho": 0.445, "nome": "Duas tranças", "kit": 0.24, "k": "b", "giro": 180.0, "dy": 0.005, "dz": -0.015},
	"cabelo_12": {"olho": 0.46, "nome": "Ondulado preso", "kit": 0.297, "k": "b", "giro": 180.0, "dy": 0.005, "dz": -0.015},
}
## Metros no jogo por unidade do kit (personagem de 1,85 m). Cada kit veio de uma imagem, com escala própria.
const KIT_ESC := {"a": 0.95, "b": 1.26}
## Altura dos olhos do personagem (fração da altura): os cabelos do kit "b" vêm com uma cabeça de manequim
## dentro; ela fica escondida dentro da cabeça do personagem, com os olhos no mesmo lugar ("olho" = altura dos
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
		var tex_path := "%stripo/peles/%s_%s.jpg" % [Tripo.RAIZ, sx["arquivo"], d["pele"]]
		var m := mi.material_override as StandardMaterial3D
		if m != null and ResourceLoader.exists(tex_path):
			m.albedo_texture = load(tex_path)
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
	var obj: Node3D = load(Tripo.RAIZ + "tripo/" + cab + ".glb").instantiate()
	h.add_child(obj)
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
		base_y = parent.global_position.y + alto * float(sx.get("olhos", OLHOS)) * parent.global_transform.basis.get_scale().y - float(c["olho"]) * alt_peca
	var desejado := Transform3D(Basis(Vector3.UP, giro), Vector3(centro.x, base_y + float(c["dy"]) * k, centro.z) + frente * (FRENTE_CABECA + float(c["dz"]) + float(sx.get("frente_" + String(c["k"]), 0.0))) * k)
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
	var anexo := BoneAttachment3D.new()
	anexo.bone_name = "mixamorig_Head"
	skel.add_child(anexo)
	anexo.add_child(h)
	h.transform = glob_osso.affine_inverse() * desejado


static func _altura_peca(obj: Node3D) -> float:
	var mi := _malha(obj)
	return mi.get_aabb().size.y if mi != null else 1.0
