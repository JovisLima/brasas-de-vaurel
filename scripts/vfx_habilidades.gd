extends RefCounted
## Efeitos das habilidades do jogador, no mesmo estilo dos golpes (vfx_golpes.gd): Especiais e Supremas das lendárias, as
## duas habilidades de cada classe e as passivas das armas. SÓ VISUAL: quem chama é HabArma.visual, que o anfitrião
## repete em cada máquina; dano, cura e proteção ficam em hab_arma.gd, player.gd e baluarte.gd.
##   tocar(main, a)        o efeito `a` = [tipo, pos, raio, cor, duração, extra...]; devolve false se o tipo não é daqui
##   gesto(p, nome, ev)    o corpo fazendo o movimento (avisos da coreografia): a arma acende e a luz se junta antes
## Cada habilidade tem a sua peça principal e nenhuma outra a repete: é assim que se reconhece de longe qual saiu.
##   Corte do Sino proa de fogo · Sino Rachado estrela de rachaduras e pilar · Casco Partilhado cristais que se fecham em
##   cada aliado · Muralha roda de blocos de gelo · Afundar redemoinho · Maré de Lodo onda em roda · Fio Curador fio e
##   hélice · Tear da Vida gaiola de fios · Toque de Coragem sol no chão · Dobre sino gigante · Chuva Morna chuva ·
##   Nascente jorro · Harmonias do Bardo harpa de cordas de luz · Orbe núcleo com três línguas · Eclipse sol preto

const M = preload("res://scripts/vfx_malhas.gd")
const K = preload("res://scripts/vfx_cortes.gd")
const C = preload("res://scripts/vfx_camadas.gd")
const G = preload("res://scripts/vfx_golpes.gd")
const Efeitos = preload("res://scripts/efeitos.gd")
const Elementos = preload("res://scripts/elementos.gd")
const Combos = preload("res://scripts/combos.gd")
const Coreografia = preload("res://scripts/coreografia.gd")
const Util = preload("res://scripts/util.gd")
const Festa = preload("res://scripts/vfx_mundo/festa.gd")
const Fichas = preload("res://scripts/armas/fichas.gd")

const CIMA := Vector3.UP
## Quantos aliados ou inimigos ganham efeito próprio numa habilidade de área.
const ALIADOS := 6
const ALVOS := 8

const OURO := {"nucleo": Color(1.0, 0.96, 0.84), "energia": Color(1.0, 0.66, 0.2), "borda": Color(0.34, 0.16, 0.04), "fumaca": Color(0.5, 0.42, 0.32),
	"acento": Color(1.0, 0.85, 0.5), "queimado": Color(0.09, 0.05, 0.02), "materia": "bronze"}
const CURA := {"nucleo": Color(1.0, 1.0, 0.86), "energia": Color(0.46, 0.92, 0.48), "borda": Color(0.06, 0.26, 0.11), "fumaca": Color(0.7, 0.85, 0.66),
	"acento": Color(1.0, 0.9, 0.5), "queimado": Color(0.04, 0.1, 0.05), "materia": "agua"}
const SAL := {"nucleo": Color(1.0, 1.0, 1.0), "energia": Color(0.74, 0.84, 1.0), "borda": Color(0.17, 0.22, 0.4), "fumaca": Color(0.82, 0.86, 0.94),
	"acento": Color(1.0, 0.95, 0.84), "queimado": Color(0.1, 0.12, 0.2), "materia": "gelo"}
const NEVOA := {"nucleo": Color(0.95, 1.0, 1.0), "energia": Color(0.48, 0.7, 0.95), "borda": Color(0.09, 0.16, 0.3), "fumaca": Color(0.68, 0.76, 0.86),
	"acento": Color(0.76, 0.7, 1.0), "queimado": Color(0.06, 0.09, 0.16), "materia": "agua"}
const VERSO := {"nucleo": Color(1.0, 0.94, 1.0), "energia": Color(0.76, 0.42, 1.0), "borda": Color(0.2, 0.06, 0.32), "fumaca": Color(0.5, 0.42, 0.6),
	"acento": Color(1.0, 0.62, 0.88), "queimado": Color(0.07, 0.03, 0.1), "materia": "sombra"}
const CORDA := {"nucleo": Color(0.96, 0.9, 0.72), "energia": Color(0.68, 0.5, 0.29), "borda": Color(0.17, 0.11, 0.06), "fumaca": Color(0.58, 0.52, 0.42),
	"acento": Color(0.62, 0.86, 0.36), "queimado": Color(0.08, 0.06, 0.04), "materia": "pedra"}
const GIZ := Color(0.93, 0.74, 0.38)
const LENHA := {"materia_a": Color(0.2, 0.12, 0.06), "materia_b": Color(0.72, 0.5, 0.28)}
const ESPUMA := Color(0.84, 0.94, 0.96)

## A arma de cada efeito das lendárias, para a cor ser a dela.
const DA_ARMA := {"corte": "lamina_sino", "explosao": "lamina_sino", "escudo": "tenaz_carapacu", "muralha": "tenaz_carapacu", "afundar": "malho_lodo",
	"mare_lodo": "malho_lodo", "respingo": "malho_lodo", "fio_curador": "fuso_cinza", "tear": "fuso_cinza", "fio": "fuso_cinza", "coragem": "badalo_arauto",
	"dobre": "badalo_arauto", "badalada": "badalo_arauto", "chuva": "maca_fonte", "onda_sal": "lanca_mare", "critico": "lamina_sino", "chama": "lamina_sino",
	"gelo": "tenaz_carapacu", "sal": "lanca_sal", "estilhacos": "lanca_sal", "chama_profana": "cetro_brasa_negra",
	"transborda": "montante_caldeira", "casca_pedra": "punhos_rocha", "ceifa": "foice_nevoa", "colheita": "foice_nevoa",
	"peso_mare": "ancora_mare", "arrastao": "ancora_mare", "mare_funda": "ancora_mare", "mare_quebra": "ancora_mare",
	"eco": "presas_eco", "passo_eco": "presas_eco", "passo_eco_volta": "presas_eco", "coro_trovoes": "presas_eco",
	"vigilia": "arco_sentinela", "flecha_sentinela": "arco_sentinela", "flecha_estoura": "arco_sentinela", "chuva_vigilia": "arco_sentinela",
	"primeira_flecha": "arco_caca", "fornalha": "marreta_fornalha", "ricochete": "funda_batedor", "sal_que_cura": "cetro_sal", "ressonancia": "maca_sino", "estacas": "machado_gancho", "nota_viva": "harpa_bardo"}

## Habilidades em que a arma corta o ar: ganham a meia-lua dela.
const CORTAM := ["corte_do_sino", "sino_rachado", "muralha_carapaca", "afundar", "mare_de_lodo", "dobre_do_arauto", "onda_de_choque", "passo_do_eco"]
## Gestos de mão ou voz: a luz se junta no peito, não na arma.
const DE_MAO := {"pele_de_bigorna": "fogo", "circulo_de_sal": "sal", "socorro_da_mare": "sal", "badalada": "ouro", "dobre_protetor": "ouro", "cancao": "verso", "refrao": "verso",
	"acorde_c": "ouro", "acorde_d": "cura", "acorde_e": "verso"}

## Os dois gestos do Mago têm desenho próprio, na ponta do cajado (vfx_mago.gd).
const DO_MAGO := ["roda_dos_elementos", "conjuncao"]


# ---------------------------------------------------------------- o corpo fazendo o gesto

static func gesto(p, nome: String, ev: Array) -> void:
	if not C.ok(p.main) or p.corpo == null or not G.visivel():
		return
	if nome in DO_MAGO:
		load("res://scripts/vfx_mago.gd").gesto(p, nome, ev)
		return
	var da_arma: bool = nome in Combos.LENDARIAS.get(p.weapon_id, [])
	match String(ev[1]):
		"comeca":
			var acerto := float(p.corpo.feito(nome)["acerto"])
			if da_arma:
				_acende_arma(p, acerto)
			elif DE_MAO.has(nome):
				K.junta(p, Vector3(0, 1.15, 0) + p.facing * 0.45, 0.9, acerto * 0.95, _pal(DE_MAO[nome]), {"qtd": 12})
		"corte":
			if nome in CORTAM and String(p.weapon_id) != "maos":
				var g := G.Golpe.new(p, nome, G.paleta(String(p.weapon_id)) if da_arma else _pal("fogo"))
				var op: Dictionary = (G.visual(g.arma).get("corte", {}) as Dictionary).duplicate()
				op.merge({"some": 0.42, "ritmo": g.ritmo()}, true)
				K.do_golpe(g.raiz, g.base, nome, g.comprimento(), maxf(g.alcance, 2.6), g.pal, op)


static func _acende_arma(p, acerto: float) -> void:
	var no_arco: bool = p.corpo.tipo == "arco"
	var punho: Node3D = p.corpo.punho_esq if no_arco else p.corpo.punho
	if punho == null or not punho.is_inside_tree():
		return
	var pal := G.paleta(String(p.weapon_id))
	var ponta := Vector3(0.3, 0, 0) if no_arco else Vector3(0, float(p.corpo.comprimento) * 0.9, 0)
	K.junta(punho, ponta, 1.15, maxf(0.18, acerto * 0.85), pal, {"qtd": 20})
	var luz := K.acesa(punho, pal, {"brilho": 1.8})
	if luz == null:
		return
	var tw := luz.create_tween()
	tw.tween_method(luz.forca, 0.0, 1.0, maxf(0.1, acerto * 0.9)).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tw.tween_interval(0.18)
	tw.tween_callback(luz.apagar.bind(0.3))


# ---------------------------------------------------------------- entrada

static func tocar(main, a: Array) -> bool:
	var tipo := String(a[0])
	if not RECEITAS.has(tipo):
		return false
	if C.ok(main) and G.visivel():
		var e := Efeito.new()
		e.main = main
		e.tipo = tipo
		e.pos = a[1]
		e.raio = float(a[2]) if a.size() > 2 else 1.0
		e.cor = a[3] if a.size() > 3 else Color.WHITE
		e.dur = float(a[4]) if a.size() > 4 else 0.0
		e.extra = a.slice(5)
		var d: Vector3 = a[5] if a.size() > 5 and a[5] is Vector3 else Vector3.FORWARD
		d.y = 0.0
		e.rumo = d.normalized() if d.length() > 0.01 else Vector3.FORWARD
		e.pal = G.com_chao(_pal(String(DA_ARMA.get(tipo, RECEITAS[tipo]))), main, e.pos)
		var ficha := Fichas.de(String(DA_ARMA.get(tipo, "")))
		(ficha if ficha != null else load("res://scripts/vfx_habilidades.gd") as GDScript).call("_" + tipo, e)
		_treme(e)
	return true


## A tela treme para quem está perto do efeito.
static func _treme(e: Efeito) -> void:
	var eu = e.main.get("player")
	if TREMOR.has(e.tipo) and is_instance_valid(eu) and eu is Node3D:
		var longe := maxf(0.0, Util.flat_dist((eu as Node3D).global_position, e.pos) - e.raio)
		Fx.shake(float(TREMOR[e.tipo]) * clampf(1.0 - longe / 10.0, 0.0, 1.0))


