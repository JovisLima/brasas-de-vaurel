## Criatura das regiões de fora que dá para domar: montarias (Brasalisco, Corcel-Raiz, Cascudo, Draco) e
## companheiros (Cogumelo-Lanterna, Casquinha, Fiapo). Selvagem, passeia perto de casa. Domada, segue o
## dono; as montarias também podem ser montadas ("vel": quanto correm). Onde o cavaleiro senta: "sela" é a altura
## do quadril dele (uns 10 cm acima do couro, senão ele afunda), "sela_z" quanto vai para a frente do meio do
## bicho e "pernas" onde o pé fica a partir da coxa (para fora, para baixo, para a frente). "rolo" é a carga amarrada
## atrás da sela, em que a capa esbarra: altura e distância para trás a partir do quadril, meia largura e raio. Conferir com
## tests/fotos_sela.tscn, que mede quanto o corpo entra no bicho. "bolsa" é quantos quadradinhos de material ela leva
## (quanto mais rápida, menos leva) e "nivel" o nível na temporada em que o dono passa a montar e a usar a bolsa.
## Quem simula é o anfitrião (ou o jogo solo); o convidado só recebe posição, giro, dono e se está montado.
extends Node3D

const Util = preload("res://scripts/util.gd")
const Modelos = preload("res://scripts/modelos.gd")
const InimigoTripo = preload("res://scripts/inimigo_tripo.gd")
const Corpo = preload("res://scripts/corpo.gd")
const Bichos = preload("res://scripts/vfx_mundo/bichos.gd")

