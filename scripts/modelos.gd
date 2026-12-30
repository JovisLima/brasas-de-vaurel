## Modelos 3D dos pacotes da Kenney (CC0) em assets/modelos/.
## Carrega cenas .glb, monta personagens com pele e animações.
extends RefCounted

const RAIZ := "res://assets/modelos/"
const Visual = preload("res://scripts/visual.gd")
const ArteFosca = preload("res://scripts/arte_fosca.gd")
const ANIMACOES := ["idle", "walk", "run", "attack", "death", "punch"]
## Altura do personagem-padrão no arquivo (em pé, antes da escala).
const ALTURA_BASE := 3.76

static var _cenas := {}
static var _biblioteca: AnimationLibrary = null
static var _peles := {}


static func cena(caminho: String) -> PackedScene:
	if not _cenas.has(caminho):
		var c: PackedScene = load(RAIZ + caminho + ".glb")
		_cenas[caminho] = c
		# os materiais são do arquivo e valem para todas as cópias: estiliza uma vez só
		if Visual.ligado and not caminho.begins_with("personagens/"):
			var tmp := c.instantiate()
			Visual.estilizar_no(tmp)
			tmp.free()
	return _cenas[caminho]


## Peças secundárias que o cenário repetido (multi, lajes.gd, Tripo.objeto com limite) mostra na versão leve: lev_<nome>.glb,
## ao lado do original, que continua no projeto. É a forma grande em poucos triângulos, com a cor, o relevo e as bordas
## pintadas assados da peça cheia. Quem faz é tools/pedras_leves.py, que tem a lista completa; as peças postas uma a uma
## (ruínas das pontes, montes de ossos) chamam o arquivo leve pelo nome. Chefe, colosso e praça do sino ficam sempre cheios.
## Da segunda linha em diante são as que o nível de detalhe da importação (`leve`) estragava: pedra oca, planta sem folhas,
## estaca sem o crânio, poste sem a lanterna. Ele apaga o retalho inteiro onde a malha vem em cacos.
const LEVES := ["pen_musgo", "pen_laje", "pen_ruina", "cliff_wall_tall", "cliff_corner", "cliff_low_ridge", "nat_pinheirinho4",
	"nat_pedra_neve", "nat_kr_neve", "nat_kr_lava", "nat_kr_lava_dupla", "nat_kr_areia_dupla", "nat_pedra_lava", "nat_pedrinha",
	"nat_laje_sal", "nat_seixos_praia", "nat_seixos_claros", "nat_cristais_pequenos", "pr_drop_minerio", "rec_sal_rosa",
	"rec_cristal_eco", "rec_obsidiana", "pai_pico_vulcanico",
	"lg_arbusto", "lg_juncos", "nat_capim", "nat_capim_palha", "nat_samambaia", "nat_campainhas", "nat_margaridas",
	"nat_botoes_ouro", "nat_flores", "nat_junco", "nat_arbusto_sal", "nat_cogumelos", "nat_vitoria_regia",
	"acp_estaca_cranio", "acp_totem", "kit_poste_lanterna", "cz_obelisco", "cz_ossos"]
## Árvores que só ficam leves de longe (ARVORE_DE): de perto a copa cheia faz diferença.
const LEVES_DE_LONGE := ["nat_arvore4", "nat_arvore4b", "nat_arvore5", "nat_arvore7", "nat_arvore7b", "nat_arvore7c"]


## O arquivo que o jogo usa para esta peça: a versão leve, se ela está em LEVES, ou ele mesmo.
static func leve_de(caminho: String) -> String:
	return "tripo/lev_" + caminho.get_file() if caminho.get_file() in LEVES else caminho


## Coloca um modelo dentro de `parent`. `caminho` é relativo a assets/modelos, sem ".glb".
static func add(parent: Node3D, caminho: String, escala: Variant = 1.0, pos: Vector3 = Vector3.ZERO, giro: float = 0.0) -> Node3D:
	var n: Node3D = cena(caminho).instantiate()
	n.position = pos
	n.rotation.y = giro
	if escala is Vector3:
		n.scale = escala
	else:
		n.scale = Vector3.ONE * float(escala)
	parent.add_child(n)
	return n


## Primeira malha dentro de um modelo (para piscar ao levar dano).
static func malha(n: Node) -> MeshInstance3D:
	if n is MeshInstance3D:
		return n
	for c in n.get_children():
		var m := malha(c)
		if m != null:
			return m
	return null