## tipo do efeito -> paleta (elemento, classe ou "cor": a que veio no efeito).
const RECEITAS := {
	"corte": "", "explosao": "", "escudo": "", "muralha": "", "afundar": "", "mare_lodo": "", "fio_curador": "", "tear": "", "coragem": "", "dobre": "", "chuva": "",
	"onda_choque": "fogo", "pele_bigorna": "fogo", "funda": "pedra", "chuva_pedras": "pedra", "circulo_sal": "sal", "socorro": "agua", "nevoa": "nevoa",
	"salto": "nevoa", "pouso": "nevoa", "badalada_classe": "ouro", "reparo": "ouro", "armar": "corda", "torre": "corda", "cancao": "verso", "refrao": "verso",
	"acorde_c": "ouro", "acorde_d": "cura", "acorde_e": "verso", "harmonia_ataque": "fogo", "harmonia_cura": "cura", "harmonia_defesa": "sal",
	"laco": "corda", "rede": "corda", "brilho_cura": "cura", "milagre": "sal",
	"anel": "ouro", "impacto": "ouro", "critico": "", "chama": "", "tonto": "ouro", "gelo": "", "sal": "", "respingo": "", "fio": "", "onda_sal": "",
	"badalada": "", "cura": "cura", "estilhacos": "", "chama_profana": "", "alvo": "ouro",
	"transborda": "", "casca_pedra": "", "ceifa": "", "colheita": "", "peso_mare": "", "arrastao": "", "mare_funda": "", "mare_quebra": "",
	"eco": "", "passo_eco": "", "passo_eco_volta": "", "coro_trovoes": "", "vigilia": "", "flecha_sentinela": "", "flecha_estoura": "", "chuva_vigilia": "",
	"primeira_flecha": "", "fornalha": "", "ricochete": "", "sal_que_cura": "", "ressonancia": "", "estacas": "", "nota_viva": "",
}


const TREMOR := {"corte": 0.25, "explosao": 0.55, "muralha": 0.35, "afundar": 0.3, "mare_lodo": 0.5, "dobre": 0.5, "coragem": 0.15, "tear": 0.15,
	"onda_choque": 0.4, "chuva_pedras": 0.25, "pouso": 0.35, "badalada_classe": 0.2, "torre": 0.2, "rede": 0.15,
	"arrastao": 0.2, "mare_quebra": 0.55, "passo_eco": 0.25, "coro_trovoes": 0.35, "flecha_estoura": 0.35, "chuva_vigilia": 0.2}


class Efeito extends RefCounted:
	var main
	var tipo := ""
	var pos := Vector3.ZERO
	var raio := 1.0
	var cor := Color.WHITE
	var dur := 0.0
	var rumo := Vector3.FORWARD
	var extra: Array = []
	var pal := {}


static func _pal(nome: String) -> Dictionary:
	match nome:
		"ouro":
			return OURO
		"cura":
			return CURA
		"sal":
			return SAL
		"nevoa":
			return NEVOA
		"verso":
			return VERSO
		"corda":
			return M.na_luz(CORDA)
		"pedra":
			return G.PUNHO
	return Elementos.paleta(nome) if nome in Elementos.ORDEM else G.paleta(nome)


# ---------------------------------------------------------------- lendárias

## O corte risca o chão num instante e, atrás dele, lâminas de fogo rebentam em fila, cada uma maior; três aros de sino
## atravessam o caminho.
static func _corte(e: Efeito) -> void:
	var d := e.rumo
	var lado := CIMA.cross(d)
	var main = e.main
	var pal := e.pal
	var fim := _chao(e, e.pos + d * e.raio)
	K.estocada(main, e.pos + d * 0.6 + CIMA * 0.35, fim + d * 0.5 + CIMA * 0.35, 0.34, pal, {"folhas": 3, "tempo": 0.05, "segura": 0.09, "some": 0.3, "brilho": 1.3})
	M.fenda(main, e.pos + d * 0.5, fim + d * 0.3, 1.25, pal, {"abre": 0.1, "vida": 2.8})
	var n := 6
	for i in n:
		var k := float(i) / (n - 1)
		var q := _chao(e, e.pos + d * lerpf(1.5, e.raio - 0.3, k))
		var h := lerpf(1.3, 2.9, k)
		var at := 0.05 + 0.045 * i
		for s in [-1.0, 1.0]:
			M.petalas(main, q + lado * s * 0.3, h * 0.42, h, pal, {"pontas": "chama", "petalas": 1.0, "boca": 0.55, "curva": 0.9, "sobe": 0.95,
					"pende": lado * s * h * 0.42 + d * h * 0.35, "dura": 0.5, "dupla": false, "atraso": at, "corpo": 0.95})
		if i % 2 == 0:
			K.aro(main, K.de_frente(q + CIMA * 1.0, d), 0.3, 1.5 + 0.35 * i * 0.5, OURO, {"pontas": "onda", "fundo": 0.2, "largura": 0.3, "dupla": 1.0, "some": 0.36, "atraso": at})
	M.faiscas(main, e.pos + d * e.raio * 0.55 + CIMA * 0.6, 2.2, pal, {"qtd": 22, "vida": 0.9, "gravidade": -1.5, "vel": 3.4, "atraso": 0.12})
	M.clarao(main, _chao(e, e.pos + d * e.raio * 0.5), 1.6, pal, M._com(G.CHAO, {"raio2": e.raio * 0.62, "rumo": d, "dura": 0.8, "luz": 2.0}))
	M.impacto(main, fim, 1.35, pal, {"clarao": G.CHAO, "atraso": 0.3, "peso": 0.8, "lajes": false, "cratera": false, "petalas": false, "rumo": d * 0.4})


## O chão racha em estrela, cada ponta cospe fogo, e um pilar sobe de onde a lâmina bateu.
static func _explosao(e: Efeito) -> void:
	var pal := e.pal
	M.impacto(e.main, e.pos, minf(2.6, e.raio * 0.45), pal, {"clarao": M._com(G.CHAO, {"dura": 0.9}), "peso": 1.6, "cratera": {"vida": 3.0}, "lajes": true})
	M.coluna(e.main, e.pos, 0.95, 7.5, pal, {"dura": 0.75, "corpo": 0.85})
	M.petalas(e.main, e.pos, 1.5, 4.2, pal, {"pontas": "chama", "petalas": 1.0, "boca": 0.55, "curva": 1.0, "sobe": 1.0, "dura": 0.7, "corpo": 0.9})
	var n := 9
	for i in n:
		var d := Vector3.FORWARD.rotated(CIMA, TAU * i / n + randf_range(-0.12, 0.12))
		var fim := _chao(e, e.pos + d * e.raio * randf_range(0.88, 1.0))
		M.fenda(e.main, e.pos + d * 0.6, fim, 0.85, pal, {"abre": 0.2, "vida": 2.6})
		var at := 0.17 + 0.012 * i
		M.petalas(e.main, fim, 0.75, 2.0, pal, {"pontas": "chama", "petalas": 1.0, "boca": 0.45, "sobe": 1.0, "curva": 1.1, "dura": 0.6, "dupla": false, "atraso": at, "pende": d * 0.5})
	for i in 2:
		K.aro(e.main, _deitado(e.pos + CIMA * (0.25 + 0.5 * i)), 0.8, e.raio * (1.05 - 0.2 * i), OURO, {"pontas": "onda", "fundo": 0.25, "largura": 0.55, "dupla": 1.0, "atraso": 0.07 * i, "some": 0.5})
	M.faiscas(e.main, e.pos + CIMA * 0.5, e.raio * 0.6, pal, {"qtd": 26, "vel": 7.0, "vida": 1.1, "gravidade": 3.0, "freio": 1.6})
	for q in _inimigos(e, e.raio, ALVOS):
		_fogo_no_corpo(q, G.paleta("lamina_sino"), 3.0)


## Cristais nascem em volta de cada aliado e se fecham por cima dele, como o casco do Carapaçu.
static func _escudo(e: Efeito) -> void:
	K.circulo(e.main, e.pos, e.raio, "casco", e.pal, {"abre": 0.3, "segura": 0.7, "some": 0.5, "traco": 0.035, "enche": 0.12})
	K.aro(e.main, _deitado(e.pos + CIMA * 0.3), 0.6, e.raio, e.pal, {"pontas": "agulha", "largura": 1.0, "some": 0.45})
	for q in _aliados(e, e.raio):
		var o: Vector3 = q.global_position
		var l: Array = []
		var n := 8
		for i in n:
			var d := Vector3.FORWARD.rotated(CIMA, TAU * (i + 0.5) / n)
			l.append({"pos": o + d * 0.98, "altura": 1.75 if i % 2 == 0 else 1.3, "largura": 0.72, "pende": -d * 0.3, "atraso": 0.1 + 0.02 * i})
		M.espinhos(q, l, e.pal, {"forma": "cristal", "vida": 0.95, "some": 0.55, "brilho": 0.7, "esfria": 0.5, "fim": "esfarela", "sombra": false})
		M.poeira(q, o, 0.8, e.pal, {"qtd": 6, "cor": G.PO_SAL, "alfa": 0.4, "tam": 0.5})
		aura(q, "casco", e.pal, 6.0, 0.3)


## Blocos de gelo sobem em roda, da frente para trás, e ficam de pé enquanto a proteção dura.
static func _muralha(e: Efeito) -> void:
	var l: Array = []
	var n := C.n(28)
	for i in n:
		var a := TAU * i / n
		var d := Vector3.FORWARD.rotated(CIMA, a)
		var h := randf_range(2.0, 2.7) + (0.5 if i % 4 == 0 else 0.0)
		l.append({"pos": _chao(e, e.pos + d * e.raio), "altura": h, "largura": 1.75, "pende": d * 0.22 + CIMA.cross(d) * randf_range(-0.12, 0.12), "atraso": 0.16 * absf(wrapf(a, -PI, PI))})
	for i in n:
		var d := Vector3.FORWARD.rotated(CIMA, TAU * (i + 0.5) / n)
		l.append({"pos": _chao(e, e.pos + d * (e.raio + 0.75)), "altura": randf_range(0.8, 1.35), "largura": 0.8, "pende": d * 0.7, "atraso": 0.1 + 0.16 * absf(wrapf(TAU * i / n, -PI, PI))})
	M.espinhos(e.main, l, e.pal, {"forma": "cristal", "vida": maxf(1.0, e.dur), "some": 0.6, "brilho": 0.55, "esfria": 0.8})
	# quem está em volta é chamado para cá: o anel vem de fora para o meio
	K.aro(e.main, _deitado(e.pos + CIMA * 0.35), e.raio + 2.5, 1.2, e.pal, {"pontas": "agulha", "largura": 1.4, "some": 0.55, "dentes": 4.0})
	K.estrela(e.main, Vector3.ZERO, 1.7, e.pal, {"dura": 0.3}).global_position = e.pos + CIMA * 2.2
	M.clarao(e.main, e.pos, e.raio * 0.7, e.pal, M._com(G.CHAO, {"dura": 0.8}))
	M.poeira(e.main, e.pos, e.raio, e.pal, {"qtd": 22, "de": e.raio * 0.85, "anda": 1.4, "cor": G.PO_SAL, "alfa": 0.5, "tam": 1.3})
	for q in _aliados(e, e.raio):
		aura(q, "casco", e.pal, maxf(1.0, e.dur), 0.55)