const ESPECIES := {
	"brasalisco": {
		"nome": "Brasalisco", "montaria": true,
		"modelo": ["YellowDragon", "YellowDragon", 1.5, 1.65, Color(1.0, 1.0, 1.0)],
		"custo": {"sal": 4, "brasa": 2}, "nivel": 5, "bolsa": 6, "sela": 1.13, "sela_z": 0.3, "pernas": Vector3(0.36, 0.44, 0.1), "rolo": Vector4(-0.18, 0.28, 0.24, 0.1), "vel": 1.5,
		"desc": "Lagarto-de-brasa com o rabo em chama. Montado ({montar}), você corre bem mais rápido pelas trilhas.",
	},
	"cogumelo": {
		"nome": "Cogumelo-Lanterna", "montaria": false,
		"modelo": ["Mushroom", "Mushroom", 1.1, 2.2, Color(1.0, 1.0, 1.0)],
		"custo": {"madeira": 4, "sal": 2},
		"desc": "Companheiro que segue você, ilumina a noite e cura 0,5 de vida por segundo quando está por perto.",
	},
	"corcel": {
		"nome": "Corcel-Raiz", "montaria": true,
		"custo": {"escama": 4, "madeira": 12}, "nivel": 7, "bolsa": 8, "sela": 1.66, "sela_z": 0.1, "pernas": Vector3(0.3, 0.48, 0.12), "rolo": Vector4(-0.04, 0.36, 0.24, 0.12), "vel": 1.65,
		"desc": "Cavalo de raízes trançadas que já veio com sela, sabe-se lá de quem. Montado ({montar}), é dos mais rápidos em terra firme.",
		"de_chefe": "A escama de geada vem do Carapaçu, o colosso que sobe na noite 4.",
	},
	"tartaruga": {
		"nome": "Cascudo", "montaria": true,
		"custo": {"madeira": 6, "sal": 3}, "nivel": 3, "bolsa": 12, "sela": 1.42, "sela_z": -0.05, "pernas": Vector3(0.5, 0.46, 0.08), "rolo": Vector4(-0.12, 0.4, 0.33, 0.12), "vel": 1.3, "casco": 0.6,
		"desc": "Tartaruga de carga, calma e teimosa. Montado ({montar}), você anda mais devagar que nas outras montarias, mas o casco segura 40% do dano e nenhuma outra leva tanta carga.",
	},
	"draco": {
		"nome": "Draco-das-Chapadas", "montaria": true,
		"custo": {"fio": 4, "brasa": 12}, "nivel": 10, "bolsa": 4, "sela": 1.31, "sela_z": 0.2, "pernas": Vector3(0.2, 0.4, 0.2), "vel": 1.8,
		"desc": "Dragãozinho de asas curtas que mora nas regiões mais bravas. Não voa, mas ninguém corre como ele. Caro de agradar.",
		"de_chefe": "O fio de brasa vem do Tecelão, o colosso que sobe na noite 8.",
	},
	# a montaria do mascote (mascotes.MONTARIA): não vive no mapa, só vem da prova final dele. Vai voando baixo ("voa" no
	# modelo dela), então a "sela" já conta a altura do voo
	"silencinho": {
		"nome": "Silencinho", "montaria": true,
		"custo": {}, "nivel": 5, "bolsa": 8, "sela": 1.98, "sela_z": 0.3, "pernas": Vector3(0.34, 0.44, 0.12), "vel": 1.8, "voo": true,
		"desc": "O seu dragão de sombra, agora do tamanho de levar você. Montado ({montar}), ele voa rente ao chão, tão rápido quanto o Draco e com bolsa maior.",
		"de_pet": "Junte 10 essências do Silencinho e vença a prova final: O Silêncio na forma mais forte, no Sino Rachado ou acima, sem deixar o Sino quebrar.",
	},
	"eremita": {
		"nome": "Casquinha", "montaria": false,
		"custo": {"sal": 3, "pedra": 4},
		"desc": "Caranguejo-ermitão curioso. Segue você e, de tempos em tempos, desenterra um pouco de sal, pedra ou brasa. Também fareja peixe: mostra o ponto de pesca mais perto, e com ela o peixe morde antes e foge menos.",
	},
	"fiapo": {
		"nome": "Fiapo", "montaria": false,
		"custo": {"sal": 4, "brasa": 3},
		"desc": "Um espírito da névoa, meio raposa, meio serpente, de galhada clara. Voa atrás de você, ilumina a noite e distrai os monstros por perto, que ficam lentos. O que cai no chão perto de você, ele recolhe.",
	},
}
const CURA_COGUMELO := 0.5
## Na água, boia com estes metros do corpo de molho.
const CALADO := 0.35
## Fiapo: altura do voo em metros, andando e parado.
const VOO_ANDANDO := 0.85
const VOO_PARADO := 0.55
## Casquinha: a cada tantos segundos andando com o dono, desenterra uma destas coisas.
const CAVAR_TEMPO := 40.0
const CAVAR_ACHADOS := ["pedra", "sal", "pedra", "brasa"]
## Fiapo: a cada tantos segundos, os monstros a esta distância ficam lentos.
const FIAPO_TEMPO := 5.0
const FIAPO_RAIO := 6.0
## Fiapo recolhendo o que caiu (drops.gd): a que distância ele pega e a que velocidade vai.
const FIAPO_PEGA := 1.0
const FIAPO_VEL := 11.0
const PASSEIO := 1.6
const SEGUIR := 9.0
## Seguindo o dono: começa a andar quando ele se afasta de COMECA e só para em PARA (com um limite só, piscava entre
## andar e parar). A velocidade cresce com a distância, então ele acompanha no ritmo do dono e freia ao chegar.
const SEGUIR_COMECA := 3.0
const SEGUIR_PARA := 2.1
const SEGUIR_FORCA := 3.2
const SEGUIR_ACEL := 22.0

var main
var especie := "brasalisco"
var casa := Vector3.ZERO
## 0 = selvagem; senão, o id do jogador dono (1 = anfitrião ou solo).
var dono := 0
var montado := false
## Jogador que está tentando domar este bicho agora (0 = ninguém; ver doma.gd) e quantas tentativas já houve.
var domando := 0
var domando_n := 0
var domando_t := 0.0
## Quem já deu petisco a este bicho (id → true): cair e tentar de novo não gasta outro.
var petiscos := {}
var _corcoveia := false
var _quem_corcoveia: Node3D
## Para notar que alguém acabou de montar (vale também no convidado) e quanto o cavaleiro anda de verdade.
var _estava_montado := false
var _vel_cavaleiro := 0.0
var _chao_cavaleiro := Vector3.INF
## Logo ao montar, o cavaleiro pode levar um empurrão (subiu encostado numa pedra ou árvore). Nesse instante o
## movimento não conta, senão a empinada do Corcel era cortada no primeiro quadro.
const ASSENTA := 0.35
var _assenta := 0.0
var hit_radius := 0.9
var visual: Node3D
var modelo: Node3D
var luz: OmniLight3D
var _alvo := Vector3.ZERO
var _espera := 0.0
var _tempo := 0.0
var _andando := false
var _seguindo := false
var _vel_segue := 0.0
var _sobe := 0.0
var _curva := 0.0
var _giro_ant := 0.0
var _poder_cd := CAVAR_TEMPO
var _de_viagem := ""
var _busca = null  # o drop que o Fiapo está indo pegar
var _busca_t := 0.0


