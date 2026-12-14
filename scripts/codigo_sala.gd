## Código de sala do coop: o endereço do anfitrião vira 8 letras fáceis de ditar (ex.: "K7PA-4XQM").
## Sem servidor no meio: o código guarda o IP (32 bits) e 8 bits de conferência, em base 32
## sem as letras que se confundem (0/O, 1/I).
extends RefCounted

const ALFABETO := "23456789ABCDEFGHJKLMNPQRSTUVWXYZ"


static func _conferencia(ip: int) -> int:
	var h := (ip * 2654435761) & 0xFFFFFFFF
	return ((h >> 24) ^ (h >> 8) ^ 0x5A) & 255


## "192.168.0.12" → "XXXX-XXXX". Devolve "" se não for um IPv4.
static func codificar(ip_texto: String) -> String:
	var partes := ip_texto.strip_edges().split(".")
	if partes.size() != 4:
		return ""
	var ip := 0
	for p in partes:
		if not p.is_valid_int() or int(p) < 0 or int(p) > 255:
			return ""
		ip = (ip << 8) | int(p)
	var n := (ip << 8) | _conferencia(ip)
	var s := ""
	for i in 8:
		s = ALFABETO[n & 31] + s
		n >>= 5
	return s.substr(0, 4) + "-" + s.substr(4)


## "xxxx-xxxx" (qualquer caixa, com ou sem traço/espaço) → "192.168.0.12". Devolve "" se o código não confere.
static func decodificar(codigo: String) -> String:
	var c := codigo.strip_edges().to_upper().replace("-", "").replace(" ", "")
	if c.length() != 8:
		return ""
	var n := 0
	for ch in c:
		var v := ALFABETO.find(ch)
		if v < 0:
			return ""
		n = (n << 5) | v
	var ip := (n >> 8) & 0xFFFFFFFF
	if (n & 255) != _conferencia(ip):
		return ""
	return "%d.%d.%d.%d" % [(ip >> 24) & 255, (ip >> 16) & 255, (ip >> 8) & 255, ip & 255]


## IP privado (mesma casa) ou CGNAT da operadora (100.64/10), onde o código da internet não funciona.
static func privado(ip_texto: String) -> bool:
	var p := ip_texto.split(".")
	if p.size() != 4:
		return true
	var a := int(p[0])
	var b := int(p[1])
	return a == 10 or a == 127 or (a == 192 and b == 168) or (a == 172 and b >= 16 and b <= 31) or (a == 100 and b >= 64 and b <= 127) or (a == 169 and b == 254)