## O chão vira redemoinho de lama: a beirada quebra e tomba para dentro, e o buraco engole tudo.
static func _afundar(e: Efeito) -> void:
	var r := e.raio
	K.redemoinho(e.main, e.pos, r * 1.05, e.pal, {"abre": 0.2, "segura": 1.5, "some": 0.55, "voltas": 0.85, "cor_luz": (e.pal["energia"] as Color).darkened(0.22)})
	K.aro(e.main, _deitado(e.pos + CIMA * 0.25), r * 1.35, 0.7, e.pal, {"pontas": "onda", "largura": 1.5, "some": 0.5, "segura": 0.15, "corpo": 1.1, "brilho": 0.2, "riscos": Vector2(0.8, 0.5)})
	# a terra em volta do buraco: torrões deitados para o meio
	var l: Array = []
	var n := C.n(15)
	for i in n:
		var d := Vector3.FORWARD.rotated(CIMA, TAU * i / n + randf_range(-0.12, 0.12))
		l.append({"pos": _chao(e, e.pos + d * r * randf_range(0.98, 1.12)), "altura": randf_range(0.6, 1.15), "largura": randf_range(0.55, 0.85), "pende": -d * randf_range(0.5, 0.9), "atraso": randf() * 0.1})
	M.espinhos(e.main, l, e.pal, {"vida": 1.5, "some": 0.55, "brilho": 0.1})
	for i in 7:
		var a := randf() * TAU
		_respinga(e.main, e.pal, _chao(e, e.pos + Vector3(sin(a), 0, cos(a)) * r * randf_range(0.3, 0.8)), 0.55, 0.6, {"atraso": 0.15 + 0.17 * i, "dura": 0.45})
	_respinga(e.main, e.pal, e.pos, 1.3, 1.5, {"dura": 0.5})
	M.estilhacos(e.main, e.pos, r * 0.6, e.pal, {"qtd": 18, "tam": 0.17, "vel": 5.0})


## Uma parede de lama sai em volta, inteira, até o fim do alcance, e deixa o charco borbulhando.
static func _mare_lodo(e: Efeito) -> void:
	var r := e.raio
	var lama := {"corpo": 1.15, "brilho": 0.2, "espuma": 0.0}
	K.mare(e.main, e.pos, 0.8, r, 0.75, 2.0, e.pal, M._com(lama, {"some": 0.55}))
	K.mare(e.main, e.pos, 0.6, r * 0.6, 0.7, 1.1, e.pal, M._com(lama, {"some": 0.45, "atraso": 0.22}))
	_respinga(e.main, e.pal, e.pos, 2.1, 3.2, {"dupla": true, "dura": 0.6})
	M.poca(e.main, e.pos, r * 0.95, e.pal, {"vida": 2.9, "abre": 0.65, "seca": 1.2, "bolhas": 0.85, "calor": 0.0})
	M.estilhacos(e.main, e.pos, r * 0.35, e.pal, {"qtd": 24, "tam": 0.24, "vel": 8.0})
	for i in 8:
		var d := Vector3.FORWARD.rotated(CIMA, TAU * i / 8.0 + 0.3)
		_respinga(e.main, e.pal, _chao(e, e.pos + d * r * randf_range(0.8, 0.98)), 1.0, 1.7, {"atraso": 0.62 + 0.02 * i, "dura": 0.6, "pende": d * 0.6})
	for q in _inimigos(e, r, ALVOS):
		_tontura(q, maxf(0.6, e.dur))


## Um fio sai do fuso até cada aliado, enrola-se nele em hélice e sobe com a cura.
static func _fio_curador(e: Efeito) -> void:
	K.circulo(e.main, e.pos, 2.6, "fio", e.pal, {"partes": 8.0, "abre": 0.2, "segura": 0.5, "some": 0.4, "gira": 0.25})
	var mao := e.pos + CIMA * 1.5
	var fios: Array = []
	for q in _aliados(e, e.raio):
		var ate: Vector3 = q.global_position + CIMA * 0.5
		if ate.distance_to(mao) > 1.6:
			var p: Array = []
			for j in 13:
				var k := j / 12.0
				p.append(mao.lerp(ate, k) - e.pos + CIMA * sin(k * PI) * mao.distance_to(ate) * 0.22)
			fios.append(p)
		# a seda dá volta e meia no corpo, de baixo para cima, e aperta
		K.linhas(q, q.global_position, [K.helice(1.0, 0.6, 1.7, 1.6), K.helice(0.95, 0.55, 1.75, 1.6, PI)], e.pal, {"fita": 1.0, "largo": 0.17, "risca": 0.42, "segura": 0.3, "some": 0.45, "gira": 0.45,
				"afina": 0.45, "fecha": 0.3, "atraso": 0.16, "sobe": 0.2})
		_cura_em(e.main, q, 0.35)
	if not fios.is_empty():
		K.linhas(e.main, e.pos, fios, e.pal, {"largo": 0.06, "risca": 0.18, "segura": 0.4, "some": 0.35, "ondula": 0.12, "afina": 0.05})


## Fios sobem do chão em roda e se amarram no alto; três tramas passam por eles subindo.
static func _tear(e: Efeito) -> void:
	var r := e.raio
	var gaiola := r * 0.62
	var alto := 5.2
	K.circulo(e.main, e.pos, r, "fio", e.pal, {"partes": 12.0, "abre": 0.35, "segura": 1.1, "some": 0.6, "traco": 0.04, "gira": 0.03})
	var urdume: Array = []
	for i in 18:
		var d := Vector3.FORWARD.rotated(CIMA, TAU * i / 18.0)
		var p: Array = []
		for j in 9:
			var k := j / 8.0
			p.append(d * gaiola * (1.0 - pow(k, 2.6) * 0.97) + CIMA * alto * k)
		urdume.append(p)
	K.linhas(e.main, e.pos, urdume, e.pal, {"largo": 0.065, "risca": 0.35, "segura": 0.75, "some": 0.5, "intervalo": 0.012, "gira": 0.02, "afina": 0.03})
	# a trama: faixas de ouro que passam por dentro de um fio e por fora do outro
	for i in 3:
		var volta: Array = []
		for j in 145:
			var a := TAU * j / 144.0
			volta.append(Vector3(sin(a), 0, cos(a)) * (gaiola + 0.16 * sin(a * 9.0)) + CIMA * 0.35)
		K.linhas(e.main, e.pos, [volta], OURO, {"fita": 1.0, "largo": 0.24, "risca": 0.32, "segura": 0.5, "some": 0.4, "sobe": 3.1 - 0.85 * i, "fecha": 0.6 - 0.12 * i, "atraso": 0.18 + 0.14 * i, "afina": 0.0})
	K.estrela(e.main, Vector3.ZERO, 2.0, e.pal, {"dura": 0.6, "abre": 0.3, "atraso": 0.35}).global_position = e.pos + CIMA * alto
	M.clarao(e.main, e.pos, r * 0.6, e.pal, M._com(G.CHAO, {"dura": 1.2, "escurece": 0.6}))
	for q in _aliados(e, r, false):
		# faixas de ouro que fecham em volta do corpo, uma por cima da outra
		for i in 3:
			K.linhas(q, q.global_position, [_roda_de(1.25, 0.35 + 0.55 * i)], OURO, {"fita": 1.0, "largo": 0.2, "risca": 0.16, "segura": 0.55, "some": 0.4, "gira": 0.4 if i % 2 == 0 else -0.4, "fecha": 0.75,
					"afina": 0.0, "atraso": 0.35 + 0.12 * i})
		_cura_em(e.main, q, 0.55, 1.4)


## Um sol se risca no chão e uma coroa de lanças douradas abre em volta de cada aliado.
static func _coragem(e: Efeito) -> void:
	K.circulo(e.main, e.pos, e.raio, "sol", OURO, {"partes": 16.0, "abre": 0.22, "segura": 0.8, "some": 0.5, "pulsa": 1.6})
	K.aro(e.main, _deitado(e.pos + CIMA * 1.0), 0.6, e.raio, OURO, {"pontas": "onda", "fundo": 0.2, "largura": 0.7, "dupla": 1.0, "some": 0.45})
	K.estrela(e.main, Vector3.ZERO, 1.8, OURO, {"dura": 0.35}).global_position = e.pos + CIMA * 2.1
	for q in _aliados(e, e.raio):
		var o: Vector3 = q.global_position
		M.petalas(q, o, 1.15, 1.9, OURO, {"pontas": "agulha", "petalas": 1.0, "boca": 0.62, "curva": 1.1, "sobe": 1.0, "dura": 0.75, "abre": 0.14, "atraso": 0.08, "dupla": false, "corpo": 0.75, "brilho": 0.45, "cor_miolo": OURO["energia"]})
		for i in 2:
			K.linhas(q, o, [_roda_de(0.72, 0.15)], OURO, {"largo": 0.05, "risca": 0.12, "segura": 0.25, "some": 0.35, "sobe": 1.8, "atraso": 0.12 + 0.14 * i, "afina": 0.0})
		aura(q, "coragem", OURO, 8.0, 0.28)


## O sino do Arauto aparece por cima da cabeça e dobra três vezes; cada dobre manda um anel e raios em quem está perto.
static func _dobre(e: Efeito) -> void:
	var alto := 2.7
	var boca := e.pos + CIMA * alto
	K.sino(e.main, boca - (e.main as Node3D).global_position if e.main is Node3D else boca, 3.1, OURO, {"nasce": 0.1, "segura": 1.35, "some": 0.55, "toques": 3, "balanca": 0.34, "corpo": 0.7})
	var raio_pal := M._com(OURO, {"energia": Elementos.paleta("raio")["energia"]})
	var alvos := _inimigos(e, e.raio, ALVOS)
	var main = e.main
	var pos := e.pos
	var r := e.raio
	for i in 3:
		var at := 0.08 + 0.5 * i
		for j in 2:
			K.aro(main, _deitado(pos + CIMA * (0.3 + 0.8 * j)), 0.8, r * (1.0 - 0.12 * j), OURO, {"pontas": "onda", "fundo": 0.2, "largura": 0.75, "dupla": 1.0, "some": 0.5, "abaula": 0.25,
					"atraso": at + 0.05 * j, "forca": 1.0 - 0.2 * i})
		M.clarao(main, pos, r * 0.7, OURO, M._com(G.CHAO, {"atraso": at, "dura": 0.45, "luz": 2.5 if i == 0 else 0.0}))
	var riscos: Array = []
	for q in alvos:
		riscos.append([boca + Vector3(randf_range(-0.8, 0.8), 0.1, randf_range(-0.8, 0.8)), (q as Node3D).global_position + CIMA * 0.8])
	for i in 6:
		var d := Vector3.FORWARD.rotated(CIMA, TAU * i / 6.0 + randf_range(-0.3, 0.3))
		riscos.append([boca + d * 0.8, _chao(e, pos + d * r * randf_range(0.45, 0.9))])
	K.raios(main, riscos, raio_pal, {"dura": 0.28, "largo": 0.12, "galhos": 1, "torto": 0.15, "atraso": 0.08})
	M.poeira(main, pos, r * 0.7, OURO, {"qtd": 18, "atraso": 0.1, "alfa": 0.45})
	for q in alvos:
		_tontura(q, maxf(0.6, e.dur))


