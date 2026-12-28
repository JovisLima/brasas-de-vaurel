extends Translation
## Idioma do jogo (Opções): português (padrão) ou inglês.
##
## O jogo é escrito em português e os textos vão para a tela como estão. No inglês,
## esta tradução entra no TranslationServer da Godot e todo Label, Button, Label3D,
## RichTextLabel e dica de ferramenta passa por ela sozinho (tradução automática da
## Godot). As frases vêm de assets/idiomas/en.po (msgid = português, msgstr = inglês;
## dá para editar no Poedit).
##
## Muito texto do jogo é montado com "%s" e "%d" (ex.: "Noite %d\n%s emergiu..."). Para
## não ter de mexer em cada tela, a tradução casa a frase pronta com o modelo do .po:
## acha "Noite 7\nO Carapaçu emergiu...", troca pelo modelo inglês e traduz também o
## que entrou no lugar de cada %s ("O Carapaçu" vira "The Carapaçu"). Se não houver
## modelo, tenta linha por linha e pedaço por pedaço (separados por " · ", ": " etc.).
## O que não achar fica em português.
##
## No .po, o inglês usa os mesmos %s/%d na mesma ordem; quando a ordem ou a quantidade
## muda (ex.: "%d derrotado%s" → "{1} defeated"), o inglês usa {1}, {2}... pela posição.

const PO := "res://assets/idiomas/en.po"
const CODIGOS := ["pt", "en"]
## Nome de cada idioma na própria língua (aparece assim nas Opções, sem traduzir).
const NOMES := {"pt": "Português", "en": "English"}
const _SEPARADORES := ["  ·  ", " · ", "  |  ", " | ", "  →", " — ", ": ", ", ", " e "]
const _ESPEC := "%[-+0#]*\\d*(?:\\.\\d+)?[sdifxXc]"
## O que cabe num %s: um pedaço só, ou um sufixo que já vem com o separador na frente ("  ·  defesa 10%"). Sem este limite,
## "+40% de dano em alvos de %s." levava junto a frase da linha de baixo, e "Arma %s" o elemento ("rara · Ice weapon").
const _TRECHO := "((?:\\s*\\n\\s*|  ·  )?(?:(?!\\n| · |  \\d+ / ).)*?)"
const _CACHE_MAX := 6000

static var _ativa: Translation = null

var _exatas := {}
## Cada modelo: {"re": RegEx, "en": String, "nums": Array[bool] (true = %s), "chave": String}
var _modelos: Array = []
var _cache := {}
var _re_espec := RegEx.new()
var _re_tag := RegEx.new()
var _re_lider := RegEx.new()
var _re_parenteses := RegEx.new()
var _re_vida := RegEx.new()
var _re_ponto := RegEx.new()
var _re_conta := RegEx.new()
var _re_decimal := RegEx.new()


## Liga o idioma ("pt" ou "en") no jogo todo. Telas abertas se refazem na hora.
static func aplicar(codigo: String) -> void:
	if codigo == "en":
		if _ativa == null:
			_ativa = new()
		TranslationServer.add_translation(_ativa)
		TranslationServer.set_locale("en")
	else:
		if _ativa != null:
			TranslationServer.remove_translation(_ativa)
		TranslationServer.set_locale("pt_BR")


## Ao fechar o jogo: tira a tradução da Godot antes de ela desligar os scripts. Com o inglês ligado, a Godot ainda
## guardava este objeto depois disso, e o jogo travava na saída.
static func desligar() -> void:
	if _ativa != null:
		TranslationServer.remove_translation(_ativa)
		_ativa = null


static func atual() -> String:
	return "en" if _ativa != null and TranslationServer.get_locale().begins_with("en") else "pt"


## Traduz um texto para o idioma atual (para quem desenha texto à mão com draw_string).
static func t(texto: String) -> String:
	if _ativa == null or atual() != "en":
		return texto
	return _ativa.traduzir(texto)