## Escurece/tinge todas as malhas de um modelo (ex.: torre apagada, colunas antigas).
static func tingir(n: Node, cor: Color) -> void:
	if n is MeshInstance3D and (n as MeshInstance3D).material_override is StandardMaterial3D:
		# peças do Tripo: o material já é uma cópia só desta peça (Tripo.objeto)
		var mo := (n as MeshInstance3D).material_override as StandardMaterial3D
		if not mo.has_meta("cor_base"):
			mo.set_meta("cor_base", mo.albedo_color)
		mo.albedo_color = Color(mo.get_meta("cor_base")) * cor
	elif n is MeshInstance3D:
		var mi := n as MeshInstance3D
		for s in mi.mesh.get_surface_count():
			var base := mi.mesh.surface_get_material(s) as StandardMaterial3D
			if base == null:
				continue
			var m := base.duplicate() as StandardMaterial3D
			m.albedo_color = base.albedo_color * cor
			mi.set_surface_override_material(s, m)
	for c in n.get_children():
		tingir(c, cor)


static func _animacoes() -> AnimationLibrary:
	if _biblioteca != null:
		return _biblioteca
	_biblioteca = AnimationLibrary.new()
	for nome in ANIMACOES:
		var tmp: Node = cena("personagens/animacoes/" + nome).instantiate()
		var ap: AnimationPlayer = tmp.get_node("AnimationPlayer")
		var chave := String(nome).capitalize()
		if ap.has_animation(chave):
			var a: Animation = ap.get_animation(chave).duplicate()
			if nome in ["idle", "walk", "run"]:
				a.loop_mode = Animation.LOOP_LINEAR
			_biblioteca.add_animation(nome, a)
		tmp.free()
	return _biblioteca


static func _pele(nome: String) -> Texture2D:
	if not _peles.has(nome):
		_peles[nome] = load(RAIZ + "personagens/peles/" + nome + ".png")
	return _peles[nome]


## Personagem animado. `corpo`: character-medium, -feminine, -large, -small.
## `pele`: adventurer, criminal-masculine, cyborg-feminine, skater-feminine, skater-masculine.
## O modelo olha para -Z, como o resto do jogo. Devolve o nó; a malha fica com material próprio.
static func personagem(parent: Node3D, corpo: String, pele: String, altura: float = 1.85, tinta: Color = Color.WHITE) -> Node3D:
	var n := add(parent, "personagens/" + corpo, altura / ALTURA_BASE, Vector3.ZERO, PI)
	var mi := malha(n)
	if mi != null:
		var m := StandardMaterial3D.new()
		m.albedo_texture = _pele(pele)
		m.albedo_color = tinta
		m.roughness = 0.9
		mi.material_override = m
		Visual.estilizar(m, false)
		Visual.contornar(n)
	load("res://scripts/iluminacao.gd").marcar_personagem(n)
	var ap := AnimationPlayer.new()
	ap.name = "Anim"
	n.add_child(ap)
	ap.add_animation_library("", _animacoes())
	ap.play("idle")
	return n


static func tocar(personagem_no: Node3D, anim: String, mistura: float = 0.15) -> void:
	if personagem_no == null:
		return
	var ap := personagem_no.get_node_or_null("Anim") as AnimationPlayer
	if ap == null or not ap.has_animation(anim):
		return
	if anim == "idle" and ap.has_meta("gesto") and ap.current_animation == String(ap.get_meta("gesto")):
		return  # parado fazendo um gesto (vida_npc.gd): continua
	if ap.has_meta("trote"):
		if anim == "walk" and ap.current_animation == "run":
			return  # depressa demais para andar (vida_npc.gd): segue no trote
		ap.remove_meta("trote")
	if personagem_no.has_meta("npc_clipes"):
		mistura = maxf(mistura, 0.12 if anim in ["attack", "death"] else 0.28)
	if ap.current_animation == anim:
		if ap.get_animation(anim).loop_mode == Animation.LOOP_NONE:
			ap.seek(0.0, true)
		return
	ap.play(anim, mistura)