func _ready() -> void:
	add_to_group("bichos")
	visual = Node3D.new()
	add_child(visual)
	if InimigoTripo.tem(especie):
		# modelo do Tripo animado por código (anda em quatro patas / aos pulinhos)
		modelo = InimigoTripo.criar(visual, especie, 1.0, 0.3)
	else:
		var md: Array = ESPECIES[especie]["modelo"]
		modelo = Modelos.monstro(visual, md[0], md[1], float(md[2]), float(md[3]), md[4])
	if especie == "cogumelo" or especie == "fiapo":
		luz = OmniLight3D.new()
		luz.light_color = Color(0.55, 0.85, 1.0)
		luz.omni_range = 5.0
		luz.light_energy = 0.0
		luz.position = Vector3(0, 1.0, 0)
		add_child(luz)
	_alvo = casa


func nome() -> String:
	return ESPECIES[especie]["nome"]


func e_montaria() -> bool:
	return bool(ESPECIES[especie]["montaria"])


func selvagem() -> bool:
	return dono == 0


## Quem está em cima (ou de quem é, se ninguém montou): o dono ou quem está tentando domar.
func cavaleiro() -> int:
	return domando if domando != 0 else dono


func _process(delta: float) -> void:
	if main == null:
		return
	_tempo += delta
	if _corcoveia and domando == 0:
		_parar_de_corcovear()
	if luz != null:
		luz.light_energy = lerpf(luz.light_energy, 1.4 if main.is_night and not selvagem() else 0.0, clampf(delta * 2.0, 0.0, 1.0))
	if especie == "cogumelo" and not modelo is InimigoTripo:
		# o cogumelo anda aos pulinhos (o do Tripo pula sozinho)
		visual.position.y = absf(sin(_tempo * 7.0)) * 0.18 if _andando else 0.0
	if especie == "fiapo":
		_planar(delta)
	if not selvagem() and _levar_carga(delta):
		return
	if Rede.cliente():
		_processo_convidado(delta)
		return
	if domando != 0:
		var q = main.jogador_por_peer(domando)
		domando_t += delta
		if q == null or q.dead or domando_t > main.montarias.DOMA_LIMITE:
			main.montarias.fim_da_doma(q, domando_n, false, self)
		else:
			_levar(q, delta)
		return
	if selvagem():
		_sem_cavaleiro()
		_passear(delta)
		return
	var p = main.jogador_por_peer(dono)
	if p == null or not is_instance_valid(p):
		if e_montaria():
			main.montarias.recolher(self)
		else:
			main.montarias.soltar(self, false)
		return
	if montado:
		if p.dead:
			main.montarias.desmontar(p)
		else:
			_levar(p, delta)
		return
	_sem_cavaleiro()
	if not (especie == "fiapo" and _recolher(p, delta)):
		_seguir(p, delta)
	if especie == "cogumelo" and not p.dead and Util.flat_dist(global_position, p.global_position) < 6.0:
		if p.receber_cura(CURA_COGUMELO * delta):
			p.na_area("cogumelo", CURA_COGUMELO)
	if especie == "eremita" or especie == "fiapo":
		_poder(p, delta)


## Com o cavaleiro em cima: fica sob ele, respira parado e trota ou corre na velocidade em que ele anda.
## O Corcel-Raiz empina quando montam nele, e o cavaleiro inclina junto.
func _levar(p, delta: float) -> void:
	global_position = p.global_position
	visual.rotation.y = p.visual.rotation.y
	if _chao_cavaleiro != Vector3.INF and delta > 0.0:
		var v := Util.flat_dist(global_position, _chao_cavaleiro) / delta
		if v < 40.0:
			_vel_cavaleiro = lerpf(_vel_cavaleiro, v, clampf(delta * 10.0, 0.0, 1.0))
	_chao_cavaleiro = global_position
	_assenta = _assenta + delta if _estava_montado else 0.0
	if _assenta < ASSENTA:
		_vel_cavaleiro = 0.0
	_andando = _vel_cavaleiro > 0.5
	# quem voa não para no ar em pé: com cavaleiro, fica deitado no voo, batendo as asas mais devagar (ritmo)
	Modelos.tocar_monstro(modelo, "andar" if _andando or ESPECIES[especie].get("voo", false) else "parado")
	if modelo == null:
		return
	if modelo.has_method("ritmo"):
		modelo.ritmo(_vel_cavaleiro / 4.0)
	if modelo is InimigoTripo:
		modelo.com_cavaleiro(true)
	if domando != 0:
		_estava_montado = true
		_corcovear(p)
		return
	if not modelo is InimigoTripo:
		return
	if not _estava_montado:
		_estava_montado = true
		if not _andando:
			modelo.especial("empinar")
	var lugar := lugar_na_sela(modelo, especie)
	_sentar(p, lugar.origin, lugar.basis.get_euler())


