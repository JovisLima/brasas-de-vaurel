## Mede, sem tela, se as animações estão fluidas: emenda dos laços, tranco nas trocas e pé que desliza.
## Cada boneco segue o mesmo roteiro que o jogo manda (parado, andar, correr, golpe, dano, morte...).
## godot --headless --path . --fixed-fps 60 res://tests/auditoria_fluidez.tscn -- <criaturas|gente|jogador|lacos> [filtro]
## Saída em linhas separadas por ";" (tudo em frações da altura do corpo, para comparar grandes e pequenos):
##   LACO;quem;clipe;duracao;emenda  = quanto a velocidade das juntas muda na volta do laço contra o pior quadro do meio
##   FASE;quem;fase;tranco;passo     = maior mudança de velocidade num quadro (tranco) e maior passo de uma junta (% da altura)
##   PE;quem;fase;vel;desliza;pct    = velocidade do corpo, a do pé apoiado (m/s) e a razão em %
extends Node3D

const InimigoTripo = preload("res://scripts/inimigo_tripo.gd")
const EnemyScript = preload("res://scripts/enemy.gd")
const Modelos = preload("res://scripts/modelos.gd")
const Tripo = preload("res://scripts/tripo.gd")
const VJ = preload("res://scripts/visual_jogador.gd")
const Equipamento = preload("res://scripts/equipamento.gd")
const Corpo = preload("res://scripts/corpo.gd")
const Moradores = preload("res://scripts/moradores.gd")
const QPS := 60.0

## Um boneco medido.
class Ator:
	var nome := ""
	var raiz: Node3D  # anda no mundo
	var ref: Node3D  # espaço em que se mede o corpo (vira com ele)
	var sk: Skeleton3D
	var altura := 1.7
	var vel := 0.0
	var modelo
	var pes: Array = []  # [osso, ponto no espaço do osso]
	var p1: PackedVector3Array = []
	var p2: PackedVector3Array = []
	var pe_ant: Array = []
	var pe_min: Array = []
	var tranco := 0.0
	var tranco_q := -1
	var tranco_osso := ""
	var passo := 0.0
	var historico: Array = []  # [pé -> posição no mundo] por quadro da fase
	var quadro := 0
	var pose: PackedVector3Array = []
	var pose_pes: Array = []

var atores: Array = []


func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	var modo := a[0] if a.size() > 0 else "criaturas"
	var filtro := a[1].split(",") if a.size() > 1 else PackedStringArray()
	seed(11)
	var chao := StaticBody3D.new()
	var f := CollisionShape3D.new()
	f.shape = WorldBoundaryShape3D.new()
	chao.add_child(f)
	add_child(chao)
	match modo:
		"criaturas":
			await _criaturas(filtro)
		"gente":
			await _gente()
		"jogador":
			await _jogador(filtro)
		"lacos":
			_lacos()
	print("AUDITORIA OK")
	get_tree().quit()


# ---------------------------------------------------------------- medida

func _entrar(at: Ator, nomes_pes: Array) -> void:
	for n in nomes_pes:
		var i: int = at.sk.find_bone(n)
		if i >= 0:
			# gente: a junta dos dedos; criatura: o ponto mais baixo da pata (o Casco de Coral tem osso de pata sem pata)
			var p := Vector3.ZERO if String(n).ends_with("ToeBase") else _ponta(at, i)
			if p != Vector3.INF:
				at.pes.append([i, p])
	at.pe_min.resize(at.pes.size())
	at.sk.skeleton_updated.connect(func():
		at.pose = PackedVector3Array()
		var t: Transform3D = at.ref.global_transform.affine_inverse() * at.sk.global_transform
		for i in at.sk.get_bone_count():
			at.pose.append(t * at.sk.get_bone_global_pose(i).origin / at.altura)
		at.pose_pes = []
		for p in at.pes:
			at.pose_pes.append(at.sk.global_transform * (at.sk.get_bone_global_pose(p[0]) * (p[1] as Vector3))))
	atores.append(at)