func _init() -> void:
	locale = "en"
	_re_espec.compile(_ESPEC)
	_re_tag.compile("\\[/?[a-z_]+(?:=[^\\]]*)?\\]")
	_re_lider.compile("^([^\\p{L}\\[\"(«]+)(\\p{L}.*)$")
	_re_parenteses.compile("^(.+?)( +\\()([^()]+)\\)(.*)$")
	_re_vida.compile("^(.+?)(  \\d+ / \\d+)(.*)$")
	_re_ponto.compile("[.!?] +(?=[\\p{Lu}\\d])")
	_re_conta.compile("^(.*\\p{L})( +\\d+)$")
	_re_decimal.compile("(?<![\\d,.])(\\d+),(\\d{1,2})(?![\\d,])")
	_carregar()


func _carregar() -> void:
	var base: Translation = load(PO)
	if base == null:
		push_warning("Idioma: não achei %s" % PO)
		return
	var modelos: Array = []
	for pt in base.get_message_list():
		var en := String(base.get_message(pt))
		var k := String(pt)
		if k.is_empty() or en.is_empty():
			continue
		_registra(modelos, k, en, true)
	# os mais específicos (mais texto fixo) primeiro
	modelos.sort_custom(func(a, b): return a["peso"] > b["peso"])
	_modelos = modelos


func _registra(modelos: Array, k: String, en: String, partes: bool) -> void:
	if _exatas.has(k) and not partes:
		return
	_exatas[k] = en
	if _re_espec.search(k) != null:
		_add_modelo(modelos, k, en)
	# pedaços que o código emenda com outro texto ("Libera " + nome, " Ele juntou..." no fim)
	if (k.length() > 3 and k[k.length() - 1] == " ") or k.ends_with(": "):
		_add_modelo(modelos, k + "%s", en + ("%s" if not en.contains("{") else "{%d}" % (_conta(k) + 1)))
	elif (k.begins_with(" ") or k.begins_with("\n")) and k.strip_edges().length() >= 8:
		_add_modelo(modelos, "%s" + k, _desloca(en))
	# placas no mundo mostram o nome sem o "(F)"
	if k.ends_with("  (F)") and en.ends_with("  (F)"):
		_registra(modelos, k.trim_suffix("  (F)"), en.trim_suffix("  (F)"), false)
	# avisos escritos com a tecla de fábrica ("F: abrir o baú"): valem com a tecla do jogador ou o botão do controle
	for t in ["F: ", "V: "]:
		if k.begins_with(t) and en.begins_with(t):
			_registra(modelos, "%s" + k.substr(1), _desloca(en.substr(1)), false)
	if k.begins_with(" ") and k.strip_edges().length() >= 8:  # às vezes ele abre a linha ("\nDeixou 2 escamas de geada: ...")
		_registra(modelos, k.strip_edges(), en.strip_edges(), false)
	if not partes or en.contains("{"):
		return
	# telas que mostram a frase em partes (fala e detalhes, "Passiva" e a descrição)
	for sep in ["\n", "  ·  ", " · "]:
		if k.contains(sep) and k.count(sep) == en.count(sep):
			var a := k.split(sep)
			var b := en.split(sep)
			for i in a.size():
				var pa := a[i].strip_edges()
				var pb := b[i].strip_edges()
				if pa.length() >= 3 and not pb.is_empty() and not _exatas.has(pa):
					_registra(modelos, pa, pb, false)


func _conta(k: String) -> int:
	return _re_espec.search_all(k).size()


## "%s" + modelo: o inglês ganha um %s na frente (ou os {n} andam uma casa).
func _desloca(en: String) -> String:
	if not en.contains("{"):
		return "%s" + en
	var r := en
	for i in range(9, 0, -1):
		r = r.replace("{%d}" % i, "{%d}" % (i + 1))
	return "{1}" + r


