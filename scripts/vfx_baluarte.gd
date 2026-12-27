## Visual das habilidades do Baluarte (espada e escudo). SÓ VISUAL: chamado pelos tipos de HabArma.visual, no
## anfitrião e nos convidados; quem decide dano, atordoar e proteção é o baluarte.gd.
## Leitura: o escudo é meio sino de bronze, então aparar solta faísca de metal, e a Muralha Viva manda ondas de sino
## pelo chão a partir de quem a ergueu (mostram o alcance e acompanham o passo). Camadas de vfx_camadas.gd.
## Orçamento (Qualidade alta/média; "baixa" = metade das partículas e sem luz): aparar ≤ 7 partículas, investida
## ≤ 34, muralha ≤ 30 + 1 onda por segundo, pancada final ≤ 60; no máximo 1 luz curta por efeito.
extends RefCounted

const Efeitos = preload("res://scripts/efeitos.gd")
const C = preload("res://scripts/vfx_camadas.gd")

## Faísca de bronze batido, igual para qualquer cor de classe.
const METAL := Color(1.0, 0.78, 0.46)


static func paleta(cor: Color) -> Dictionary:
	return C.paleta(cor.lightened(0.12), {"nucleo": Color(0.9, 0.95, 1.0), "borda": Color(0.16, 0.2, 0.25),
		"fumaca": Color(0.46, 0.42, 0.37), "acento": METAL})


## O escudo segurou um golpe vindo de `dir`.
static func aparo(main: Node, pos: Vector3, dir: Vector3) -> void:
	if not C.ok(main):
		return
	var onde := pos + dir * 0.62 + Vector3(0, 1.15, 0)
	Efeitos.imagem(main, onde, "brilho", 0.9, 0.09, Color(METAL, 0.6), true, 0.5)
	Efeitos.particulas(main, onde, "faisca", METAL, C.n(7), 4.0, 0.2, 0.32, -11.0, true)


## Investida: poeira no arranque e ao longo do caminho, dois riscos de vento e a onda na frente do escudo.
static func investida(main: Node, pos: Vector3, dir: Vector3, dist: float, cor: Color, dur: float) -> void:
	if not C.ok(main):
		return
	var pal := paleta(cor)
	var no := C.temporario(main, pos, "Investida", dur + 1.6)
	Efeitos.chao(main, pos, "anel_choque", 1.5, 0.35, Color(pal["energia"], 0.4), true, 0.2, 0.0, 0.7)
	C.fumaca(no, -dir * 0.3 + Vector3(0, 0.25, 0), 0.9, C.n(8), 0.9, [Color(pal["fumaca"], 0.5), Color(pal["borda"], 0.3)], [0.75, 0.25])
	var lado := Vector3(-dir.z, 0, dir.x)
	for s in [-1.0, 1.0]:
		Efeitos.faixa(main, pos + lado * 0.45 * s - dir * 0.8, dir, dist, "rastro", 0.55, 2.4, dur * 1.25, Color(pal["energia"], 0.5), true, 0.35)
	Efeitos.faixa(main, pos + dir * 0.4, dir, dist, "rastro", 1.5, 2.0, dur * 1.1, Color(pal["nucleo"], 0.35), true, 1.05)
	for i in 4:
		var k := (i + 1) / 4.0
		C.depois(no, dur * k, func() -> void:
			C.fumaca(no, dir * dist * k * 0.92 + Vector3(0, 0.2, 0), 0.65, C.n(5), 0.7, [Color(pal["fumaca"], 0.42)], [1.0]))


## A investida acertou alguém.
static func escudada(main: Node, pos: Vector3, cor: Color) -> void:
	if not C.ok(main):
		return
	var pal := paleta(cor)
	Efeitos.folha(main, pos + Vector3(0, 1.05, 0), "impacto_4x4", 2.3, 0.28, Color(METAL, 0.85), true)
	Efeitos.chao(main, pos, "anel_choque", 1.4, 0.35, Color(pal["energia"], 0.45), true, 0.2, 0.0, 0.7)
	Efeitos.particulas(main, pos + Vector3(0, 1.0, 0), "faisca", METAL, C.n(10), 5.5, 0.26, 0.4, -12.0, true)


## Muralha Viva: `q` ergue o escudo; uma onda de sino por segundo sai de onde ele estiver até o alcance da proteção.
static func muralha(main: Node, q: Node3D, raio: float, cor: Color, dur: float) -> void:
	if not C.ok(main) or q == null or not is_instance_valid(q):
		return
	var pal := paleta(cor)
	soltar(q)
	var no := C.temporario(q, q.global_position, "MuralhaViva", dur)
	C.luz(no, Vector3(0, 1.4, 0), pal["energia"], 1.4, 6.0, 0.35)
	Efeitos.imagem(main, q.global_position + Vector3(0, 1.3, 0), "onda_sino", 3.4, 0.45, Color(pal["nucleo"], 0.5), true, 0.15)
	# tudo preso em `no`: se quem ergueu cair, `soltar` apaga o efeito inteiro
	Efeitos.bolha_casco(no, cor.lightened(0.15), dur, 1.3)
	C.aura(no, pal, dur, 14, {"cores": [pal["energia"], pal["acento"]], "alfa": 0.5})
	C.fumaca(no, Vector3(0, 0.2, 0), 1.4, C.n(8), 1.2, [Color(pal["fumaca"], 0.4)], [1.0])
	var ondas := maxi(1, int(ceil(dur)))
	for i in ondas:
		C.depois(no, float(i), func() -> void:
			if is_instance_valid(q) and q.is_inside_tree():
				Efeitos.chao(main, q.global_position, "onda_sino", raio, 0.95, Color(pal["energia"], 0.38), true, 0.12, 0.0, 0.8))


## Apaga a Muralha Viva de `q` antes da hora (caiu, trocou de classe).
static func soltar(q: Node) -> void:
	for n in q.get_children():
		if String(n.name).begins_with("MuralhaViva"):
			n.queue_free()


## Fim da Muralha Viva: o escudo desce e racha o chão.
static func pancada(main: Node, pos: Vector3, raio: float, cor: Color) -> void:
	if not C.ok(main):
		return
	var pal := paleta(cor)
	C.explosao_camadas(main, pos, raio * 0.75, pal, 1.0, {"nucleo_cor": Color(METAL, 0.5), "externa": false,
		"marca_cor": Color(0.75, 0.62, 0.5, 0.8), "faiscas": 16, "fumaca": 14, "residuos": 12,
		"fumaca_cores": [Color(pal["fumaca"], 0.45), Color(pal["borda"], 0.3)], "fumaca_pesos": [0.7, 0.3]})
	Efeitos.chao(main, pos, "onda_sino", raio, 0.7, Color(pal["nucleo"], 0.45), true, 0.15, 0.0, 0.7)