## Ponta do pé: o vértice mais baixo dos que seguem este osso, no espaço dele.
func _ponta(at: Ator, osso: int) -> Vector3:
	var melhor := Vector3.INF
	var baixo := INF
	for mi in at.sk.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		if m.skin == null or m.mesh == null:
			continue
		var bind := -1
		for b in m.skin.get_bind_count():
			if m.skin.get_bind_bone(b) == osso or String(m.skin.get_bind_name(b)) == at.sk.get_bone_name(osso):
				bind = b
		if bind < 0:
			continue
		var arr := m.mesh.surface_get_arrays(0)
		var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var bo = arr[Mesh.ARRAY_BONES]
		var we = arr[Mesh.ARRAY_WEIGHTS]
		if bo == null or v.is_empty():
			continue
		var n: int = bo.size() / v.size()
		var tb := m.skin.get_bind_pose(bind)
		var g := at.sk.get_bone_global_rest(osso)
		var cima: Transform3D = at.ref.global_transform.affine_inverse() * at.sk.global_transform * g
		for i in v.size():
			for k in n:
				if bo[i * n + k] == bind and we[i * n + k] > 0.6:
					var local := tb * v[i]
					var y := (cima * local).y
					if y < baixo:
						baixo = y
						melhor = local
	return melhor


func _zerar() -> void:
	for at in atores:
		at.tranco = 0.0
		at.passo = 0.0
		at.quadro = 0
		at.historico = []


## Roda `seg` segundos e imprime as medidas da fase. `pe`: mede o pé apoiado.
func _fase(nome: String, seg: float, pe: bool = false, cada: Callable = Callable()) -> void:
	_zerar()
	for q in int(seg * QPS):
		if cada.is_valid():
			cada.call(q)
		for at in atores:
			if at.vel != 0.0:
				at.raiz.global_position += -at.raiz.global_basis.z.normalized() * at.vel / QPS
		await get_tree().process_frame
		for at in atores:
			_medir(at)
	for at in atores:
		print("FASE;%s;%s;%.2f;%.2f;q%d;%s" % [at.nome, nome, at.tranco * 100.0, at.passo * 100.0, at.tranco_q, at.tranco_osso])
		if pe:
			_deslize(at, nome)


func _medir(at: Ator) -> void:
	if at.pose.is_empty():
		return
	if at.p1.size() == at.pose.size() and at.p2.size() == at.pose.size():
		for i in at.pose.size():
			var v := at.pose[i] - at.p1[i]
			var ac := (v - (at.p1[i] - at.p2[i])).length()
			if ac > at.tranco:
				at.tranco = ac
				at.tranco_q = at.quadro
				at.tranco_osso = at.sk.get_bone_name(i)
			at.passo = maxf(at.passo, v.length())
	at.p2 = at.p1
	at.p1 = at.pose
	at.quadro += 1
	at.historico.append(at.pose_pes)


## Pé apoiado: a ponta até 1,5% da altura acima do ponto mais baixo dela na fase. Só a segunda metade (já no ritmo).
func _deslize(at: Ator, nome: String) -> void:
	var h: Array = at.historico.slice(at.historico.size() / 2)
	var soma := 0.0
	var n := 0
	for k in at.pes.size():
		var chao := INF
		for q in h:
			chao = minf(chao, (q[k] as Vector3).y)
		for i in range(1, h.size()):
			var a: Vector3 = h[i - 1][k]
			var b: Vector3 = h[i][k]
			if maxf(a.y, b.y) < chao + at.altura * 0.015:
				soma += Vector2(b.x - a.x, b.z - a.z).length() * QPS
				n += 1
	if n > 0:
		var v := soma / n
		print("PE;%s;%s;%.2f;%.2f;%d" % [at.nome, nome, at.vel, v, roundi(100.0 * v / maxf(at.vel, 0.01))])


# ---------------------------------------------------------------- criaturas