## Monstros animados do Quaternius (assets/modelos/monstros, CC0).
## `textura` é o nome em monstros/Textures sem "_Texture.png" ("" = sem textura, só cor).
## O modelo olha para -Z. Devolve o nó; a malha principal recebe material próprio (para piscar).
static func monstro(parent: Node3D, arquivo: String, textura: String, altura: float, altura_arquivo: float, tinta: Color = Color.WHITE, giro: float = PI) -> Node3D:
	var n: Node3D = load(RAIZ + "monstros/" + arquivo + ".fbx").instantiate()
	n.scale = Vector3.ONE * (altura / altura_arquivo)
	n.rotation.y = giro
	parent.add_child(n)
	var tex: Texture2D = null
	if textura != "":
		tex = load(RAIZ + "monstros/Textures/" + textura + "_Texture.png")
	_vestir(n, tex, tinta)
	Visual.estilizar_no(n, false)
	Visual.contornar(n)
	var ap := _achar_animador(n)
	if ap != null:
		for nome in ap.get_animation_list():
			var a := ap.get_animation(nome)
			if nome.contains("Walk") or nome.contains("Idle") or nome.contains("Flying") or nome.contains("Jump"):
				a.loop_mode = Animation.LOOP_LINEAR
		tocar_monstro(n, "andar")
	return n


static func _vestir(n: Node, tex: Texture2D, tinta: Color) -> void:
	if n is MeshInstance3D:
		var mi := n as MeshInstance3D
		if tex != null:
			var m := StandardMaterial3D.new()
			m.albedo_texture = tex
			m.albedo_color = tinta
			m.roughness = 0.85
			mi.material_override = m
		elif tinta != Color.WHITE:
			for s in mi.mesh.get_surface_count():
				var base := mi.mesh.surface_get_material(s) as StandardMaterial3D
				if base != null:
					var m := base.duplicate() as StandardMaterial3D
					# o corpo ganha a cor inteira; olhos, garras e asas só escurecem
					m.albedo_color = tinta if base.resource_name in ["Body", "Main"] else base.albedo_color * tinta.lightened(0.3)
					mi.set_surface_override_material(s, m)
	for c in n.get_children():
		_vestir(c, tex, tinta)


static func _achar_animador(n: Node) -> AnimationPlayer:
	if n is AnimationPlayer:
		return n
	for c in n.get_children():
		var r := _achar_animador(c)
		if r != null:
			return r
	return null


const _ANIM_MONSTRO := {
	"andar": ["|Walk", "Slime_Walk", "|Flying", "Dragon_Flying", "|Walking", "|Jump", "|Idle"],
	"parado": ["|Idle", "Slime_Idle", "|Flying", "Dragon_Flying", "|Walk", "|Walking"],
	"atacar": ["|Bite_Front", "Slime_Attack", "Dragon_Attack", "|HitRecieve"],
	"dano": ["|HitRecieve", "Dragon_Hit"],
}


## Toca uma ação no monstro: andar, parado, atacar ou dano. Ignora se o modelo não tiver.
static func tocar_monstro(n: Node3D, acao: String) -> void:
	if n == null:
		return
	if n.has_method("acao"):  # modelos animados por código (Enfumado do Tripo)
		n.acao(acao)
		return
	var ap := _achar_animador(n)
	if ap == null:
		return
	for chave in _ANIM_MONSTRO[acao]:
		for nome in ap.get_animation_list():
			if String(nome).ends_with(chave.trim_prefix("|")) and (not chave.begins_with("|") or String(nome).contains(chave)):
				if ap.current_animation == nome and ap.get_animation(nome).loop_mode != Animation.LOOP_NONE:
					return
				ap.play(nome, 0.12)
				if ap.get_animation(nome).loop_mode == Animation.LOOP_NONE:
					ap.seek(0.0, true)
				return