func _add_modelo(lista: Array, pt: String, en: String) -> void:
	var padrao := "(?s)^"
	var nums: Array = []
	var fixo := ""
	var chave := ""
	var pos := 0
	for m in _re_espec.search_all(pt):
		var lit := pt.substr(pos, m.get_start() - pos)
		padrao += _escapa(lit.replace("%%", "%"))
		fixo += lit
		if lit.length() > chave.length():
			chave = lit
		var esp := m.get_string()
		if esp.ends_with("s"):
			padrao += _TRECHO
			nums.append(true)
		elif esp.ends_with("f"):
			padrao += "(-?\\d+(?:[.,]\\d+)?)"
			nums.append(false)
		elif esp.ends_with("c"):
			padrao += "(.)"
			nums.append(true)
		else:
			padrao += "(-?\\d+)"
			nums.append(false)
		pos = m.get_end()
	var resto := pt.substr(pos)
	padrao += _escapa(resto.replace("%%", "%")) + "$"
	fixo += resto
	if resto.length() > chave.length():
		chave = resto
	chave = chave.replace("%%", "%")
	# modelo sem palavra fixa nenhuma ("%s: %s") casaria com qualquer coisa
	var letras := 0
	for c in fixo:
		if c.to_lower() != c.to_upper():
			letras += 1
	if letras < 2:
		return
	var re := RegEx.new()
	if re.compile(padrao) != OK:
		return
	lista.append({"re": re, "en": en, "nums": nums, "chave": chave, "peso": fixo.length()})


func _escapa(s: String) -> String:
	var r := ""
	for c in s:
		if "\\^$.|?*+()[]{}".contains(c):
			r += "\\" + c
		else:
			r += c
	return r


func _get_message(src_message: StringName, _context: StringName) -> StringName:
	return StringName(traduzir(String(src_message)))


func traduzir(s: String) -> String:
	if s.is_empty():
		return s
	var c = _cache.get(s)
	if c != null:
		return c
	var r := _re_decimal.sub(_traduz(s, 0), "$1.$2", true)  # "2,6 m" → "2.6 m"
	if _cache.size() > _CACHE_MAX:
		_cache.clear()
	_cache[s] = r
	return r