func _criaturas(filtro: PackedStringArray) -> void:
	var nomes: Array = []
	for k in InimigoTripo.TIPOS:
		nomes.append(k)
	for k in InimigoTripo.VARIANTES:
		nomes.append(k)
	var i := 0
	for k in nomes:
		if not filtro.is_empty() and not k in filtro:
			continue
		var kd: Dictionary = EnemyScript.KINDS.get(k, {"escala": 1.0, "vel": Vector2(1.6, 5.4), "preparo": 0.3})
		var no := Node3D.new()
		add_child(no)
		no.position = Vector3(i * 12.0, 0, 0)
		i += 1
		var preparo := float(kd["preparo"])
		var chefe := bool(kd.get("chefe", false))
		preparo = maxf(preparo, preload("res://scripts/combate.gd").PREPARO_COLOSSO if chefe else EnemyScript.PREPARO_MIN)
		var m = InimigoTripo.criar(no, k, float(kd["escala"]), preparo)
		if not m.animado():
			print("SEMCLIPE;%s;modo %d" % [k, int(m._d["modo"])])
			no.queue_free()
			continue
		var at := Ator.new()
		at.nome = k
		at.raiz = no
		at.ref = m
		at.modelo = m
		at.altura = m.altura
		at.sk = m.malha.get_node(m.malha.skeleton)
		at.set_meta("vel", kd["vel"])
		at.set_meta("preparo", preparo)
		var pes: Array = []
		for b in at.sk.get_bone_count():
			var n := at.sk.get_bone_name(b)
			var ultimo := true
			for c in at.sk.get_bone_count():
				if at.sk.get_bone_parent(c) == b and (at.sk.get_bone_name(c).begins_with("pata") or at.sk.get_bone_name(c).begins_with("pe")):
					ultimo = false
			if (n.begins_with("pata") or n.begins_with("pe_") or n.begins_with("pe1") or n.begins_with("pe2")) and ultimo:
				pes.append(n)
		_entrar(at, pes if int(m._d["modo"]) not in [2, 3] else [])
	for at in atores:
		at.modelo.acao("parado")
	await _fase("assentar", 0.5)
	await _fase("parado", 3.0)
	for at in atores:
		at.vel = (at.get_meta("vel") as Vector2).x * 0.5
		at.modelo.acao("andar")
	await _fase("sair andando", 0.6)
	await _fase("andar devagar", 2.5, true)
	for at in atores:
		at.vel = (at.get_meta("vel") as Vector2).y
	await _fase("acelerar", 0.8)
	await _fase("vel de caça", 3.0, true)
	for at in atores:
		at.vel = 0.0
		at.modelo.acao("atacar")
	await _fase("golpe", 0.7)
	# acabou o preparo: o jogo volta a andar atrás do alvo com o golpe ainda no fim
	for at in atores:
		at.vel = (at.get_meta("vel") as Vector2).y
	await _fase("anda no fim do golpe", 0.5, true, func(_q):
		for at in atores:
			at.modelo.acao("andar"))
	await _fase("volta a andar", 1.2, false, func(_q):
		for at in atores:
			at.modelo.acao("andar"))
	# como no jogo (Enemy.reagir): o colosso apanha sem parar de andar; os outros freiam, sentem e arrancam de novo
	var colossos := atores.filter(func(at: Ator) -> bool: return EnemyScript.KINDS.get(at.nome, {}).has("chefe"))
	await _fase("apanhando andando", 5.0, true, func(q):  # passos inteiros: em menos tempo o pé no ar conta como apoiado
		for at in atores:
			if at in colossos and q % 24 == 0:
				at.modelo.acao("dano_andando")
			at.modelo.acao("andar"))
	for at in atores:
		if not at in colossos:
			at.modelo.acao("dano")
			at.vel *= EnemyScript.FREIO_DANO
	await _fase("dano", EnemyScript.DANO_TEMPO, false, func(q):
		for at in atores:
			if q > 0:
				at.modelo.acao("andar"))
	for at in atores:
		at.vel = (at.get_meta("vel") as Vector2).y
	await _fase("volta do dano", 1.0, false, func(_q):
		for at in atores:
			at.modelo.acao("andar"))
	for at in atores:
		at.vel = 0.0
		at.modelo.acao("parado")
	await _fase("parar", 0.8)
	for at in atores:
		at.modelo.morrer()
	await _fase("morrer", 2.4)