## Chove morno só ali dentro: riscos caindo, rodelas no chão e água boa subindo em cada aliado.
static func _chuva(e: Efeito) -> void:
	var dura := maxf(1.0, e.dur)
	K.gotas(e.main, e.pos, e.raio * 0.95, 7.0, e.pal, {"qtd": 64, "dura": dura, "queda": 0.4, "repete": 0.55, "comprida": 1.5, "largo": 0.055})
	K.circulo(e.main, e.pos, e.raio, "onda", e.pal, {"partes": 11.0, "abre": 0.3, "segura": dura * 0.8, "some": 0.5, "enche": 0.24, "traco": 0.05, "gira": 0.01})
	for i in 14:
		var a := randf() * TAU
		var q := _chao(e, e.pos + Vector3(sin(a), 0, cos(a)) * e.raio * 0.92 * sqrt(randf()))
		K.aro(e.main, _deitado(q + CIMA * 0.09), 0.08, randf_range(0.45, 0.85), e.pal, {"pontas": "onda", "fundo": 0.1, "largura": 0.14, "some": 0.45, "atraso": 0.3 + dura * i / 14.0})
	for q in _aliados(e, e.raio):
		_respinga(q, e.pal, q.global_position, 0.9, 0.6, {"atraso": 0.35, "dura": 0.5})
		_cura_em(e.main, q, 0.35, 1.2)


# ---------------------------------------------------------------- classes

## Fundidor: o chão ondula em três rodas de placas quentes, como chapa batida.
static func _onda_choque(e: Efeito) -> void:
	for i in 3:
		var l: Array = []
		var n := C.n(10 + 6 * i)
		for j in n:
			var d := Vector3.FORWARD.rotated(CIMA, TAU * (j + randf_range(-0.2, 0.2)) / n)
			var h := (0.95 + 0.4 * i) * randf_range(0.75, 1.25)
			l.append({"pos": _chao(e, e.pos + d * e.raio * (0.36 + 0.3 * i)), "altura": h, "largura": h * 0.72, "pende": d * 0.85, "atraso": 0.085 * i + randf() * 0.02})
		M.espinhos(e.main, l, e.pal, {"vida": 0.6, "some": 0.35, "brilho": 0.6, "esfria": 0.28})
	M.clarao(e.main, e.pos, e.raio * 1.05, e.pal, G.CHAO)
	M.impacto(e.main, e.pos, 1.5, e.pal, {"clarao": false, "peso": 0.9, "lajes": false, "cratera": {"vida": 2.2}, "petalas": {"pontas": "lasca"}})
	K.aro(e.main, _deitado(e.pos + CIMA * 0.2), 0.5, e.raio, e.pal, {"pontas": "chama", "lambe": 0.6, "largura": 1.0, "some": 0.42, "corre": 2.0})
	_atordoa(e, e.raio, e.dur)


## Fundidor: a pele acende como ferro na forja; o clarão cospe fagulhas de bigorna.
static func _pele_bigorna(e: Efeito) -> void:
	var q = _jogador(e)
	M.faiscas(e.main, e.pos + CIMA * 1.1, 0.8, e.pal, {"qtd": 26, "vel": 6.0, "vida": 0.6, "alto": 0.8})
	K.aro(e.main, _deitado(e.pos + CIMA * 1.05), 0.3, maxf(1.8, e.raio), e.pal, {"pontas": "agulha", "largura": 0.6, "some": 0.32})
	K.estrela(e.main, Vector3.ZERO, 1.5, e.pal, {"dura": 0.28}).global_position = e.pos + CIMA * 1.2
	M.petalas(e.main, e.pos, 0.95, 2.1, e.pal, {"pontas": "chama", "petalas": 1.0, "boca": 0.7, "curva": 1.0, "sobe": 1.0, "dura": 0.6})
	if q != null:
		aura(q, "bigorna", e.pal, maxf(1.0, e.dur), 0.5, {"veios": 2.2, "beira": 1.6})
	if e.raio > 3.0:
		for x in _aliados(e, e.raio):
			if x != q:
				aura(x, "bigorna", e.pal, 6.0, 0.3)


## Batedor: a pedra da funda risca o ar e estilhaça no alvo. extra: [até onde].
static func _funda(e: Efeito) -> void:
	var ate: Vector3 = e.extra[0]
	var voo := maxf(0.05, e.dur)
	var d := (ate - e.pos).normalized()
	K.estocada(e.main, e.pos, ate, 0.17, e.pal, {"folhas": 2, "tempo": voo, "segura": 0.04, "some": 0.3})
	M.projetil(e.main, e.pos, ate, voo, e.pal, {"tam": 0.5, "arco": 0.05, "trilha": false})
	K.aro(e.main, K.de_frente(e.pos + d * 0.6, d), 0.1, 0.75, e.pal, {"pontas": "agulha", "largura": 0.3, "some": 0.2})
	M.petalas(e.main, ate - d * 0.2, 0.6, 1.1, e.pal, {"pontas": "lasca", "petalas": 1.0, "boca": 0.15, "curva": 1.2, "pende": d * 0.9, "dura": 0.32, "dupla": false, "atraso": voo})
	M.estilhacos(e.main, ate, 0.5, e.pal, {"qtd": 10, "tam": 0.15, "vel": 5.0, "dir": d, "atraso": voo})
	K.estrela(e.main, Vector3.ZERO, 1.2, e.pal, {"dura": 0.22, "atraso": voo}).global_position = ate - d * 0.3
	M.poeira(e.main, _chao(e, ate), 0.9, e.pal, {"qtd": 6, "tam": 0.6, "alfa": 0.45, "atraso": voo})


## Batedor: pedras caem do alto em `dur` s, uma em cada alvo e outras em volta. extra: [Array de pontos, para onde ele olha].
static func _chuva_pedras(e: Efeito) -> void:
	var pontos: Array = (e.extra[0] as Array).slice(0, ALVOS) if not e.extra.is_empty() else []
	if e.extra.size() > 1:
		e.rumo = e.extra[1]
	var queda := maxf(0.08, e.dur)
	var certos := pontos.size()
	for i in mini(4, 2 + certos):
		var a := randf() * TAU
		var b: Vector3 = pontos[randi() % certos] if certos > 0 else e.pos + e.rumo * 6.0
		pontos.append(_chao(e, b + Vector3(sin(a), 0, cos(a)) * randf_range(1.2, 2.4)))
	for i in pontos.size():
		var q: Vector3 = pontos[i]
		var at := 0.0 if i < certos else randf_range(0.05, 0.3)
		var de := q + Vector3(randf_range(-0.8, 0.8), 6.5, randf_range(-0.8, 0.8)) - e.rumo * 1.6
		var certo := i < certos
		M.projetil(e.main, de, q + CIMA * 0.1, queda, e.pal, {"tam": 0.85 if certo else 0.6, "atraso": at, "arco": 0.0, "trilha": false, "fica": randf_range(0.8, 1.2)})
		K.estocada(e.main, de, q, 0.24 if certo else 0.16, e.pal, {"folhas": 2, "tempo": queda * 0.9, "segura": 0.02, "some": 0.24, "atraso": at, "brilho": 0.4})
		M.impacto(e.main, q, 1.15 if certo else 0.8, e.pal, {"clarao": M._com(G.CHAO, {"luz": 0.0}), "atraso": at + queda * 0.95, "peso": 0.5, "lajes": false, "cratera": {"vida": 1.4, "brilho": 0.4}, "petalas": {"pontas": "lasca", "dupla": false}, "faiscas": false})


## Curandeira: o sal derramado em roda, com cristais em pé na beira, enquanto dura.
static func _circulo_sal(e: Efeito) -> void:
	var dura := maxf(1.0, e.dur)
	K.circulo(e.main, e.pos, e.raio, "sal", e.pal, {"abre": 0.5, "segura": dura - 0.8, "some": 0.7, "traco": 0.05, "enche": 0.13, "gira": 0.0, "pulsa": 0.6})
	var l: Array = []
	var n := C.n(20)
	for i in n:
		var d := Vector3.FORWARD.rotated(CIMA, TAU * i / n + randf_range(-0.08, 0.08))
		l.append({"pos": _chao(e, e.pos + d * e.raio * randf_range(0.92, 0.98)), "altura": randf_range(0.35, 0.85), "pende": d * 0.35, "atraso": 0.5 * fposmod(float(i) * 3.0 / n, 1.0)})
	M.espinhos(e.main, l, e.pal, {"forma": "cristal", "vida": dura - 0.6, "some": 0.6, "brilho": 0.6, "esfria": 0.5, "sombra": false})
	K.gotas(e.main, e.pos, e.raio * 0.85, 1.6, e.pal, {"sobe": true, "qtd": int(9.0 * dura), "dura": dura - 0.6, "queda": 0.8, "comprida": 0.3, "largo": 0.022})
	M.poeira(e.main, e.pos, e.raio * 0.8, e.pal, {"qtd": 10, "cor": Color(0.9, 0.93, 1.0), "alfa": 0.35, "tam": 0.8, "sobe": 0.4})


## Curandeira: a maré vem mansa até o fim do alcance; onde há um aliado, uma onda fecha nele e sobe em jorro.
static func _socorro(e: Efeito) -> void:
	K.mare(e.main, e.pos, 0.6, e.raio, 0.7, 0.75, e.pal, {"corpo": 0.85, "some": 0.5})
	M.clarao(e.main, e.pos, e.raio * 0.55, e.pal, M._com(G.CHAO, {"dura": 0.8}))
	for q in _aliados(e, e.raio):
		var o: Vector3 = q.global_position
		var at := 0.05 + 0.45 * Vector2(o.x - e.pos.x, o.z - e.pos.z).length() / e.raio
		K.mare(q, o, 2.1, 0.5, 0.34, 0.8, e.pal, {"some": 0.16, "atraso": at})
		M.petalas(q, o, 0.68, 2.0, e.pal, M._com(G.LISO, {"boca": 0.62, "curva": 1.0, "sobe": 1.0, "dura": 0.6, "dupla": false, "cor_miolo": ESPUMA, "atraso": at + 0.3}))
		_cura_em(e.main, q, at + 0.35)


## Andarilho: a névoa veste o corpo e fica para trás a cada passo.
static func _nevoa(e: Efeito) -> void:
	var q = _jogador(e)
	M.poeira(e.main, e.pos, 1.5, e.pal, {"qtd": 10, "cor": e.pal["fumaca"], "alfa": 0.36, "tam": 1.8, "sobe": 0.5, "dura": 1.3, "calor": 0.0})
	_veu(e.main, e.pos, e.pal, 2.0)
	if q == null:
		return
	aura(q, "nevoa", e.pal, maxf(0.5, e.dur), 0.6, {"beira": 1.6})
	var n := Pegadas.new()
	n.name = "PegadasDeNevoa"
	n.q = q
	n.main = e.main
	n.pal = e.pal
	n.resta = maxf(0.5, e.dur)
	e.main.add_child(n)


## Três véus de névoa que saem enrolados do pé até `r` m.
static func _veu(raiz: Node, pos: Vector3, pal: Dictionary, r: float) -> void:
	var l: Array = []
	for i in 3:
		l.append(K.helice(0.35, r, 0.9, 0.85, TAU * i / 3.0, 0.35))
	K.linhas(raiz, pos, l, pal, {"fita": 1.0, "largo": 0.32, "risca": 0.34, "rabo": 0.75, "segura": 0.0, "some": 0.4, "gira": 0.3, "afina": 0.5, "corpo": 0.7, "brilho": 0.3})


