## Texturas dos modelos em tamanho menor nos níveis Média e Baixa, para placas com pouca memória de vídeo.
##
## Um carregador na frente do da Godot: quando algum modelo pede a sua pintura, ele abre o arquivo já importado (.ctex),
## pula os tamanhos maiores e entrega só do limite para baixo. Não descomprime nem reduz nada na hora: cada textura já
## vem com as metades prontas (mipmaps), então a partida abre até mais rápido e usa menos memória.
##
## - Só vale para os modelos (PASTAS). Chão, efeitos, avisos de golpe e interface ficam no tamanho cheio em todo nível.
## - Só para textura comprimida com mipmaps, que é como o executável usa. As outras seguem pelo caminho normal.
## - Liga ao abrir o jogo (Game._init), porque textura carregada não troca de tamanho: mudar o nível nas Opções vale
##   para as texturas na próxima vez que o jogo abrir.
extends ResourceFormatLoader

const PASTAS := ["res://assets/modelos/"]
const TIPOS := ["jpg", "jpeg", "png", "webp"]
## Tamanho do cabeçalho do .ctex da Godot 4 (GST2, versão 1) e onde fica cada campo.
const CABECALHO := 52
const BC := {Image.FORMAT_DXT1: 8, Image.FORMAT_DXT3: 16, Image.FORMAT_DXT5: 16, Image.FORMAT_RGTC_R: 8,
	Image.FORMAT_RGTC_RG: 16, Image.FORMAT_BPTC_RGBA: 16, Image.FORMAT_BPTC_RGBF: 16, Image.FORMAT_BPTC_RGBFU: 16}

static var _ligado: ResourceFormatLoader
## Lado máximo (px) em uso nesta sessão; 0 = tamanho cheio.
static var limite := 0

var _lado := 0


## Chamado uma vez, antes de qualquer modelo. `lado` = 0 deixa tudo como está.
static func ligar(lado: int) -> void:
	if _ligado != null:
		ResourceLoader.remove_resource_format_loader(_ligado)
		_ligado = null
	limite = lado
	if lado <= 0:
		return
	_ligado = new()
	_ligado._lado = lado
	ResourceLoader.add_resource_format_loader(_ligado, true)


func _get_recognized_extensions() -> PackedStringArray:
	return PackedStringArray(TIPOS)


func _recognize_path(caminho: String, _tipo: StringName) -> bool:
	return caminho.get_extension().to_lower() in TIPOS and PASTAS.any(func(p): return caminho.begins_with(p))


func _handles_type(tipo: StringName) -> bool:
	return tipo in [&"Texture2D", &"Texture", &"CompressedTexture2D", &"ImageTexture"]


func _get_resource_type(caminho: String) -> String:
	return "Texture2D" if _recognize_path(caminho, &"") else ""


## Devolve a textura menor, ou um erro: aí a Godot segue para o carregador dela, com a textura cheia.
func _load(caminho: String, _original: String, _sub: bool, _cache: int) -> Variant:
	var img := reduzida(caminho, _lado)
	return ERR_SKIP if img == null else ImageTexture.create_from_image(img)


## A imagem já importada de `caminho`, do maior tamanho que cabe em `lado` para baixo. null = usar a cheia.
static func reduzida(caminho: String, lado: int) -> Image:
	var cfg := ConfigFile.new()
	if cfg.load(caminho + ".import") != OK:
		return null
	var arq := ""
	for chave in ["path.s3tc", "path.bptc", "path"]:
		arq = String(cfg.get_value("remap", chave, ""))
		if arq != "":
			break
	var f := FileAccess.open(arq, FileAccess.READ) if arq.ends_with(".ctex") else null
	if f == null or f.get_length() <= CABECALHO or f.get_buffer(4).get_string_from_ascii() != "GST2" or f.get_32() != 1:
		return null
	f.seek(36)
	if f.get_32() != 0:  # 0 = pixels prontos para a placa; o resto é PNG, WebP ou Basis
		return null
	var w := f.get_16()
	var h := f.get_16()
	var mips := f.get_32()
	var formato := f.get_32()
	if not BC.has(formato):
		return null
	var pular := 0
	var pulo := 0
	while maxi(w, h) > lado and pular < mips:
		var w2 := maxi(w >> 1, 1)
		var h2 := maxi(h >> 1, 1)
		if w2 % 4 != 0 or h2 % 4 != 0:  # bloco de compressão é de 4x4: a placa não aceita outra medida
			break
		pulo += ((w + 3) >> 2) * ((h + 3) >> 2) * int(BC[formato])
		w = w2
		h = h2
		pular += 1
	if pular == 0:
		return null
	f.seek(CABECALHO + pulo)
	return Image.create_from_data(w, h, mips - pular > 0, formato, f.get_buffer(f.get_length() - f.get_position()))