# ---------------------------------------------------------------- gente da vila

func _gente() -> void:
	var i := 0
	for arq in DirAccess.get_files_at("res://assets/modelos/tripo"):
		if not arq.begins_with("npc_") or not (arq.ends_with(".glb") or arq.ends_with(".glb.import")):
			continue
		arq = arq.trim_suffix(".import").trim_suffix(".glb")
		if arq == "npc_tobias_pernas" or atores.any(func(a): return a.nome == arq):
			continue
		var no := Node3D.new()
		add_child(no)
		no.position = Vector3(i * 12.0, 0, 0)
		i += 1
		var at := Ator.new()
		at.nome = arq
		at.raiz = no
		at.ref = no
		at.altura = 1.7
		var perfil: Dictionary = Moradores.PERFIS["adulto"]
		for g in Moradores.GENTE:
			if g[4] == arq:
				at.altura = float(g[2])
				perfil = Moradores.PERFIS[g[5]]
		at.set_meta("vel", Vector2(float(perfil["vel"]), float(perfil.get("vel_corre", 2.6))))
		at.modelo = Tripo.personagem(no, arq, at.altura)
		at.sk = Tripo._esqueleto(at.modelo)
		if at.sk == null:
			print("SEMCLIPE;", arq)
			continue
		var pes: Array = []
		for b in at.sk.get_bone_count():
			if at.sk.get_bone_name(b).ends_with("ToeBase"):
				pes.append(at.sk.get_bone_name(b))
		_entrar(at, pes)
	await _fase("assentar", 0.5)
	await _fase("parado", 6.0)
	await _tocar_gente("walk", 0, "sair andando", 0.6, false)
	await _tocar_gente("walk", 0, "andar", 3.0, true)
	await _tocar_gente("run", 1, "sair correndo", 0.6, false)
	await _tocar_gente("run", 1, "correr", 3.0, true)
	await _tocar_gente("idle", -1, "parar", 0.8, false)
	for par in [["attack", 1.2], ["apanhar", 0.8], ["falar", 1.5], ["idle", 0.6], ["death", 2.6], ["levantar", 1.7], ["idle", 0.8]]:
		for at in atores:
			Modelos.tocar(at.modelo, par[0])
		await _fase(par[0], par[1])


func _tocar_gente(anim: String, qual: int, fase: String, seg: float, pe: bool) -> void:
	for at in atores:
		at.vel = 0.0 if qual < 0 else (at.get_meta("vel") as Vector2)[qual]
	await _fase(fase, seg, pe, func(_q):
		for at in atores:
			Modelos.tocar(at.modelo, anim))


# ---------------------------------------------------------------- jogador