## Andarilho: o arranque do salto (nuvem que fica) e, no pouso, a névoa que arrebenta em roda.
static func _salto(e: Efeito) -> void:
	M.poeira(e.main, e.pos, 1.3, e.pal, {"qtd": 14, "cor": e.pal["fumaca"], "alfa": 0.55, "tam": 1.0, "sobe": 1.1})
	K.linhas(e.main, e.pos, [K.helice(0.9, 0.25, 1.8, 1.5), K.helice(0.9, 0.25, 1.8, 1.5, PI)], e.pal, {"largo": 0.11, "risca": 0.22, "rabo": 0.6, "segura": 0.0, "some": 0.2, "gira": 1.2, "afina": 0.4})


static func _pouso(e: Efeito) -> void:
	var r := e.raio
	M.petalas(e.main, e.pos, r * 0.85, 1.1, e.pal, M._com(G.LISO, {"boca": 0.3, "curva": 1.3, "sobe": 0.6, "dura": 0.6, "corpo": 0.7, "brilho": 0.4, "cor_miolo": e.pal["energia"]}))
	for i in 2:
		K.aro(e.main, _deitado(e.pos + CIMA * (0.25 + 0.35 * i)), 0.5, r * (1.0 - 0.25 * i), e.pal, {"pontas": "agulha", "largura": 0.9, "some": 0.4, "atraso": 0.05 * i})
	M.poeira(e.main, e.pos, r * 0.8, e.pal, {"qtd": 18, "cor": e.pal["fumaca"], "alfa": 0.42, "tam": 1.7, "anda": 1.6, "sobe": 0.7, "dura": 1.2, "calor": 0.0})
	M.clarao(e.main, e.pos, r * 0.6, e.pal, G.CHAO)
	_atordoa(e, r, e.dur)


## Sineiro: a badalada corre pelo chão com os sinos riscados na roda e sobe em aros, como o som. extra: [raio e tempo do atordoo].
static func _badalada_classe(e: Efeito) -> void:
	K.circulo(e.main, e.pos, e.raio, "sino", e.pal, {"partes": 9.0, "abre": 0.2, "segura": 0.8, "some": 0.5, "pulsa": 2.4, "gira": 0.04})
	for i in 4:
		K.aro(e.main, _deitado(e.pos + CIMA * (1.1 + 0.35 * i)), 0.25, 1.1 + 0.55 * i, e.pal, {"pontas": "onda", "fundo": 0.15, "largura": 0.22, "dupla": 1.0, "some": 0.4, "atraso": 0.06 * i})
	K.aro(e.main, _deitado(e.pos + CIMA * 0.25), 0.8, e.raio, e.pal, {"pontas": "onda", "fundo": 0.2, "largura": 0.6, "dupla": 1.0, "some": 0.5})
	M.clarao(e.main, e.pos, e.raio * 0.55, e.pal, G.CHAO)
	for q in _aliados(e, e.raio):
		aura(q, "coragem", e.pal, maxf(1.0, e.dur), 0.25)
	if e.extra.size() > 1:
		_atordoa(e, float(e.extra[0]), float(e.extra[1]))


## Sineiro: fios de ouro vão até cada construção e a pedra se junta de novo. extra: [Array de pontos].
static func _reparo(e: Efeito) -> void:
	var pontos: Array = (e.extra[0] as Array).slice(0, ALVOS) if not e.extra.is_empty() else []
	var mao := e.pos + CIMA * 1.7
	var fios: Array = []
	for q: Vector3 in pontos:
		var ate := q + CIMA * 0.6
		var p: Array = []
		for j in 11:
			var k := j / 10.0
			p.append(mao.lerp(ate, k) - e.pos + CIMA * sin(k * PI) * mao.distance_to(ate) * 0.18)
		fios.append(p)
		K.linhas(e.main, q, [_roda_de(2.0, 0.3)], e.pal, {"fita": 1.0, "largo": 0.26, "risca": 0.22, "segura": 0.4, "some": 0.4, "sobe": 2.6, "fecha": 0.35, "gira": 0.3, "atraso": 0.2, "afina": 0.0})
		M.flor(e.main, q, 1.7, e.pal, {"qtd": 9, "altura": 0.9, "vazio": 0.85, "aneis": 1, "centro": false, "pende": -0.4, "atraso": 0.2, "vida": 0.6, "brilho": 0.5})
		M.faiscas(e.main, q + CIMA * 1.0, 1.2, e.pal, {"qtd": 10, "vida": 0.9, "gravidade": -1.5, "vel": 2.0, "atraso": 0.25})
	if not fios.is_empty():
		K.linhas(e.main, e.pos, fios, e.pal, {"largo": 0.06, "risca": 0.22, "segura": 0.4, "some": 0.4, "afina": 0.05})
	K.sino(e.main, _local(e.main, e.pos + CIMA * 2.2), 0.95, e.pal, {"nasce": 0.08, "segura": 0.75, "some": 0.35, "toques": 2, "balanca": 0.5, "corpo": 0.8})
	K.aro(e.main, _deitado(e.pos + CIMA * 0.25), 0.6, minf(e.raio, 5.0), e.pal, {"pontas": "onda", "fundo": 0.2, "largura": 0.5, "some": 0.45})


## Armadilheiro: a armadilha se crava, a terra salta e o aço dá um brilho.
static func _armar(e: Efeito) -> void:
	M.poeira(e.main, e.pos, 1.1, e.pal, {"qtd": 10, "tam": 0.75, "alfa": 0.5})
	M.estilhacos(e.main, e.pos, 0.7, e.pal, {"qtd": 10, "tam": 0.12, "vel": 3.6})
	M.petalas(e.main, e.pos, 0.95, 0.9, G.ACO, {"pontas": "lasca", "petalas": 1.0, "boca": 0.75, "curva": 1.0, "sobe": 1.0, "dura": 0.34, "dupla": false, "corpo": 0.7})
	K.aro(e.main, _deitado(e.pos + CIMA * 0.15), 1.7, 0.6, G.ACO, {"pontas": "lasca", "largura": 0.6, "some": 0.36})
	K.estrela(e.main, Vector3.ZERO, 1.1, G.ACO, {"dura": 0.26, "atraso": 0.1}).global_position = e.pos + CIMA * 0.4


static func _torre(e: Efeito) -> void:
	M.poeira(e.main, e.pos, 1.8, e.pal, {"qtd": 20, "tam": 1.1, "anda": 1.7, "sobe": 1.2})
	M.lajes(e.main, e.pos, 1.7, e.pal, {"brilho": 0.0, "vida": 1.1})
	M.estilhacos(e.main, e.pos + CIMA * 0.6, 0.9, M._com(e.pal, LENHA), {"qtd": 16, "tam": 0.17, "vel": 5.0})
	var cordas: Array = []
	for i in 4:
		var d := Vector3.FORWARD.rotated(CIMA, TAU * (i + 0.5) / 4.0)
		cordas.append([d * 2.1 + CIMA * 0.05, d * 1.5 + CIMA * 1.2, d * 0.9 + CIMA * 2.6])
	K.linhas(e.main, e.pos, cordas, e.pal, {"corda": 1.0, "largo": 0.05, "risca": 0.16, "segura": 0.35, "some": 0.3, "afina": 0.0})
	K.aro(e.main, _deitado(e.pos + CIMA * 0.15), 0.6, 2.4, e.pal, {"pontas": "lasca", "largura": 0.8, "some": 0.35})


## Bardo: a pauta roda no chão com a canção e solta notas; enquanto ele canta ela anda junto.
static func _cancao(e: Efeito) -> void:
	var q = _jogador(e)
	var onde: Node = q if q != null else e.main
	calar(onde)
	var dura := maxf(1.0, e.dur)
	var c := K.circulo(onde, e.pos, e.raio, "pauta", e.pal, {"partes": 14.0, "abre": 0.5, "segura": dura - 1.1, "some": 0.6, "gira": 0.07, "pulsa": 1.1, "enche": 0.1, "traco": 0.03})
	if c != null:
		c.name = "Pauta"
	var n := Notas.new()
	n.name = "NotasDoBardo"
	n.pal = e.pal
	n.resta = dura
	n.main = e.main
	(c if c != null else onde).add_child(n)
	K.aro(e.main, _deitado(e.pos + CIMA * 1.2), 0.3, 2.4, e.pal, {"pontas": "onda", "fundo": 0.2, "largura": 0.4, "dupla": 1.0, "some": 0.45})


static func calar(p: Node) -> void:
	_solta_no(p, "Pauta")


## Bardo: cinco linhas da pauta saem em roda e uma nota acende em cima de cada aliado.
static func _refrao(e: Efeito) -> void:
	for i in 5:
		var volta: Array = []
		for j in 97:
			var a := TAU * j / 96.0
			volta.append(Vector3(sin(a), 0.0, cos(a)) * 0.8 + CIMA * (0.55 + 0.09 * i + 0.045 * sin(a * 15.0 + i * 0.5)))
		K.linhas(e.main, e.pos, [volta], e.pal, {"fita": 1.0, "largo": 0.13, "risca": 0.05, "segura": 0.35, "some": 0.45, "fecha": -(e.raio - 1.0 - 0.42 * i), "gira": 0.12, "atraso": 0.02 * i, "afina": 0.0, "brilho": 0.6})
	M.clarao(e.main, e.pos, e.raio * 0.5, e.pal, G.CHAO)
	K.estrela(e.main, Vector3.ZERO, 1.5, e.pal, {"dura": 0.3}).global_position = e.pos + CIMA * 1.6
	for q in _aliados(e, e.raio):
		for i in 3:
			nota(q, Vector3(sin(i * 2.1), 0, cos(i * 2.1)) * 0.7 + CIMA * 0.9, e.pal, 0.2 + 0.1 * i, 0.34)
		aura(q, "refrao", e.pal, maxf(1.0, e.dur), 0.3)


## Bardo, acorde C: a nota sai da mão, voa com as linhas da pauta atrás e estoura no inimigo. extra: [para onde ele
## olha, onde ela chega, se acertou alguém].
static func _acorde_c(e: Efeito) -> void:
	if e.extra.size() < 3:
		return
	var ate: Vector3 = e.extra[1]
	var de := e.pos + CIMA * 1.35 + e.rumo * 0.75
	var d := (ate - de).normalized()
	var voo := maxf(0.05, e.dur)
	NotaVoa.solta(e.main, de, ate, voo, e.pal, 0.85)
	K.linhas(e.main, de, _pauta(ate - de, 0.7, 5), e.pal, {"largo": 0.03, "risca": voo, "segura": 0.05, "some": 0.3, "afina": 0.1, "intervalo": 0.012})
	K.estrela(e.main, Vector3.ZERO, 0.7, e.pal, {"dura": 0.18}).global_position = de
	if not bool(e.extra[2]):
		return
	K.aro(e.main, K.de_frente(ate - d * 0.35, d), 0.15, 1.25, e.pal, {"pontas": "onda", "fundo": 0.2, "largura": 0.32, "dupla": 1.0, "some": 0.32, "atraso": voo})
	K.estrela(e.main, Vector3.ZERO, 1.1, e.pal, {"dura": 0.22, "atraso": voo}).global_position = ate - d * 0.4
	M.faiscas(e.main, ate - d * 0.3, 0.6, e.pal, {"qtd": 12, "vel": 4.0, "vida": 0.5, "atraso": voo})


