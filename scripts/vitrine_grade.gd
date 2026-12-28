## Arruma as opções da tela de conversa (scripts/conversa.gd) em vitrine: os quadros lado a lado, tantos por linha quantos
## couberem, e os títulos, as obras e as respostas ocupando a linha inteira. A meta "forma" de cada filho diz qual é
## (vitrine_quadro.gd); quem não tem nenhuma é uma resposta.
## Tudo fica como filho direto daqui, na ordem das opções: é assim que o foco do teclado, o coop e os testes acham os botões.
extends Container

## Menor largura de cada forma, a altura para um de largura (0 = a altura que o conteúdo pedir) e quantos cabem no máximo
## numa linha (0 = os que couberem). Os degraus são três e ficam sempre lado a lado, mesmo com o texto ampliado.
const FORMAS := {"quadro": [100.0, 1.08, 0], "degrau": [120.0, 1.0, 3], "troca": [186.0, 0.0, 0]}
const VAO := 8.0

var _alto := 0.0


func _get_minimum_size() -> Vector2:
	return Vector2(0, _alto)


func _notification(o_que: int) -> void:
	if o_que == NOTIFICATION_SORT_CHILDREN:
		_arrumar()


func _arrumar() -> void:
	var y := 0.0
	var linha: Array = []
	var da_linha := ""
	for c: Control in get_children():
		if not c.visible:
			continue
		var forma := String(c.get_meta("forma", ""))
		var cheia: bool = da_linha != "" and linha.size() >= _por_linha(da_linha)
		if not linha.is_empty() and (forma != da_linha or cheia):
			y = _por(linha, da_linha, y)
			linha = []
		if FORMAS.has(forma):
			linha.append(c)
			da_linha = forma
			continue
		da_linha = ""
		var alto := c.get_combined_minimum_size().y
		if forma == "titulo" and y > 0.0:
			y += VAO
		fit_child_in_rect(c, Rect2(0, y, size.x, alto))
		y += alto + VAO
	if not linha.is_empty():
		y = _por(linha, da_linha, y)
	y = maxf(0.0, y - VAO)
	if not is_equal_approx(y, _alto):
		_alto = y
		update_minimum_size()


func _por_linha(forma: String) -> int:
	var cabem := maxi(1, int((size.x + VAO) / (float(FORMAS[forma][0]) + VAO)))
	return cabem if FORMAS[forma][2] == 0 else mini(cabem, FORMAS[forma][2])


## Põe uma linha de quadros em `y` e devolve onde começa a próxima.
func _por(linha: Array, forma: String, y: float) -> float:
	var n := _por_linha(forma)
	var largo := (size.x - VAO * (n - 1)) / n
	var alto := largo * float(FORMAS[forma][1])
	for c in linha:
		alto = maxf(alto, c.get_combined_minimum_size().y)
	for i in linha.size():
		fit_child_in_rect(linha[i], Rect2((largo + VAO) * i, y, largo, alto))
	return y + alto + VAO