func _jogador(filtro: PackedStringArray) -> void:
	var armas := ["machado_madeira", "martelo_pedra", "lanca_sal", "lamina_sino", "maca_fonte", "cetro_brasa_negra", "maos"]
	var i := 0
	for sexo in ["m", "f"]:
		for arma in armas:
			if sexo == "f" and arma not in ["machado_madeira", "lanca_sal"]:
				continue
			if not filtro.is_empty() and not arma in filtro:
				continue
			var raiz := CharacterBody3D.new()
			add_child(raiz)
			raiz.position = Vector3(i * 6.0, 0, 0)
			i += 1
			var visual := Node3D.new()
			raiz.add_child(visual)
			var m := VJ.montar(visual, VJ.normalizar({"sexo": sexo, "cabelo": "cabelo_03" if sexo == "m" else "cabelo_08", "cor": "castanho", "pele": "pele2"}), 1.85)
			var punho := Equipamento.punho(m)
			if arma != "maos":
				Equipamento.arma(punho, arma)
			var c = Corpo.montar(m, raiz, punho)
			c.set_arma(arma)
			var at := Ator.new()
			at.nome = "%s_%s" % [sexo, arma]
			at.raiz = raiz
			at.ref = visual
			at.altura = 1.85
			at.modelo = c
			at.sk = c._sk
			_entrar(at, [at.sk.get_bone_name(c._o["LeftToeBase"]), at.sk.get_bone_name(c._o["RightToeBase"])])
	await _fase("assentar", 0.6)
	await _fase("parado", 3.0)
	for v in [[1.5, "andar 1,5"], [2.5, "lento 2,5"], [5.0, "correr 5,0"], [7.0, "disparar 7,0"]]:
		_vel(v[0])
		await _fase("entrar em " + v[1], 0.5)
		await _fase(v[1], 2.5, true)
	_vel(0.0)
	await _fase("parar da corrida", 0.8)
	_vel(5.0)
	await _fase("arrancar", 0.8)
	_vel(0.0)
	await _fase("parar", 0.8)
	for g in 3:
		await _golpe("golpe %d parado" % (g + 1), 0.45)
	await _fase("volta à guarda", 1.2)
	_vel(5.0)
	await _fase("arrancar 2", 0.8)
	for g in 3:
		await _golpe("golpe %d correndo" % (g + 1), 0.45)
	await _fase("volta ao correr", 1.0)
	for at in atores:
		at.modelo.rolando = 0.4
		at.vel = 9.0
	await _fase("esquiva", 0.4)
	_vel(5.0)
	await _fase("sair da esquiva", 0.6)
	_vel(0.0)
	await _fase("parar 2", 0.8)
	for at in atores:
		at.modelo.rolando = 0.4
		at.vel = 9.0
	await _fase("esquiva parado", 0.4)
	_vel(0.0)
	await _fase("sair da esquiva parado", 0.8)
	await _fase("carregar golpe", 0.8, false, func(q):
		for at in atores:
			at.modelo.carga = clampf(q / 36.0, 0.0, 1.0))
	for at in atores:
		at.modelo.carga = 0.0
		at.modelo.golpear(true)
	await _fase("golpe carregado", 0.7)
	await _fase("volta do carregado", 0.8)
	for at in atores:
		at.modelo.golpear(false, true)
	await _fase("habilidade", 0.8)
	await _fase("volta da habilidade", 0.8)
	for at in atores:
		at.modelo.golpear(false, false, "orbe_profano")
	await _fase("conjurar", 0.95)
	await _fase("volta do conjurar", 0.8)
	for at in atores:
		at.modelo.movimento(Corpo.CLIPE_SALTO)
	_vel(11.6)
	await _fase("salto", 0.6)
	_vel(0.0)
	await _fase("sair do salto", 0.8)
	for at in atores:
		at.modelo.escalando = true
	await _fase("entrar na escalada", 0.5)
	await _fase("escalar", 2.5)
	for at in atores:
		at.modelo.escalando = false
		at.modelo.movimento(Corpo.CLIPE_TOPO)
	await _fase("chegar no alto", 1.0)
	await _fase("sair da escalada", 0.8)
	for at in atores:
		at.modelo.montado = true
	await _fase("montar", 0.8)
	_vel(10.0)
	await _fase("galopar montado", 1.5)
	_vel(0.0)
	for at in atores:
		at.modelo.montado = false
	await _fase("desmontar", 0.8)
	for at in atores:
		at.modelo.morrer()
	await _fase("cair morto", 2.4)
	for at in atores:
		at.modelo.levantar()
	await _fase("levantar", 1.6)
	for at in atores:
		at.modelo.susto(at.raiz.global_basis.z, 0.8)
	await _fase("levar dano", 0.6)
	for g in [["beber", 1.25], ["obra", 1.35], ["reergue", 1.5], ["reergue_puxa", 0.75], ["", 0.8], ["pesca_lanca", 0.95],
			["pesca_espera", 5.0], ["pesca_fisgou", 0.8], ["pesca_puxa", 1.6], ["", 0.8], ["pesca_lanca", 1.5], ["pesca_recolhe", 0.65]]:
		if g[0] == "":
			await _fase("voltar do gesto", g[1])
			continue
		for at in atores:
			if at.modelo.acao != g[0]:
				at.modelo.agir(g[0], at.raiz.global_position + at.raiz.global_basis.z * (4.0 if g[0].begins_with("pesca") else 0.72))
		await _fase("gesto " + g[0], g[1])
		if g[0] in ["beber", "obra"]:
			await _fase("voltar de " + g[0], 0.8)
	_vel(5.0)
	await _fase("arrancar 3", 0.8)
	for at in atores:
		at.modelo.agir("beber")
	await _fase("beber correndo", 1.25)
	await _fase("voltar de beber correndo", 0.8)
	_vel(0.0)