## Bardo, acorde D: um anel manso e luz subindo em quem está perto.
static func _acorde_d(e: Efeito) -> void:
	for i in 2:
		K.aro(e.main, _deitado(e.pos + CIMA * (0.2 + 0.55 * i)), 0.4, e.raio * (1.0 - 0.35 * i), e.pal, {"pontas": "onda", "fundo": 0.25, "largura": 0.45, "dupla": 1.0, "some": 0.55, "atraso": 0.09 * i, "corpo": 0.6})
	for i in 3:
		nota(e.main, _local(e.main, e.pos) + Vector3(sin(i * 2.1), 0, cos(i * 2.1)) * 0.75 + CIMA * 1.1, e.pal, 0.06 * i, 0.42)
	for q in _aliados(e, e.raio):
		_cura_em(e.main, q, 0.12, 0.7)


## Bardo, acorde E: a pauta inteira se abre à frente em leque, com uma nota na ponta de cada raio.
static func _acorde_e(e: Efeito) -> void:
	var meio := atan2(e.rumo.x, e.rumo.z)
	var abre := deg_to_rad(58.0)
	for i in 5:
		var arco: Array = []
		for j in 41:
			var a := meio + lerpf(-abre, abre, j / 40.0)
			arco.append(Vector3(sin(a), 0.0, cos(a)) * 0.9 + CIMA * (0.45 + 0.17 * i + 0.05 * sin(j * 0.55 + i * 0.6)))
		K.linhas(e.main, e.pos, [arco], e.pal, {"fita": 1.0, "largo": 0.11, "risca": 0.04, "segura": 0.16, "some": 0.36, "fecha": -(e.raio - 1.1 - 0.22 * i), "atraso": 0.018 * i, "afina": 0.12, "brilho": 0.7})
	for i in 5:
		var a := meio + lerpf(-abre, abre, (i + 0.5) / 5.0)
		var d := Vector3(sin(a), 0.0, cos(a))
		var de := e.pos + d * 0.9 + CIMA * 1.05
		NotaVoa.solta(e.main, de, _chao(e, e.pos + d * (e.raio - 0.2)) + CIMA * 1.0, 0.34, e.pal, 0.62 if i % 2 == 0 else 0.5, 0.02 * absf(i - 2.0))
	M.clarao(e.main, _chao(e, e.pos + e.rumo * e.raio * 0.45), 1.4, e.pal, M._com(G.CHAO, {"raio2": e.raio * 0.5, "rumo": e.rumo, "dura": 0.5}))
	K.estrela(e.main, Vector3.ZERO, 1.0, e.pal, {"dura": 0.22}).global_position = e.pos + CIMA * 1.25 + e.rumo * 0.7


static func _harmonia_ataque(e: Efeito) -> void:
	_harmonia(e, "ataque")


static func _harmonia_cura(e: Efeito) -> void:
	_harmonia(e, "cura")


static func _harmonia_defesa(e: Efeito) -> void:
	_harmonia(e, "defesa")


## Bardo, a Harmonia dos três acordes: uma harpa de luz sobe em volta dele, as cordas de cada uma na curva do instrumento,
## e outra menor em volta de cada aliado, que fica aceso enquanto o bônus dura.
static func _harmonia(e: Efeito, nome: String) -> void:
	K.linhas(e.main, e.pos, _cordas(1.5, 1.4, 3.6, 20), e.pal, {"largo": 0.04, "risca": 0.22, "segura": 0.55, "some": 0.5, "ondula": 0.035, "gira": 0.1, "afina": 0.05, "intervalo": 0.008})
	K.linhas(e.main, e.pos, [_braco(1.5, 1.4, 3.6)], e.pal, {"fita": 1.0, "largo": 0.13, "risca": 0.3, "segura": 0.55, "some": 0.45, "gira": 0.1, "afina": 0.0, "atraso": 0.12})
	K.aro(e.main, _deitado(e.pos + CIMA * 0.25), 0.8, e.raio, e.pal, {"pontas": "onda", "fundo": 0.2, "largura": 0.7, "dupla": 1.0, "some": 0.6})
	K.aro(e.main, _deitado(e.pos + CIMA * 1.5), 0.4, 2.6, e.pal, {"pontas": "agulha", "largura": 0.4, "some": 0.45, "atraso": 0.08})
	M.clarao(e.main, e.pos, e.raio * 0.5, e.pal, M._com(G.CHAO, {"dura": 0.8}))
	K.estrela(e.main, Vector3.ZERO, 1.7, e.pal, {"dura": 0.3}).global_position = e.pos + CIMA * 1.7
	for q in _aliados(e, e.raio):
		var o: Vector3 = q.global_position
		var at := 0.12 + 0.3 * Vector2(o.x - e.pos.x, o.z - e.pos.z).length() / e.raio
		K.linhas(q, o, _cordas(0.75, 0.9, 2.3, 9), e.pal, {"largo": 0.035, "risca": 0.18, "segura": 0.5, "some": 0.45, "ondula": 0.03, "gira": 0.1, "afina": 0.05, "atraso": at})
		K.linhas(q, o, [_braco(0.75, 0.9, 2.3)], e.pal, {"fita": 1.0, "largo": 0.08, "risca": 0.24, "segura": 0.45, "some": 0.45, "gira": 0.1, "afina": 0.0, "atraso": at + 0.08})
		for i in 3:
			nota(q, Vector3(sin(i * 2.1), 0, cos(i * 2.1)) * 0.7 + CIMA * 1.3, e.pal, at + 0.08 * i, 0.4)
		if nome == "cura":
			_cura_em(e.main, q, at)
		else:
			aura(q, "harmonia_" + nome, e.pal, maxf(1.0, e.dur), 0.26)


## Cordas em pé numa roda de raio `r`: cada uma mais alta que a outra, de `baixa` a `alta`, na curva do braço da harpa.
static func _cordas(r: float, baixa: float, alta: float, n: int) -> Array:
	var l: Array = []
	for i in n:
		var a := TAU * i / n
		var pe := Vector3(sin(a), 0.0, cos(a)) * r
		var p: Array = []
		for j in 7:
			p.append(pe + CIMA * (0.05 + _alto(a, baixa, alta) * j / 6.0))
		l.append(p)
	return l


static func _alto(a: float, baixa: float, alta: float) -> float:
	return lerpf(baixa, alta, 0.5 - 0.5 * cos(a)) + 0.12 * (alta - baixa) * sin(a * 2.0)


## O braço da harpa: a linha que passa pelas pontas das cordas.
static func _braco(r: float, baixa: float, alta: float) -> Array:
	var p: Array = []
	for i in 49:
		var a := TAU * i / 48.0
		p.append(Vector3(sin(a) * r, 0.05 + _alto(a, baixa, alta), cos(a) * r))
	return p


## As linhas da pauta ao longo de `v`, ondulando juntas.
static func _pauta(v: Vector3, altura: float, n: int) -> Array:
	var l: Array = []
	for i in n:
		var p: Array = []
		for j in 17:
			var k := j / 16.0
			p.append(v * k + CIMA * (altura * (float(i) / (n - 1) - 0.5) * (1.0 - 0.45 * k) + 0.1 * sin(k * 9.0) * sin(k * PI)))
		l.append(p)
	return l


## Caçador: o laço de corda aperta no chão.
static func _laco(e: Efeito) -> void:
	K.linhas(e.main, e.pos, [_roda_de(1.45, 0.14, 0.05), _roda_de(1.3, 0.5, 0.08), _roda_de(1.38, 0.9, 0.06)], e.pal, {"corda": 1.0, "largo": 0.065, "risca": 0.16, "segura": 0.6, "some": 0.3, "fecha": 0.72,
			"gira": 0.5, "afina": 0.0, "intervalo": 0.05})
	K.aro(e.main, _deitado(e.pos + CIMA * 0.15), 1.9, 0.6, e.pal, {"pontas": "agulha", "largura": 0.7, "some": 0.3, "corpo": 0.7})
	M.poeira(e.main, e.pos, 0.9, e.pal, {"qtd": 9, "tam": 0.55, "alfa": 0.5})
	K.estrela(e.main, Vector3.ZERO, 0.6, M._com(e.pal, {"energia": e.pal["acento"]}), {"dura": 0.2, "atraso": 0.15}).global_position = e.pos + CIMA * 0.3


## Caçador: a rede se abre no ar e cai em cima de todo mundo.
static func _rede(e: Efeito) -> void:
	var r := e.raio
	var l: Array = []
	var n := 14
	for i in n:
		var d := Vector3.FORWARD.rotated(CIMA, TAU * i / n)
		var p: Array = []
		for j in 11:
			var k := j / 10.0
			p.append(_na_rede(e, d, k * r, r))
		l.append(p)
	for i in 5:
		var rr := r * (0.2 + 0.2 * i)
		var p: Array = []
		for j in n * 2 + 1:
			var d := Vector3.FORWARD.rotated(CIMA, TAU * j / (n * 2.0))
			p.append(_na_rede(e, d, rr * (1.0 if j % 2 == 0 else 0.955), r))
		l.append(p)
	K.linhas(e.main, e.pos, l, e.pal, {"corda": 1.0, "largo": 0.055, "risca": 0.2, "segura": 1.5, "some": 0.5, "afina": 0.0, "sobe": -0.35})
	for i in n:
		var d := Vector3.FORWARD.rotated(CIMA, TAU * i / n)
		M.poeira(e.main, _chao(e, e.pos + d * r), 0.5, e.pal, {"qtd": 2, "tam": 0.5, "alfa": 0.5, "atraso": 0.2})
	K.aro(e.main, _deitado(e.pos + CIMA * 0.2), 0.8, r, e.pal, {"pontas": "agulha", "largura": 0.9, "some": 0.4, "corpo": 0.5})
	_atordoa(e, r, e.dur)


# ---------------------------------------------------------------- de qualquer classe

## A queda que não foi: uma concha de luz se abre em volta e fios sobem.
static func _milagre(e: Efeito) -> void:
	var q = _jogador(e)
	var onde: Node = q if q != null else e.main
	M.petalas(onde, e.pos, 1.0, 2.3, e.pal, M._com(G.LISO, {"boca": 0.5, "curva": 1.0, "sobe": 1.0, "dura": 0.8, "corpo": 0.75, "cor_miolo": e.pal["nucleo"]}))
	K.linhas(onde, e.pos, [K.helice(1.15, 0.35, 2.7, 1.1), K.helice(1.15, 0.35, 2.7, 1.1, PI)], OURO, {"fita": 1.0, "largo": 0.2, "risca": 0.4, "rabo": 0.8, "segura": 0.0, "some": 0.45, "gira": 0.5, "afina": 0.5})
	K.aro(e.main, _deitado(e.pos + CIMA * 0.2), 0.4, 3.0, e.pal, {"pontas": "onda", "fundo": 0.2, "largura": 0.7, "dupla": 1.0, "some": 0.5})
	K.estrela(onde, CIMA * 1.4, 1.6, e.pal, {"dura": 0.4})
	if q != null:
		aura(q, "milagre", e.pal, 1.6, 0.5)


