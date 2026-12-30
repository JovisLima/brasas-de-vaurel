## O primeiro uso de um efeito custa caro: o shader é montado, as malhas são feitas e as texturas vêm do disco (de 20 a 150 ms,
## um engasgo bem na hora do golpe). Aqui cada família nasce uma vez, escondida atrás da tela de carregar, e quando o sino toca
## está tudo pronto. Quem chama é o fim da montagem do mundo (main.gd). `tests/palco_mundo` com custo=1 aquece=1 mostra quem
## ainda demora na primeira vez: efeito novo com shader, malha ou textura só dele ganha uma linha aqui.
extends RefCounted

const M = preload("res://scripts/vfx_malhas.gd")
const K = preload("res://scripts/vfx_cortes.gd")
const Elementos = preload("res://scripts/elementos.gd")
const PortalVfx = preload("res://scripts/portal_vfx.gd")
const OrbeVfx = preload("res://scripts/orbe_vfx.gd")
const Coleta = preload("res://scripts/vfx_mundo/coleta.gd")
const Obra = preload("res://scripts/vfx_mundo/obra.gd")
const Inimigos = preload("res://scripts/vfx_mundo/inimigos.gd")

## Os do mostruário de cada arquivo que não trazem modelo junto; um por shader, malha ou textura que eles usam.
const NOMES := {
	"fx": ["burst_madeira", "burst_agua", "burst_brasa", "burst_premio", "burst_pena", "smoke_rola", "smoke", "faiscas_forte", "anel", "cuspe_fogo", "borda"],
	"agua": ["isca", "apaga", "gelo"],
	"bichos": ["cava", "montaria", "domou", "mascote", "passo_neve"],
	"festa": ["nivel", "missao", "resgate", "levado", "cura", "badalada", "desperta", "marca"],
	"inimigos": ["acertou", "torre_fria", "armadilha", "estrela_bate"],
	"fogo": ["pega", "vagalumes", "pontos_vivos"],
}


## Tudo escondido e parado num nó dentro de `dono`, que some com ele. `andou` recebe quanto já foi (0 a 1) e redesenha a tela de
## carregar; a placa de vídeo prepara o resto nos primeiros quadros do jogo, por isso o nó não pode ir embora antes deles.
static func tudo(dono: Node, pos: Vector3, andou: Callable = Callable()) -> Node3D:
	var no := Node3D.new()
	no.name = "AqueceVfx"
	no.visible = false
	no.process_mode = Node.PROCESS_MODE_DISABLED
	dono.add_child(no)
	no.global_position = pos
	var fila := _fila(no, pos)
	var mundo = Fx.world
	Fx.world = no
	for i in fila.size():
		fila[i].call()
		if andou.is_valid():
			andou.call(float(i + 1) / fila.size())
	Fx.world = mundo
	return no


static func _fila(no: Node3D, pos: Vector3) -> Array[Callable]:
	var pal := Elementos.paleta("terra")
	var x := Vector3(1, 0, 0)
	var fila: Array[Callable] = [
		# as peças dos golpes, das habilidades e dos colossos que as famílias abaixo não usam
		M.fenda.bind(no, pos, pos + x * 3.0, 0.5, pal),
		M.aro.bind(no, pos, 1.0, pal),
		M.crescente.bind(no, pos, x, 2.0, -0.8, 0.8, pal),
		M.coroa.bind(no, pos, 1.0, pal),
		M.bolha.bind(no, pos, 1.0, pal),
		M.poca.bind(no, pos, 1.0, pal),
		K.vaga.bind(no, pos, x, 4.0, 0.6, 2.0, 1.0, pal),
		K.sino.bind(no, pos, 1.5, pal),
		# o que se colhe, o que se ergue, o que se apanha e por onde se passa
		Coleta.batida.bind(no, pos, "nat_pinheiro_neve", "madeira"),
		Coleta.batida.bind(no, pos, "rec_cristal_eco", "pedra"),
		Obra.ergue.bind(no, pos, Vector2.ONE, 3.0),
		Obra.melhora.bind(no, pos, Vector2.ONE, 3.0),
		Obra.badalada.bind(no, pos, 1.95, 4.85),
		Obra.racha_sino.bind(no, pos, 1.95, 4.85),
		Inimigos.marca_queda.bind(no, pos, "estrela", 3.2, 1.8),
		OrbeVfx.criar.bind(no, "xp"),
		PortalVfx.criar.bind(no, {"som": false}),
	]
	for arq in NOMES:
		var caixa: GDScript = load("res://scripts/vfx_mundo/%s.gd" % arq)
		for nome in NOMES[arq]:
			fila.append(caixa.mostra.bind(no, nome, pos))
	return fila