## Muitas cópias de um modelo de cenário de uma vez (MultiMesh, leve): uma instância por malha do .glb.
## `transforms` são as posições no espaço de `parent`; `tinta` puxa as cores para ela (a = quanto: neve, cinza). Sem colisão.
## As cópias são divididas em blocos de BLOCO m, para a placa de vídeo só desenhar os blocos que a câmera vê;
## miudezas (capim, flores, pedrinhas) somem de longe e não fazem sombra.
const BLOCO := 64.0
const LONGE_MIUDO := 88.0
## Miudezas em blocos menores: a distância é medida do meio do bloco, e um bloco de 64 m (45 m até a quina)
## sumia inteiro com pedrinhas ainda na tela, piscando de quem andava pela divisa.
const BLOCO_MIUDO := 32.0
const LONGE_GRANDE := 170.0
## Rochas e peças pesadas também em blocos menores: num bloco de 64 m entravam na tela e na sombra dezenas de cópias
## que ninguém via (a câmera do jogo vê uns 60 × 40 m).
const BLOCO_PESADO := 32.0
const PESADA_TRIS := 1500
const MIUDOS := ["grass", "flower", "plant_", "mushroom", "lily", "path_stone", "rock_small", "stump", "log", "crop", "cactus_short",
	"nat_grama", "nat_flores", "nat_margaridas", "nat_campainhas", "nat_botoes_ouro", "nat_capim", "nat_samambaia", "nat_cogumelos", "nat_pedrinha", "nat_pedra_trilha", "nat_musgo", "nat_toco", "nat_tronco", "nat_arbusto", "lg_arbusto", "nat_pinheirinho4",
	"nat_galhos", "nat_capim", "nat_agave", "nat_seixos", "nat_praia_",
	"est_calcamento", "est_meio_fio", "est_borda"]


## Miudezas com corpo (arbustos, tocos, troncos, pedras): fazem sombra, senão parecem flutuar. Capim,
## flores e lajes rentes ao chão ficam sem. Na qualidade Baixa a sombra delas é desligada (qualidade.gd).
const MIUDO_COM_SOMBRA := ["nat_arbusto", "lg_arbusto", "nat_toco", "nat_tronco", "nat_pedrinha", "nat_pinheirinho4", "nat_galhos",
	"nat_agave", "nat_samambaia", "nat_cogumelos", "nat_praia_tronco", "stump", "log", "rock_small"]
## Árvores com malha detalhada no arquivo: de perto usam mais triângulos, de longe a versão leve. Uma vira a outra aos
## poucos entre ARVORE_DE e ARVORE_ATE metros (da câmera ao meio do bloco), sem pulo: fosco_troca.gdshaderinc.
const ARVORE_TRIS_PERTO := 5000
const ARVORE_DE := 52.0
const ARVORE_ATE := 60.0
const ARVORE_BLOCO := 30.0
## Folhagem miúda que rareia com a distância: a partir de RALO_DE metros da câmera os pés vão encolhendo, cada um na sua
## vez, e em RALO_ATE sobra metade. No zoom normal a tela inteira fica antes disso.
const RALEIA := ["nat_grama", "nat_flores", "nat_margaridas", "nat_campainhas", "nat_botoes_ouro", "nat_capim", "nat_samambaia"]
const RALO_DE := 42.0
const RALO_ATE := 66.0


static func miudo_com_sombra(caminho: String) -> bool:
	for m in MIUDO_COM_SOMBRA:
		if caminho.contains(m):
			return true
	return false


## Pedras (rochas, cristais, sal, colunas): scripts/pedras.gd dá colisão a elas e as tira dos caminhos.
const PEDRAS := ["rocha", "pedra_neve", "pedra_lava", "pedrinha", "_kr_", "nat_coluna", "rec_veio", "rec_obsidiana", "rec_bloco", "rec_cristal",
	"rec_sal", "rec_enxofre", "/pai_", "/cliff_"]


static func eh_pedra(caminho: String) -> bool:
	for p in PEDRAS:
		if caminho.contains(p):
			return true
	return false


## As mesmas, mais as peças de pedra postas uma a uma (Tripo.objeto) em acampamentos, ruínas e lagoa.
const PEDRAS_AVULSAS := ["cz_obelisco", "cz_pilar", "cz_pedra_correntes", "lg_coluna", "ru_forja_soterrada"]


static func eh_pedra_avulsa(arquivo: String) -> bool:
	return arquivo in PEDRAS_AVULSAS or PEDRAS_AVULSAS.any(func(p): return arquivo.begins_with(p)) or eh_pedra("tripo/" + arquivo)


static func eh_miudo(caminho: String) -> bool:
	for m in MIUDOS:
		if caminho.contains(m):
			return true
	return false