func _traduz(s: String, prof: int) -> String:
	var e = _exatas.get(s)
	if e != null:
		return e
	if prof > 8 or s.length() < 2:
		return s
	if s.ends_with("!") and _exatas.has(s.left(-1)):  # o nome do golpe, gritado: "Corte do Sino!"
		return _exatas[s.left(-1)] + "!"
	# espaços e quebras nas pontas ficam como estão
	var miolo := s.strip_edges()
	if miolo.length() != s.length():
		if miolo.is_empty():
			return s
		var ini := s.find(miolo)
		return s.substr(0, ini) + _traduz(miolo, prof + 1) + s.substr(ini + miolo.length())
	# BBCode: traduz só o texto entre as marcas
	if s.contains("[") and _re_tag.search(s) != null:
		var r := ""
		var pos := 0
		for m in _re_tag.search_all(s):
			r += _traduz(s.substr(pos, m.get_start() - pos), prof + 1) + m.get_string()
			pos = m.get_end()
		return r + _traduz(s.substr(pos), prof + 1)
	var mod := _modelo(s, prof)
	if mod != "":
		return mod
	# nome e vida ("Carapaçu de Água  1050 / 1300")
	var vida := _re_vida.search(s)
	if vida != null:
		return _traduz(vida.get_string(1), prof + 1) + vida.get_string(2) + _traduz(vida.get_string(3), prof + 1)
	# entre aspas, parênteses ou «»: traduz o miolo
	for par in [["\"", "\""], ["(", ")"], ["«", "»"], ["[ ", " ]"]]:
		if s.length() > 2 and s.begins_with(par[0]) and s.ends_with(par[1]):
			var dentro := s.substr(par[0].length(), s.length() - par[0].length() - par[1].length())
			return par[0] + _traduz(dentro, prof + 1) + par[1]
	if s.contains("\n"):
		var linhas := s.split("\n")
		for i in linhas.size():
			linhas[i] = _traduz(linhas[i], prof + 1)
		return "\n".join(linhas)
	# frase conhecida colada em outra coisa: "Esmagamento: Armadilheiro prende, Fundidor esmaga: dano x2." não se corta nos
	# ": " e ", " de dentro dela, e "... (193/1080 XP). Recorde novo!" se corta no ponto
	for sep in _SEPARADORES:
		var i := s.find(sep)
		while i >= 0:
			var resto := s.substr(i + sep.length())
			if _exatas.has(resto) or _exatas.has(s.left(i)):
				return _traduz(s.left(i), prof + 1) + _liga(sep) + _traduz(resto, prof + 1)
			i = s.find(sep, i + 1)
	for m in _re_ponto.search_all(s):
		var antes := s.left(m.get_end())
		var depois := s.substr(m.get_end())
		if _conhece(antes.strip_edges(), prof) or _conhece(depois, prof):
			return _traduz(antes, prof + 1) + _traduz(depois, prof + 1)
	for sep in _SEPARADORES:
		if sep.contains("·") and s.contains(sep):
			return _pedacos(s, sep, prof)
	# número ou símbolo na frente ("3 pele de cabra", "★★ Fuso de Cinza")
	var lider := _re_lider.search(s)
	if lider != null and lider.get_string(1) != "":
		return lider.get_string(1) + _traduz(lider.get_string(2), prof + 1)
	# "Cabana de Tábuas (20 madeira, 8 pedra)", "Nilo (Baluarte)"
	var par := _re_parenteses.search(s)
	if par != null:
		return _traduz(par.get_string(1), prof + 1) + par.get_string(2) + _traduz(par.get_string(3), prof + 1) + ")" + _traduz(par.get_string(4), prof + 1)
	for sep in _SEPARADORES:
		if s.contains(sep):
			return _pedacos(s, sep, prof)
	# conta no fim ("abates 187")
	var conta := _re_conta.search(s)
	if conta != null:
		return _traduz(conta.get_string(1), prof + 1) + conta.get_string(2)
	return s


func _pedacos(s: String, sep: String, prof: int) -> String:
	var partes := s.split(sep)
	for i in partes.size():
		partes[i] = _traduz(partes[i], prof + 1)
	return _liga(sep).join(partes)


func _conhece(s: String, prof: int) -> bool:
	return _exatas.has(s) or _modelo(s, prof + 1) != ""


func _liga(sep: String) -> String:
	return " and " if sep == " e " else sep


func _modelo(s: String, prof: int) -> String:
	for m in _modelos:
		if not s.contains(m["chave"]):
			continue
		var achou: RegExMatch = m["re"].search(s)
		if achou == null:
			continue
		var nums: Array = m["nums"]
		var args: Array = []
		for i in nums.size():
			var v := achou.get_string(i + 1)
			args.append(_traduz(v, prof + 1) if nums[i] else v)
		return _monta(m["en"], args)
	return ""


func _monta(en: String, args: Array) -> String:
	if en.contains("{"):
		var r := en
		for i in range(args.size(), 0, -1):
			r = r.replace("{%d}" % i, str(args[i - 1]))
		return r
	var out := ""
	var pos := 0
	var n := 0
	var i := en.find("%")
	while i >= 0:
		out += en.substr(pos, i - pos)
		if en.substr(i, 2) == "%%":
			out += "%"
			pos = i + 2
		else:
			var m := _re_espec.search(en, i)
			if m != null and m.get_start() == i:
				out += str(args[n]) if n < args.size() else ""
				n += 1
				pos = m.get_end()
			else:
				out += "%"
				pos = i + 1
		i = en.find("%", pos)
	return out + en.substr(pos)