# ---------------------------------------------------------------- passivas das armas: pequenas, saem a toda hora

static func _anel(e: Efeito) -> void:
	var pal := C.paleta(e.cor)
	K.aro(e.main, _deitado(e.pos + CIMA * 0.2), 0.3, e.raio, pal, {"pontas": "agulha", "largura": e.raio * 0.35, "some": 0.35})
	M.faiscas(e.main, e.pos + CIMA * 0.5, e.raio * 0.4, pal, {"qtd": 8})


static func _impacto(e: Efeito) -> void:
	var pal := C.paleta(e.cor)
	K.estrela(e.main, Vector3.ZERO, e.raio * 1.1, pal, {"dura": 0.2, "giro": randf()}).global_position = e.pos + CIMA
	M.faiscas(e.main, e.pos + CIMA, 0.5, pal, {"qtd": 8})


static func _critico(e: Efeito) -> void:
	K.estrela(e.main, Vector3.ZERO, 1.7, OURO, {"dura": 0.3, "giro": randf_range(-0.3, 0.3)}).global_position = e.pos + CIMA * 1.2
	K.aro(e.main, _deitado(e.pos + CIMA * 1.1), 0.2, 0.9, OURO, {"pontas": "onda", "fundo": 0.2, "largura": 0.28, "some": 0.22})
	M.faiscas(e.main, e.pos + CIMA * 1.1, 0.6, e.pal, {"qtd": 10, "vel": 5.0})


static func _chama(e: Efeito) -> void:
	_fogo_no_corpo(_perto(e), e.pal, maxf(1.0, e.dur))


static func _chama_profana(e: Efeito) -> void:
	_fogo_no_corpo(_perto(e), e.pal, maxf(1.0, e.dur))


static func _tonto(e: Efeito) -> void:
	_tontura(_perto(e), maxf(0.6, e.dur))


static func _gelo(e: Efeito) -> void:
	var l: Array = []
	for i in 5:
		var d := Vector3.FORWARD.rotated(CIMA, TAU * i / 5.0 + randf() * 0.5)
		l.append({"pos": e.pos + d * 0.55, "altura": randf_range(0.55, 1.0), "largura": 0.3, "pende": d * 0.45, "atraso": 0.015 * i})
	M.espinhos(e.main, l, e.pal, {"forma": "cristal", "vida": clampf(e.dur, 0.6, 1.6), "some": 0.4, "brilho": 0.6, "esfria": 0.4, "sombra": false})
	M.poeira(e.main, e.pos, 0.7, e.pal, {"qtd": 4, "cor": G.PO_SAL, "alfa": 0.4, "tam": 0.5})
	_tontura(_perto(e), maxf(0.6, e.dur))


static func _sal(e: Efeito) -> void:
	M.estilhacos(e.main, e.pos + CIMA * 0.9, 0.35, e.pal, {"qtd": 6, "tam": 0.09, "vel": 3.4, "vida": 0.9})
	K.aro(e.main, _deitado(e.pos + CIMA * 0.12), 0.2, 1.0, e.pal, {"pontas": "agulha", "largura": 0.32, "some": 0.26, "brilho": 0.5})


static func _estilhacos(e: Efeito) -> void:
	M.estilhacos(e.main, e.pos + CIMA * 0.8, 0.5, e.pal, {"qtd": 14, "tam": 0.13, "vel": 6.0, "vida": 1.1})
	K.aro(e.main, _deitado(e.pos + CIMA * 0.15), 0.3, e.raio, e.pal, {"pontas": "agulha", "largura": e.raio * 0.35, "some": 0.32})


## Quem está marcado (Batedor, Caçador, Tenaz) anda com um alvo riscado nos pés, quatro pontas viradas para ele. Fica
## muitos segundos no chão: giz de ouro, sem luz própria, para não passar por fogo à noite.
static func _alvo(e: Efeito) -> void:
	var q = _perto(e)
	if q == null:
		return
	var velho: Node3D = q.get_node_or_null("Alvo")
	if velho != null and K.prolonga(velho, e.dur):
		return  # a Tenaz marca a cada golpe: não risca de novo, só dura mais
	_solta_no(q, "Alvo")
	var c := K.circulo(q, q.global_position, e.raio, "alvo", e.pal, {"partes": 4.0, "abre": 0.18, "segura": maxf(0.2, e.dur - 0.5), "some": 0.3, "gira": 0.12, "pulsa": 0.8, "enche": 0.04, "traco": 0.022,
			"brilho": 0.0, "cor_miolo": GIZ, "cor_luz": GIZ.darkened(0.3)})
	if c != null:
		c.name = "Alvo"
	K.aro(e.main, _deitado(q.global_position + CIMA * 0.15), e.raio * 1.7, e.raio * 0.95, e.pal, {"pontas": "agulha", "largura": 0.16, "some": 0.22, "corpo": 0.6, "brilho": 0.3})


static func _respingo(e: Efeito) -> void:
	_respinga(e.main, e.pal, e.pos, maxf(0.8, e.raio * 0.55), 0.75, {"dura": 0.5})
	M.cratera(e.main, e.pos, e.raio * 0.8, e.pal, {"vida": 1.4, "brilho": 0.2, "abertura": 0.5})
	M.estilhacos(e.main, e.pos, 0.6, e.pal, {"qtd": 7, "tam": 0.11, "vel": 3.6})


## Fuso: o fio que passa de um alvo a outro. extra: [até onde].
static func _fio(e: Efeito) -> void:
	var de := e.pos + CIMA * 1.0
	var ate: Vector3 = (e.extra[0] as Vector3) + CIMA * 1.0
	var p: Array = []
	for j in 11:
		var k := j / 10.0
		p.append((ate - de) * k + CIMA * sin(k * PI) * 0.5)
	K.linhas(e.main, de, [p], e.pal, {"largo": 0.045, "risca": 0.1, "segura": 0.12, "some": 0.25, "ondula": 0.1, "afina": 0.05})
	K.estrela(e.main, Vector3.ZERO, 0.55, e.pal, {"dura": 0.16, "atraso": 0.08}).global_position = ate


static func _onda_sal(e: Efeito) -> void:
	K.vaga(e.main, e.pos + e.rumo * 0.4, e.rumo, e.raio, 0.36, 0.85, 0.75, e.pal, {"some": 0.3})
	M.estilhacos(e.main, e.pos + e.rumo * e.raio * 0.7, 0.4, e.pal, {"qtd": 6, "tam": 0.08, "dir": e.rumo, "atraso": 0.2})


static func _badalada(e: Efeito) -> void:
	for i in 2:
		K.aro(e.main, _deitado(e.pos + CIMA * (0.2 + 0.25 * i)), 0.4, e.raio * (1.0 - 0.18 * i), OURO, {"pontas": "onda", "fundo": 0.2, "largura": 0.4, "dupla": 1.0, "some": 0.42, "atraso": 0.06 * i})


static func _cura(e: Efeito) -> void:
	K.aro(e.main, _deitado(e.pos + CIMA * 0.15), 0.4, e.raio, CURA, {"pontas": "onda", "fundo": 0.3, "largura": 0.7, "some": 0.55})
	for q in _aliados(e, e.raio):
		_cura_em(e.main, q, 0.1)


static func _brilho_cura(e: Efeito) -> void:
	Festa.cura(e.main, _jogador(e))


# ---------------------------------------------------------------- peças

## Fonte de cura no chão (Maça da Fonte): `pequena` é a da passiva. Fica pendurada no nó da fonte e some com ele.
static func fonte(no: Node3D, raio: float, dura: float) -> void:
	if not C.ok(no) or not G.visivel():
		return
	var pal := M._com(G.paleta("maca_fonte"), {"acento": CURA["acento"]})
	var grande := raio > 5.0
	K.circulo(no, no.global_position, raio, "onda", pal, {"partes": 9.0 if grande else 7.0, "abre": 0.4, "segura": maxf(0.2, dura - 1.0), "some": 0.6, "enche": 0.24, "gira": 0.01, "traco": 0.045})
	if grande:
		M.coluna(no, no.global_position, 0.42, 2.7, pal, {"dura": dura, "corpo": 0.8, "brilho": 0.35, "abre": 0.02, "riscos": Vector2(2.0, 0.3)})
		M.petalas(no, no.global_position + CIMA * 2.3, 1.15, 0.55, pal, M._com(G.LISO, {"boca": 0.3, "curva": 0.6, "sobe": 1.0, "dura": dura, "abre": 0.02, "dupla": false, "cor_miolo": ESPUMA}))
		K.mare(no, no.global_position, 0.5, raio * 0.95, 0.8, 1.0, pal, {"some": 0.5})
		M.estilhacos(no, no.global_position, 1.2, pal, {"qtd": 16, "tam": 0.12, "vel": 6.0})
	else:
		pulso(no, raio, pal)


## O jorro da fonte de tempo em tempo: coroa de água, uma onda baixa e gotas de cura.
static func pulso(no: Node3D, raio: float, pal: Dictionary = {}) -> void:
	if not C.ok(no) or not G.visivel():
		return
	if pal.is_empty():
		pal = G.paleta("maca_fonte")
	var o := no.global_position
	var r := clampf(raio * 0.24, 0.6, 1.6)
	M.petalas(no, o, r, r * 0.95, pal, M._com(G.LISO, {"boca": 0.55, "curva": 1.25, "sobe": 0.6, "dura": 0.55, "corpo": 0.9, "dupla": false, "cor_miolo": ESPUMA}))
	K.aro(no, _deitado(o + CIMA * 0.1), 0.3, raio * 0.92, pal, {"pontas": "onda", "fundo": 0.35, "largura": raio * 0.16, "some": 0.8, "corpo": 0.55})
	K.gotas(no, o, raio * 0.8, 1.5, CURA, {"sobe": true, "qtd": 9, "dura": 0.9, "queda": 0.7, "comprida": 0.3, "largo": 0.024})


## Luz no corpo de quem ganhou um efeito que dura: acende forte e fica baixa até o fim. `chave`: um por tipo de efeito.
static func aura(q, chave: String, pal: Dictionary, dura: float, forca: float, op: Dictionary = {}) -> void:
	var no: Node = q.get("visual") if q.get("visual") is Node else q
	if not C.ok(no) or C.baixa():
		return
	var nome := "Aura_" + chave
	var velha := no.get_node_or_null(nome)
	if velha is K.Luz:
		velha.name = nome + "_fim"
		(velha as K.Luz).apagar()
	var l := K.acesa(no, pal, M._com({"junto": true, "veios": 0.35, "beira": 2.4, "brilho": 1.2}, op))
	if l == null:
		return
	l.name = nome
	l.forca(0.0)
	var tw := l.create_tween()
	tw.tween_method(l.forca, 0.0, 1.0, 0.1)
	tw.tween_method(l.forca, 1.0, forca, 0.45)
	tw.tween_interval(maxf(0.05, dura - 0.95))
	tw.tween_method(l.forca, forca, 0.0, 0.4)
	tw.tween_callback(l.apagar)