func _sem_cavaleiro() -> void:
	if not _estava_montado:
		return
	_estava_montado = false
	if modelo is InimigoTripo:
		modelo.com_cavaleiro(false)


## Onde fica o quadril do cavaleiro e quanto o lombo está inclinado agora, no espaço do modelo.
static func lugar_na_sela(m: InimigoTripo, esp: String) -> Transform3D:
	var info: Dictionary = ESPECIES[esp]
	var ponto := Vector3(0, float(info["sela"]), -float(info.get("sela_z", 0.0)))
	var saiu := m.assento(ponto)
	return Transform3D(saiu.basis, ponto + saiu.origin)


## Põe o quadril do cavaleiro em `quadril` (no espaço do bicho virado para a frente) e inclina o corpo `giro`
## em volta dele. Subindo na sela ou descendo dela, fica no meio do caminho (alto_sela).
func _sentar(p, quadril: Vector3, giro: Vector3) -> void:
	p.levado = true
	var alto: float = p.altura_montado()
	var k := clampf(p.alto_sela / alto, 0.0, 1.0) if alto > 0.01 else 1.0
	var em_pe := Vector3(0, Corpo.QUADRIL_MONTADO if p.corpo != null else 0.0, 0)
	p.visual.rotation.x = giro.x * k
	p.visual.rotation.z = giro.z * k
	p.visual.position = Basis(Vector3.UP, p.visual.rotation.y) * em_pe.lerp(quadril, k) - p.visual.basis * em_pe


## Sendo domado: pula, joga a garupa e empina, com o cavaleiro grudado na sela. Quem doma vê o balanço do
## minigame; os outros jogadores veem um corcoveio parecido (nada disso vai pela rede).
func _corcovear(p) -> void:
	_corcoveia = true
	_quem_corcoveia = p
	var meu: bool = p == main.player
	var alto: float = main.doma.altura_empinada() if meu else maxf(0.0, sin(_tempo * 1.7) - 0.75) * 4.0
	var tomba: float = main.doma.equilibrio if meu else sin(_tempo * 2.3) * 0.6
	var pulo := absf(sin(_tempo * 6.5)) * (1.0 - alto)
	var arfa := sin(_tempo * 13.0) * 0.13 * (1.0 - alto) + alto * 0.6
	visual.position.y = pulo * 0.28
	visual.rotation.x = arfa
	visual.rotation.z = -tomba * 0.16
	var lugar := lugar_na_sela(modelo, especie)
	var inclina := Basis.from_euler(Vector3(visual.rotation.x, 0, visual.rotation.z))
	_sentar(p, Vector3(0, visual.position.y, 0) + inclina * lugar.origin, Vector3(arfa * 0.7, 0, -tomba * 0.55))


func _parar_de_corcovear() -> void:
	_corcoveia = false
	visual.position.y = 0.0
	visual.rotation.x = 0.0
	visual.rotation.z = 0.0
	if is_instance_valid(_quem_corcoveia):
		var v: Node3D = _quem_corcoveia.visual
		v.rotation.x = 0.0
		v.rotation.z = 0.0
		v.position = Vector3(0, _quem_corcoveia.alto_sela, 0)
	_quem_corcoveia = null