## Devolve, para cada transform enviado (na mesma ordem), as cópias criadas: [[MultiMesh, índice, transform]]
## (uma por malha do modelo). A coleta no cenário usa para esconder o enfeite colhido.
## Modelos do Tripo com textura cor de tijolo que precisam parecer pedra: quanto de cor fica (0–1).
## (a coluna das ruínas parecia caixote laranja e as lajes da trilha pareciam carne crua)
## Paleta: o laranja/vermelho fica para o que importa (Sino, brasas, inimigos, itens); o cenário
## (troncos, sal, folhas de outono, tocos) fica mais calmo.
const DESBOTAR := {"nat_coluna": 0.3, "nat_pedra_trilha": 0.22, "rec_sal": 0.18, "rec_arvore_b": 0.62,
	"rec_arvore_a": 0.75, "nat_arvore_outono": 0.55, "nat_toco": 0.55, "nat_tronco": 0.55, "nat_cogumelos": 0.7,
	"nat_musgo": 0.7, "nat_pedrinha": 0.6, "nat_acacia_canion": 0.42, "nat_salgueiro_charco": 0.65, "nat_arvore_campina": 0.7,
	"nat_carvalho_bosque": 0.65, "nat_arvore_ambar": 0.65, "nat_mangue": 0.8, "nat_arvore_vila": 0.8, "nat_macieira": 0.85,
	"rec_veio_ferro": 0.55, "pai_mesa_canion": 0.7, "rec_rocha_canion": 0.75, "rec_enxofre": 0.6, "pai_agulha_canion": 0.6, "ru_forja_soterrada": 0.6}
## Pedra clara ou musgo vivo que destoava da terra onde o modelo mora (topo branco no laranja do Cânion): cor que
## multiplica a textura.
const TOM_DA_TERRA := {"rec_rocha_canion": Color(1.0, 0.77, 0.6), "nat_rocha_kit_cogumelo": Color(1.08, 0.83, 0.64),
	"nat_arvore5": Color(1.0, 0.84, 0.68)}
## Árvores altas somem em pontilhado quando ficam perto da câmera (entre ela e o jogador),
## para a copa não tampar a luta. A câmera do jogo fica a ~18 m do personagem. Os marcos das terras (mar_*, 20 m de
## altura) também: atrás deles a câmera entrava na pedra e a tela ficava toda tapada.
const SOME_PERTO := ["rec_arvore_a", "rec_arvore_b", "nat_arvore_outono", "nat_arvore_queimada", "nat_pinheiro_neve",
	"nat_carvalho_bosque", "nat_arvore_ambar", "nat_arvore_campina", "nat_macieira", "nat_zimbro_canion", "nat_acacia_canion",
	"nat_pinheiro_pedreira", "nat_arvore_sal", "nat_salgueiro_charco", "nat_mangue", "nat_arvore_escura", "nat_arvore_brasa",
	"nat_arvore_gelo", "nat_arvore_vila", "pai_mesa_canion", "pai_rocha_salinas", "nat_arvore1", "nat_arvore2", "nat_arvore3",
	"nat_arvore4", "nat_arvore4b", "nat_arvore5", "nat_arvore6", "nat_arvore7", "nat_arvore7b", "nat_arvore7c"]
## (22/12) faixa mais curta: o quadriculado da copa meio apagada ficava muito tempo na tela
const SOME_DE := 8.0
const SOME_ATE := 10.0


static func some_perto(m: BaseMaterial3D, caminho: String) -> void:
	var nome := caminho.get_file().get_basename()
	if m != null and (nome in SOME_PERTO or nome.begins_with("nat_arvore_") or nome.begins_with("mar_")):
		m.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_DITHER
		m.distance_fade_min_distance = SOME_DE
		m.distance_fade_max_distance = SOME_ATE


static var _desbotadas := {}


## A textura com menos cor (guardada: cada textura é desbotada uma vez só).
static func textura_desbotada(tex: Texture2D, saturacao: float) -> Texture2D:
	if tex == null:
		return null
	var chave := "%s:%.2f" % [tex.resource_path if tex.resource_path != "" else str(tex.get_rid()), saturacao]
	if not _desbotadas.has(chave):
		var img := tex.get_image()
		if img == null:
			return tex
		if img.is_compressed():
			img.decompress()
		img.adjust_bcs(1.0, 1.0, saturacao)
		img.generate_mipmaps()
		_desbotadas[chave] = ImageTexture.create_from_image(img)
	return _desbotadas[chave]


static func tom_da_terra(caminho: String) -> Color:
	return TOM_DA_TERRA.get(caminho.get_file().get_basename(), Color.WHITE)


## Quanto de cor deixar na textura deste modelo (1 = como veio).
static func saturacao_de(caminho: String) -> float:
	return float(DESBOTAR.get(caminho.get_file().get_basename(), 1.0))