## Nota de música que sobe e some (local de `pai`).
static func nota(pai: Node, pos: Vector3, pal: Dictionary, atraso: float = 0.0, tam: float = 0.3, op: Dictionary = {}) -> void:
	if not pai is Node3D or not C.ok(pai):
		return
	var cabeca: Array = []
	for j in 9:
		var a := TAU * j / 8.0
		cabeca.append(Vector3(cos(a) * 0.22, sin(a) * 0.15, 0) * tam)
	var haste := [Vector3(0.2, 0.02, 0) * tam, Vector3(0.2, 1.0, 0) * tam, Vector3(0.52, 0.72, 0) * tam, Vector3(0.5, 0.48, 0) * tam]
	var olha := Basis(CIMA, 0.0)
	var cam := pai.get_viewport().get_camera_3d()
	if cam != null:
		olha = cam.global_basis.orthonormalized()
	K.linhas(pai, Transform3D(olha, (pai as Node3D).global_position + pos), [cabeca, haste], pal,
		M._com({"largo": 0.11 * tam, "risca": 0.1, "segura": 0.5, "some": 0.4, "sobe": 0.9, "atraso": atraso, "afina": 0.0}, op))


static func _cura_em(main, q, atraso: float = 0.0, dura: float = 0.8) -> void:
	if q == null or not C.ok(q):
		return
	var o: Vector3 = q.global_position
	K.gotas(q, o, 0.75, 1.5, CURA, {"sobe": true, "qtd": 14, "dura": dura, "queda": 0.55, "comprida": 0.42, "largo": 0.035, "atraso": atraso})
	K.aro(q, _deitado(o + CIMA * 0.1), 0.9, 0.35, CURA, {"pontas": "onda", "fundo": 0.3, "largura": 0.35, "some": 0.5, "atraso": atraso})
	K.estrela(q, CIMA * 1.25, 0.65, CURA, {"dura": 0.35, "atraso": atraso + 0.1})


## Fogo que fica em quem está queimando. Espera o impacto passar para não brigar com o efeito do golpe.
static func _fogo_no_corpo(q, pal: Dictionary, dura: float) -> void:
	if q == null or not C.ok(q):
		return
	_solta_no(q, "FogoNoCorpo")
	# já em chamas (ou enfraquecido) pelo elemento: as labaredas do estado bastam
	if q.has_node("Estado_fogo") or q.has_node("Estado_sombra"):
		return
	var r := clampf(float(q.get("hit_radius")) if q.get("hit_radius") != null else 0.6, 0.5, 2.6)
	var no := M.linguas(q, r * 0.8, r * 2.3, pal, {"tam": 0.4 + r * 0.8, "dura": dura, "atraso": 0.12})
	if no != null:
		no.name = "FogoNoCorpo"
	M.faiscas(q, (q as Node3D).global_position + CIMA * r * 1.4, r * 0.7, pal, {"qtd": 6, "vida": 0.8, "gravidade": -2.2, "vel": 1.8, "atraso": 0.12})


## Tontura: três estrelas correm em roda em cima da cabeça.
static func _tontura(q, dura: float) -> void:
	if q == null or not C.ok(q):
		return
	_solta_no(q, "Tontura")
	var no := Node3D.new()
	no.name = "Tontura"
	(q as Node).add_child(no)
	no.global_position = (q as Node3D).global_position + CIMA * _cabeca(q)
	var r := clampf(_cabeca(q) * 0.19, 0.34, 1.6)
	var rastros: Array = []
	for i in 3:
		var a := TAU * i / 3.0
		K.estrela(no, Vector3(sin(a), 0, cos(a)) * r, r * 0.44, OURO, {"dura": dura, "abre": 0.12, "giro": randf() * 0.6, "cheia": true})
		var p: Array = []
		for j in 10:
			var b := a - 1.45 * (1.0 - j / 9.0)
			p.append(Vector3(sin(b), 0, cos(b)) * r)
		rastros.append(p)
	K.linhas(no, no.global_transform, rastros, OURO, {"largo": r * 0.055, "risca": 0.15, "segura": maxf(0.1, dura - 0.45), "some": 0.3, "afina": 0.7, "brilho": 0.3, "corpo": 0.75})
	var tw := no.create_tween()
	tw.tween_property(no, "rotation:y", dura * 6.5, dura)
	tw.tween_callback(no.queue_free)


## Quem apanhou fica tonto por `dura` s.
static func _atordoa(e: Efeito, raio: float, dura: float) -> void:
	if dura > 0.0:
		for q in _inimigos(e, raio, ALVOS):
			_tontura(q, dura)


## Tira de `pai` o efeito de nome `nome`, se houver (o nome fica livre na hora para o próximo).
static func _solta_no(pai: Node, nome: String) -> void:
	var velho := pai.get_node_or_null(nome)
	if velho != null:
		velho.name = nome + "Velho"
		velho.queue_free()


## Coroa que espirra do chão (água ou lodo).
static func _respinga(raiz: Node, pal: Dictionary, pos: Vector3, raio: float, altura: float, op: Dictionary = {}) -> void:
	var lodo := M.materia_de(pal) == "lodo"
	var claro: Color = (pal["energia"] as Color).lerp(pal["nucleo"], 0.08 if lodo else 0.6)
	M.petalas(raiz, pos, raio, altura, pal, M._com(M._com(G.LISO, {"cor_miolo": claro, "boca": 0.55, "curva": 1.25, "sobe": 0.55, "corpo": 1.1 if lodo else 0.95,
			"brilho": 0.12 if lodo else 1.0, "dupla": false}), op))


static func _na_rede(e: Efeito, d: Vector3, dist: float, r: float) -> Vector3:
	var k := dist / r
	return Vector3(d.x * dist, 0.35 + 1.5 * pow(1.0 - k, 1.6) + _chao(e, e.pos + d * dist).y - e.pos.y, d.z * dist)


## Pontos de uma volta inteira de raio `r` na altura `y`, com `bamba` m de folga.
static func _roda_de(r: float, y: float, bamba: float = 0.0) -> Array:
	var l: Array = []
	for j in 33:
		var a := TAU * j / 32.0
		l.append(Vector3(sin(a) * (r + bamba * sin(a * 3.0)), y, cos(a) * (r + bamba * cos(a * 2.0))))
	return l


static func _deitado(pos: Vector3) -> Transform3D:
	return Transform3D(Basis.IDENTITY, pos)


static func _local(main, pos: Vector3) -> Vector3:
	return (main as Node3D).to_local(pos) if main is Node3D else pos


static func _chao(e: Efeito, v: Vector3) -> Vector3:
	var t := Efeitos._terreno(e.main)
	return Vector3(v.x, float(t.altura(v)) if t != null and M._segue(e.main, e.pos) else e.pos.y, v.z)


static func _aliados(e: Efeito, raio: float, vivos: bool = true) -> Array:
	var r: Array = []
	for q in Util.no_andar(e.pos, e.main.get_tree().get_nodes_in_group("players")):
		if (not vivos or not q.dead) and Util.flat_dist(q.global_position, e.pos) < raio and r.size() < ALIADOS:
			r.append(q)
	return r


static func _inimigos(e: Efeito, raio: float, maximo: int) -> Array:
	var r: Array = []
	for q in Util.inimigos_a_vista(e.main):
		if Util.flat_dist(q.global_position, e.pos) - float(q.hit_radius) < raio and r.size() < maximo:
			r.append(q)
	return r


## O inimigo mais perto do efeito (para prender chama, tontura e marca nele, também no convidado).
static func _perto(e: Efeito):
	return _mais_perto(e, "enemies", 1.6)


## Quem fez o efeito: o jogador mais perto dele.
static func _jogador(e: Efeito):
	return _mais_perto(e, "players", 2.0)


static func _mais_perto(e: Efeito, grupo: String, ate: float):
	var melhor = null
	for q in Util.inimigos_a_vista(e.main) if grupo == "enemies" else e.main.get_tree().get_nodes_in_group(grupo):
		var d := Util.flat_dist(q.global_position, e.pos)
		if d < ate:
			ate = d
			melhor = q
	return melhor


static func _cabeca(q) -> float:
	return clampf(float(q.get("hit_radius")) / 0.6, 0.6, 5.0) * 2.0 + 0.3


## Névoa que fica por onde o Andarilho passou.
class Pegadas extends Node3D:
	const PASSO := 0.85
	var q
	var main
	var pal := {}
	var resta := 3.0
	var _ultimo := Vector3.INF
	var _lado := 1.0

	func _process(delta: float) -> void:
		resta -= delta
		if resta <= 0.0 or q == null or not is_instance_valid(q):
			set_process(false)
			queue_free()
			return
		var o: Vector3 = q.global_position
		if _ultimo == Vector3.INF or o.distance_to(_ultimo) >= PASSO:
			var rumo := (o - _ultimo) if _ultimo != Vector3.INF else Vector3.FORWARD
			_ultimo = o
			_lado = -_lado
			M.poeira(main, o + Vector3(0, 0.1, 0), 0.7, pal, {"qtd": 3, "cor": pal["fumaca"], "alfa": 0.5, "tam": 0.85, "sobe": 0.55, "dura": 1.1, "anda": 0.35})
			if rumo.length() > 0.1:
				K.estocada(main, o - rumo.normalized() * 1.5 + Vector3(0, 0.7 + 0.35 * _lado, 0), o + Vector3(0, 0.7 + 0.35 * _lado, 0), 0.1, pal, {"folhas": 2, "tempo": 0.05, "segura": 0.02, "some": 0.3})


## Notas que saem do Bardo enquanto ele canta.
class Notas extends Node3D:
	var pal := {}
	var main
	var resta := 10.0
	var _prox := 0.0
	var _i := 0

	func _process(delta: float) -> void:
		resta -= delta
		_prox -= delta
		if resta < 0.8:
			set_process(false)
			return
		if _prox <= 0.0:
			_prox = 0.42
			_i += 1
			var a := _i * 2.4
			(load("res://scripts/vfx_habilidades.gd") as GDScript).call("nota", self, Vector3(sin(a) * 0.85, 0.9 + 0.25 * (_i % 3), cos(a) * 0.85), pal, 0.0, 0.42)


## Bardo: uma nota de música que voa de um ponto a outro, sempre de frente para a câmera.
class NotaVoa extends Node3D:
	var de := Vector3.ZERO
	var ate := Vector3.ZERO
	var tempo := 0.2
	var t := 0.0

	static func solta(raiz: Node, a: Vector3, b: Vector3, dura: float, pal: Dictionary, tam: float, atraso: float = 0.0) -> void:
		if not C.ok(raiz):
			return
		var no := NotaVoa.new()
		no.name = "NotaVoa"
		no.de = a
		no.ate = b
		no.tempo = maxf(0.05, dura)
		no.t = -atraso
		raiz.add_child(no)
		no.global_position = a
		(load("res://scripts/vfx_habilidades.gd") as GDScript).call("nota", no, Vector3(-0.12, -0.35, 0.0) * tam, pal, atraso, tam, {"largo": 0.13 * tam, "risca": 0.03, "segura": dura, "some": 0.16, "sobe": 0.0})

	func _process(delta: float) -> void:
		t += delta
		var k := clampf(t / tempo, 0.0, 1.0)
		global_position = de.lerp(ate, k) + Vector3.UP * 0.35 * sin(k * PI)
		if t > tempo + 0.5:
			queue_free()