## Levando carga ao Baú da Vila (pets.gd): corre para lá, some e volta ao lado do dono. Igual em todas as telas.
func _levar_carga(delta: float) -> bool:
	var agora: String = main.pets.estado(dono, "bicho") if not e_montaria() else ""
	var antes := _de_viagem
	_de_viagem = agora
	if agora == "parte":
		var bau: Vector3 = main.bau_vila.global_position
		var d := Util.flat_dist(bau, global_position)
		if d > 1.5:
			_ir(global_position.lerp(Vector3(bau.x, global_position.y, bau.z), minf(1.0, 6.0 / d)), SEGUIR, delta)
			Modelos.tocar_monstro(modelo, "andar")
		return true
	if agora == "fora" and antes != "fora":
		visible = false
		Bichos.montaria_vai(main, global_position, especie, 0.8)
	elif agora == "" and antes != "":
		visible = true
		var p = main.jogador_por_peer(dono)
		if p != null:
			global_position = p.global_position - p.facing * 2.0
			set_meta("alvo", global_position)
			Bichos.montaria_chega(main, global_position, especie, 0.9)
	return agora == "fora"


## Fiapo: vai buscar o que caiu perto do dono, fora do alcance do ímã dele, e a coisa voa para o dono (só no anfitrião ou
## solo). O que não cabe na bolsa e o que está mais perto de outro jogador ficam onde estão.
func _recolher(p, delta: float) -> bool:
	if p.dead or Util.flat_dist(global_position, p.global_position) > main.pets.RECOLHE + 4.0:
		_busca = null
		return false
	var drops: Dictionary = main.drops.drops
	if _busca == null or not drops.has(_busca) or drops[_busca]["alvo"] != null or not is_instance_valid(drops[_busca]["no"]) \
			or Util.flat_dist(drops[_busca]["no"].global_position, p.global_position) > main.pets.RECOLHE + 2.0:
		_busca = null
		_busca_t -= delta
		if _busca_t <= 0.0:
			_busca = _o_que_caiu(p)
			_busca_t = 0.0 if _busca != null else 0.25
	if _busca == null:
		return false
	var no: Node3D = drops[_busca]["no"]
	if Util.flat_dist(no.global_position, global_position) < FIAPO_PEGA:
		drops[_busca]["alvo"] = p
		_busca = null
		return true
	_ir(Vector3(no.global_position.x, global_position.y, no.global_position.z), FIAPO_VEL, delta)
	Modelos.tocar_monstro(modelo, "andar")
	return true


func _o_que_caiu(p):
	var melhor = null
	var menos := INF
	var outros: Array = get_tree().get_nodes_in_group("players").filter(func(q): return q != p and not q.dead)
	for id in main.drops.drops:
		var d: Dictionary = main.drops.drops[id]
		if d["alvo"] != null or not is_instance_valid(d["no"]):
			continue
		var onde: Vector3 = d["no"].global_position
		var longe := Util.flat_dist(onde, p.global_position)
		if longe > main.pets.RECOLHE or absf(onde.y - p.global_position.y) > 5.0 or (d["tipo"] != "xp" and Game.cabe(p, String(d["tipo"])) <= 0):
			continue
		if outros.any(func(q): return Util.flat_dist(onde, q.global_position) < longe):
			continue
		var meu := Util.flat_dist(onde, global_position)
		if meu < menos:
			menos = meu
			melhor = id
	return melhor


## O jeito de ajudar da Casquinha e do Fiapo (só no anfitrião ou solo).
func _poder(p, delta: float) -> void:
	_poder_cd -= delta
	if _poder_cd > 0.0 or p.dead or Util.flat_dist(global_position, p.global_position) > 7.0:
		return
	if especie == "eremita":
		_poder_cd = CAVAR_TEMPO
		if main.drops != null and not main.masmorra.dentro(global_position):
			main.drops.largar(CAVAR_ACHADOS[randi() % CAVAR_ACHADOS.size()], 1, global_position)
			Bichos.cava(main, global_position, visual.global_basis.z)
			if modelo != null and modelo.has_method("acao"):
				modelo.acao("atacar")
		return
	_poder_cd = FIAPO_TEMPO
	var pegou := false
	for e in get_tree().get_nodes_in_group("enemies"):
		if e.is_colossus or Util.flat_dist(e.global_position, global_position) > FIAPO_RAIO or e.bicho != "":
			continue
		e.lento_left = maxf(e.lento_left, 3.0)
		e.lento_fator = 0.6
		pegou = true
	if pegou:
		Bichos.fiapo(main, global_position, FIAPO_RAIO)