static func multi(parent: Node3D, caminho: String, transforms: Array, tinta: Color = Color.WHITE, max_tris: int = 0) -> Array:
	var refs: Array = []
	for k in transforms.size():
		refs.append([])
	if transforms.is_empty():
		return refs
	var arquivo := leve_de(caminho)
	if arquivo != caminho:
		max_tris = 0  # a leve já vem no tamanho certo: cortar de novo abriria os buracos que ela fecha
	var malhas := _malhas_de(arquivo)
	var tripo := caminho.begins_with("tripo/")
	var miudo := eh_miudo(caminho)
	var arvore := max_tris > 0 and caminho.get_file().begins_with("nat_arvore")
	var distantes := _malhas_de("tripo/lev_" + caminho.get_file()) if arvore and caminho.get_file() in LEVES_DE_LONGE else []
	var pesada := malhas.any(func(par): return _tris(leve(par[0], max_tris) if max_tris > 0 else par[0]) >= PESADA_TRIS)
	var bloco := ARVORE_BLOCO if arvore else (BLOCO_MIUDO if miudo else (BLOCO_PESADO if pesada else BLOCO))
	# separa as cópias em blocos pela posição
	var blocos := {}
	for k in transforms.size():
		var o: Vector3 = (transforms[k] as Transform3D).origin
		# meio bloco de deslocamento: a vila (no centro) cai inteira dentro de um bloco só
		var chave := Vector2i(floori((o.x + bloco * 0.5) / bloco), floori((o.z + bloco * 0.5) / bloco))
		if not blocos.has(chave):
			blocos[chave] = []
		blocos[chave].append(k)
	for p in malhas.size():
		var par: Array = malhas[p]
		var malha_m: Mesh = par[0]
		var perto: Mesh = null
		if max_tris > 0:
			malha_m = leve(malha_m, max_tris)
			if arvore:
				perto = leve(par[0], ARVORE_TRIS_PERTO)
				if p < distantes.size():
					malha_m = distantes[p][0]
				if _tris(perto) <= _tris(malha_m) * 1.3:
					perto = null  # o arquivo já é leve: um nível só
		if tinta != Color.WHITE or tripo:
			malha_m = _acabada(malha_m, caminho, tinta, malha_m.get_aabb(), 2.0 if perto != null else 0.0)
			if perto != null:
				perto = _acabada(perto, caminho, tinta, malha_m.get_aabb(), 1.0)
		for chave in blocos:
			var lista: Array = blocos[chave]
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.use_custom_data = perto != null
			mm.mesh = malha_m
			mm.instance_count = lista.size()
			var mm_perto: MultiMesh = null
			if perto != null:
				mm_perto = MultiMesh.new()
				mm_perto.transform_format = MultiMesh.TRANSFORM_3D
				mm_perto.use_custom_data = true
				mm_perto.mesh = perto
				mm_perto.instance_count = lista.size()
			var copias: Array = []
			for i in lista.size():
				var t: Transform3D = transforms[lista[i]] * par[1]
				copias.append(t)
				mm.set_instance_transform(i, t)
				refs[lista[i]].append([mm, i, t])
				if mm_perto != null:
					mm_perto.set_instance_transform(i, t)
					refs[lista[i]].append([mm_perto, i, t])
			var mmi := MultiMeshInstance3D.new()
			mmi.multimesh = mm
			if eh_pedra(caminho):
				marcar_pedra(mmi, caminho, malha_m, copias, [mm])
			if mm_perto != null:
				# as duas malhas só estão ligadas ao mesmo tempo na faixa da troca (mais 1 m de folga para cada lado)
				var de_perto := MultiMeshInstance3D.new()
				de_perto.multimesh = mm_perto
				de_perto.visibility_range_end = ARVORE_ATE + 1.0
				parent.add_child(de_perto)
				mmi.visibility_range_begin = ARVORE_DE - 1.0
				de_perto.set_meta("longe", mmi)
				de_perto.add_to_group("trocas")
			if miudo:
				if miudo_com_sombra(caminho):
					mmi.add_to_group("miudos_sombra")
				else:
					mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				mmi.visibility_range_end = LONGE_MIUDO
				mmi.visibility_range_end_margin = 10.0
				mmi.add_to_group("miudos")
			else:
				mmi.visibility_range_end = LONGE_GRANDE
				mmi.visibility_range_end_margin = 15.0
			# pedra some de uma vez (já fora da tela): na transição ela fica transparente e pisca
			mmi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED if eh_pedra(caminho) else GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
			parent.add_child(mmi)
	return refs


