## Armas com arquivo próprio: tudo o que é só de uma arma (os movimentos do corpo, o desenho do corte, os efeitos dos
## golpes e das habilidades) fica em scripts/armas/<id>.gd. As regras ficam em combos.gd, armas_elementais.gd e armas_de_classe.gd.
## O arquivo de uma arma tem:
##   const VISUAL            a linha dela na tabela VfxGolpes.ARMAS (cor e desenho do corte)
##   const PONTA             golpes de ponta -> meia largura da agulha (opcional)
##   const CORTES            golpe -> o que muda na meia-lua só nele, por cima de VISUAL["corte"] (opcional)
##   const SEM_CORTE         golpes sem meia-lua (opcional)
##   movimentos(mov, g)      registra os movimentos: mov.call(nome, tempos, quadros); g = guardas {"g1", "gm", "gl"}
##   golpe(g)                o efeito do acerto de cada golpe (g = VfxGolpes.Golpe)
##   _<tipo>(e)              o efeito de cada tipo de HabArma.visual que é dela (e = VfxHabilidades.Efeito)
## Arma de tiro (golpe com "forma": "tiro" em combos.gd) que desenha a própria flecha declara `const ATIRA := true` e tem,
## no lugar de golpe(g) (t = tiro.gd, pal = as cores dela; quem chama é vfx_tiro.gd):
##   saida(p)                de onde o tiro sai, no mundo
##   voo(t, pal)             ele saiu: prende o desenho em t e ele anda junto
##   chegou(t, alvo, pal)    bateu em `alvo` (null: acabou o alcance)
##   fim(t, pal)             o tiro acabou: solta o que ainda está aceso
##   estouro(t, centro, r, pal)  o golpe com "explode" bateu (opcional: sem ela, o estouro é o do elemento)
extends RefCounted

const IDS := ["montante_caldeira", "punhos_rocha", "foice_nevoa", "ancora_mare", "presas_eco", "arco_sentinela",
	"marreta_fornalha", "funda_batedor", "cetro_sal", "bastao_andarilho", "maca_sino", "machado_gancho", "harpa_bardo", "arco_caca"]

static var _lidas := {}


## O script da arma, ou null se ela não tem arquivo próprio.
static func de(arma: String) -> GDScript:
	if not arma in IDS:
		return null
	if not _lidas.has(arma):
		var onde := "res://scripts/armas/%s.gd" % arma
		_lidas[arma] = load(onde) if ResourceLoader.exists(onde) else null
	return _lidas[arma]


## Uma constante do arquivo da arma; `reserva` se ela não tem.
static func dado(arma: String, nome: String, reserva):
	var s := de(arma)
	return s.get_script_constant_map().get(nome, reserva) if s != null else reserva


## Todos os movimentos delas (movimentos.gd).
static func movimentos(mov: Callable, guardas: Dictionary) -> void:
	for arma in IDS:
		var s := de(arma)
		if s != null:
			s.call("movimentos", mov, guardas)