func _ir(destino: Vector3, vel: float, delta: float) -> bool:
	var para := destino - global_position
	para.y = 0.0
	if para.length() < 0.3:
		_andando = false
		return true
	var passo := para.normalized() * minf(vel * delta, para.length())
	global_position += passo
	var chao := destino.y
	if main != null and main.masmorra.dentro(global_position):
		# lá embaixo não tem relevo: vale o piso, e não a altura do dono, que pula
		var piso := Util.piso(self, global_position, destino.y + 1.3, destino.y - 8.0)
		chao = piso if piso > -INF else destino.y
	elif main != null:
		chao = main.natureza.pisar(global_position, main.altura(global_position), CALADO)
	global_position.y = lerpf(global_position.y, chao, clampf(delta * 6.0, 0.0, 1.0))
	visual.rotation.y = lerp_angle(visual.rotation.y, Util.yaw_for(para.normalized()), clampf(delta * 8.0, 0.0, 1.0))
	_andando = true
	return false


func _passear(delta: float) -> void:
	if _espera > 0.0:
		_espera -= delta
		Modelos.tocar_monstro(modelo, "parado")
		return
	if _ir(_alvo, PASSEIO, delta):
		_espera = randf_range(1.5, 4.0)
		var a := randf() * TAU
		_alvo = casa + Vector3(cos(a), 0, sin(a)) * randf_range(1.0, 6.0)
		if main.plateau_at(_alvo) == null:
			_alvo = casa
	else:
		Modelos.tocar_monstro(modelo, "andar")


## Fiapo voa: sobe quando anda, baixa quando para, tomba para dentro da curva e levanta o focinho ao ganhar altura.
## Só o desenho, igual no anfitrião e no convidado; o lugar dele no chão continua o mesmo.
func _planar(delta: float) -> void:
	if delta <= 0.0:
		return
	var alto := (VOO_ANDANDO if _andando else VOO_PARADO) + 0.09 * sin(_tempo * 1.3) + 0.04 * sin(_tempo * 2.9)
	_sobe = lerpf(_sobe, (alto - visual.position.y) * 2.4, 1.0 - exp(-delta * 4.0))
	visual.position.y += _sobe * delta
	var giro := angle_difference(_giro_ant, visual.rotation.y) / delta
	_giro_ant = visual.rotation.y
	_curva = lerpf(_curva, clampf(giro * 0.2, -0.6, 0.6), 1.0 - exp(-delta * 5.0))
	visual.rotation.z = _curva
	visual.rotation.x = lerpf(visual.rotation.x, clampf(_sobe * 0.5, -0.35, 0.35), 1.0 - exp(-delta * 5.0))


func _seguir(p, delta: float) -> void:
	var d := Util.flat_dist(global_position, p.global_position)
	if d > 30.0:
		# ficou muito para trás: alcança o dono de uma vez
		Bichos.montaria_vai(main, global_position, especie, 0.8)
		global_position = p.global_position - p.facing * 2.0
		Bichos.montaria_chega(main, global_position, especie, 0.9)
		return
	_seguindo = d > (SEGUIR_PARA if _seguindo else SEGUIR_COMECA)
	_vel_segue = move_toward(_vel_segue, clampf((d - SEGUIR_PARA + 0.25) * SEGUIR_FORCA, 0.0, SEGUIR) if _seguindo else 0.0, SEGUIR_ACEL * delta)
	if _seguindo:
		_ir(p.global_position, _vel_segue, delta)
		Modelos.tocar_monstro(modelo, "andar")
	else:
		_andando = false
		Modelos.tocar_monstro(modelo, "parado")


## Convidado: segue a posição que chega na fotografia (montado, fica sob o cavaleiro).
func _processo_convidado(delta: float) -> void:
	if montado:
		var p = main.jogador_por_peer(cavaleiro())
		if p != null and is_instance_valid(p):
			_levar(p, delta)
			return
	_sem_cavaleiro()
	var alvo: Vector3 = get_meta("alvo", global_position)
	var k := clampf(delta * 12.0, 0.0, 1.0)
	_andando = global_position.distance_to(alvo) > 0.05
	global_position = global_position.lerp(alvo, k) if global_position.distance_to(alvo) < 8.0 else alvo
	visual.rotation.y = lerp_angle(visual.rotation.y, float(get_meta("giro", visual.rotation.y)), k)
	Modelos.tocar_monstro(modelo, "andar" if _andando else "parado")