static func _malhas_de(caminho: String) -> Array:
	var tmp: Node3D = cena(caminho).instantiate()
	var malhas: Array = []
	_juntar_malhas(tmp, Transform3D.IDENTITY, malhas)
	tmp.free()
	return malhas


## A malha com os materiais do jogo (tinta do bioma e, nas do Tripo, o acabamento fosco pictórico de arte_fosca.gd: a mesma
## textura e cor, com rugosidade/especular do bioma, manchas de tom pelo mundo, cobertura por cima e escuro no pé).
## `papel` = 1 para a malha de perto e 2 para a de longe de uma troca suave; 0 = sem troca.
## A mesma peça com a mesma tinta é uma malha só na placa de vídeo, por mais grupos que o mapa tenha dela.
static func _acabada(malha: Mesh, caminho: String, tinta: Color, caixa: AABB, papel: float) -> Mesh:
	var chave := [malha.get_rid(), caminho, tinta, caixa, papel]
	var ja: Mesh = (_acabadas[chave] as WeakRef).get_ref() if _acabadas.has(chave) else null
	if ja == null:
		ja = _acabar(malha, caminho, tinta, caixa, papel)
		_acabadas[chave] = weakref(ja)
	return ja


## Fracas: a malha vai embora com o mapa que a usa.
static var _acabadas := {}


static func _acabar(malha: Mesh, caminho: String, tinta: Color, caixa: AABB, papel: float) -> Mesh:
	var saida: Mesh = malha.duplicate()
	for s in saida.get_surface_count():
		var base := saida.surface_get_material(s) as StandardMaterial3D
		if base == null:
			continue
		var m := base.duplicate() as StandardMaterial3D
		m.albedo_color = base.albedo_color.lerp(Color(tinta.r, tinta.g, tinta.b), tinta.a) * tom_da_terra(caminho)
		if saturacao_de(caminho) < 1.0:
			m.albedo_texture = textura_desbotada(m.albedo_texture, saturacao_de(caminho))
		some_perto(m, caminho)
		if not caminho.begins_with("tripo/"):
			saida.surface_set_material(s, m)
			continue
		var mf := ArteFosca.material_enfeite(m, caminho)
		ArteFosca.vegetacao(mf, caminho, caixa)
		if mf is ShaderMaterial:
			if papel > 0.0:
				mf.set_shader_parameter("troca", Vector3(ARVORE_DE, ARVORE_ATE, papel))
			if RALEIA.any(func(r): return caminho.contains(r)):
				mf.set_shader_parameter("ralo", Vector2(RALO_DE, RALO_ATE))
				mf.set_shader_parameter("pe_y", caixa.position.y)
		saida.surface_set_material(s, mf)
	return saida


## Diz a cada árvore onde fica o meio do bloco dela, que é de onde o motor mede a distância: assim o bloco inteiro troca
## de malha junto, e as duas só são desenhadas ao mesmo tempo na faixa da troca. Chamar com o mapa já assentado.
static func acertar_trocas(arvore: SceneTree) -> void:
	if DisplayServer.get_name() == "headless":
		return
	for perto in arvore.get_nodes_in_group("trocas"):
		var base: Transform3D = perto.global_transform
		var meio: Vector3 = base * (perto as MultiMeshInstance3D).get_aabb().get_center()
		for mmi in [perto, perto.get_meta("longe")]:
			var mm: MultiMesh = mmi.multimesh
			for i in mm.instance_count:
				var d: Vector3 = meio - base * mm.get_instance_transform(i).origin
				mm.set_instance_custom_data(i, Color(d.x, d.y, d.z, 0.0))


## Guarda no nó o que scripts/pedras.gd precisa: os transforms de cada cópia e os MultiMesh que as mostram.
static func marcar_pedra(no: Node, caminho: String, malha_m: Mesh, copias: Array, mms: Array) -> void:
	no.set_meta("modelo", caminho)
	no.set_meta("malha", malha_m)
	no.set_meta("copias", copias)
	no.set_meta("mms", mms)
	no.add_to_group("pedras")


static var _leves := {}
## Cada nível de detalhe tem a metade do anterior: a malha que passa do limite até este tanto fica cheia, em vez de perder
## metade da peça para economizar um quinto.
const FOLGA := 1.25