func _vel(v: float) -> void:
	for at in atores:
		at.vel = v


func _golpe(nome: String, seg: float) -> void:
	for at in atores:
		at.modelo.golpear()
	await _fase(nome, seg)


# ---------------------------------------------------------------- laços

## Emenda: a mudança de velocidade das juntas na volta do laço contra o maior valor no meio do clipe.
func _lacos() -> void:
	for arq in DirAccess.get_files_at("res://assets/modelos/tripo"):
		if not arq.ends_with(".glb.import"):
			continue
		arq = arq.trim_suffix(".import")
		var n: Node3D = load("res://assets/modelos/tripo/" + arq).instantiate()
		var ap: AnimationPlayer = InimigoTripo._achar_ap(n)
		var sk := Tripo._esqueleto(n)
		if ap == null or sk == null:
			n.free()
			continue
		add_child(n)
		var alto := 0.0
		for i in sk.get_bone_count():
			alto = maxf(alto, (sk.global_transform * sk.get_bone_global_rest(i).origin).y)
		ap.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
		for clipe in ap.get_animation_list():
			var an := ap.get_animation(clipe)
			if an.length < 0.2:
				continue
			var laco: bool = clipe in ["parado", "andar", "correr", "Walking", "Walking_Woman", "Running", "climbing_up_wall"] or clipe in preload("res://scripts/vida_npc.gd").LACOS
			ap.play(clipe)
			var k := int(round(an.length * 30.0))
			var poses: Array = []
			for q in k + 1:
				ap.seek(minf(q / 30.0, an.length), true)
				var p := PackedVector3Array()
				for i in sk.get_bone_count():
					p.append(sk.global_transform * sk.get_bone_global_pose(i).origin / alto)
				poses.append(p)
			var pior := 0.0
			var pior_q := 0
			var parado := 0
			for q in range(1, k):
				var ac := 0.0
				var mexe := 0.0
				for i in sk.get_bone_count():
					ac = maxf(ac, (poses[q + 1][i] - 2.0 * poses[q][i] + poses[q - 1][i]).length())
					mexe = maxf(mexe, (poses[q][i] - poses[q - 1][i]).length())
				if ac > pior:
					pior = ac
					pior_q = q
				if mexe < 0.0002:
					parado += 1
			var emenda := 0.0
			var salto := 0.0
			if laco:
				for i in sk.get_bone_count():
					var quadril := i == 0
					var fim: Vector3 = poses[k][i] - poses[k - 1][i]
					var ini: Vector3 = poses[1][i] - poses[0][i]
					if quadril and (arq.begins_with("jog_")):
						continue
					emenda = maxf(emenda, (ini - fim).length())
					salto = maxf(salto, (poses[k][i] - poses[0][i]).length())
			print("LACO;%s;%s;%.2f;%s;emenda %.2f;salto %.2f;pior %.2f em %.2fs;congelado %d%%" % [arq.trim_suffix(".glb"), clipe, an.length, "laco" if laco else "uma", emenda * 100.0, salto * 100.0, pior * 100.0, pior_q / 30.0, 100 * parado / maxi(k, 1)])
		n.free()