static func _tris(malha: Mesh) -> int:
	var n := 0
	for s in malha.get_surface_count():
		var sup := RenderingServer.mesh_get_surface(malha.get_rid(), s)
		n += int(sup.get("index_count", 0)) / 3
	return n


## Versão mais leve da malha, com uns `max_tris` triângulos por superfície (ver FOLGA): usa os níveis de
## detalhe (LOD) que a Godot gera ao importar o .glb. Para enfeites repetidos aos milhares (MultiMesh),
## onde o LOD automático não vale para cada cópia.
static func leve(malha: Mesh, max_tris: int) -> Mesh:
	var chave := [chave_malha(malha), max_tris]
	if _leves.has(chave):
		return _leves[chave]
	var saida := ArrayMesh.new()
	var mudou := false
	for s in malha.get_surface_count():
		var arrays := malha.surface_get_arrays(s)
		var sup := RenderingServer.mesh_get_surface(malha.get_rid(), s)
		var melhor: PackedByteArray = PackedByteArray()
		var largo16: bool = int(sup.get("vertex_count", 0)) <= 65535
		var por_indice := 2 if largo16 else 4
		if arrays[Mesh.ARRAY_INDEX] != null and (arrays[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3 > max_tris * FOLGA:
			for l in sup.get("lods", []):
				var dados: PackedByteArray = l["index_data"]
				if dados.size() / por_indice / 3 <= max_tris and (melhor.is_empty() or dados.size() > melhor.size()):
					melhor = dados
			if melhor.is_empty() and not sup.get("lods", []).is_empty():
				# nenhum nível cabe no limite: fica com o mais leve
				for l in sup["lods"]:
					var dados2: PackedByteArray = l["index_data"]
					if melhor.is_empty() or dados2.size() < melhor.size():
						melhor = dados2
		if not melhor.is_empty():
			var idx := PackedInt32Array()
			var n := melhor.size() / por_indice
			idx.resize(n)
			for i in n:
				idx[i] = melhor.decode_u16(i * 2) if largo16 else melhor.decode_u32(i * 4)
			_so_os_usados(arrays, idx)
			mudou = true
		# comprimida na memória da placa como o arquivo importado já vem (a cópia solta ocupava o dobro)
		var bits: int = (malha as ArrayMesh).surface_get_format(s) & Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES if malha is ArrayMesh else 0
		saida.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, bits)
		saida.surface_set_material(s, malha.surface_get_material(s))
	if not mudou:
		saida = malha  # já cabia no limite: não precisa de cópia
	_leves[chave] = saida
	return saida


## O que identifica uma malha: o lugar dela no arquivo. O RID não serve: um .glb que ninguém segura sai da memória e volta
## com outro, e cada monstro ou peça posta no mapa ganhava a sua própria cópia na placa de vídeo.
static func chave_malha(malha: Mesh) -> Variant:
	return malha.resource_path if malha.resource_path != "" else malha.get_rid()


## Troca os índices de `a` por `idx` e joga fora os vértices que nenhum triângulo usa mais (o nível de detalhe da importação
## aponta para os vértices da malha cheia).
static func _so_os_usados(a: Array, idx: PackedInt32Array) -> void:
	var total: int = (a[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
	var novo := PackedInt32Array()
	novo.resize(total)
	novo.fill(-1)
	var velhos := PackedInt32Array()
	for i in idx.size():
		var v := idx[i]
		if novo[v] < 0:
			novo[v] = velhos.size()
			velhos.append(v)
		idx[i] = novo[v]
	a[Mesh.ARRAY_INDEX] = idx
	for t in Mesh.ARRAY_INDEX:
		if a[t] == null or a[t].is_empty():
			continue
		var de = a[t]
		var por: int = de.size() / total  # tangentes, ossos e pesos têm mais de um valor por vértice
		var para = de.duplicate()
		para.resize(velhos.size() * por)
		if por == 1:
			for i in velhos.size():
				para[i] = de[velhos[i]]
		else:
			for i in velhos.size():
				for j in por:
					para[i * por + j] = de[velhos[i] * por + j]
		a[t] = para


static func _juntar_malhas(n: Node, t: Transform3D, saida: Array) -> void:
	var tt := t
	if n is Node3D:
		tt = t * (n as Node3D).transform
	if n is MeshInstance3D and (n as MeshInstance3D).mesh != null:
		saida.append([(n as MeshInstance3D).mesh, tt])
	for c in n.get_children():
		_juntar_malhas(c, tt, saida)
