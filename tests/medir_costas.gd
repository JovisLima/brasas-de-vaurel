## Mede o relevo das costas dos corpos do jogador (o que Equipamento.nas_costas usa para encostar as armas) e o escreve
## como a tabela RELEVO de scripts/costas.gd. Refazer quando os corpos, as roupas ou as armaduras mudarem:
##   godot --headless --path . --fixed-fps 30 res://tests/medir_costas.tscn [-- confere]
## Cada casa guarda quantos cm atrás do nó das costas a pele, a roupa ou a armadura chega, no quadro do meio de parado
## e andando; os braços ficam de fora. Com "confere", em vez da tabela, diz quanto cada arma guardada entra no corpo de
## verdade, ombros e cabeça incluídos (cm, no pior quadro e no do meio), também correndo.
extends Node3D

const VJ = preload("res://scripts/visual_jogador.gd")
const Equipamento = preload("res://scripts/equipamento.gd")
const Corpo = preload("res://scripts/corpo.gd")
const Visuais = preload("res://scripts/visuais.gd")
const Costas = preload("res://scripts/costas.gd")

const DE_FORA := ["Arm", "ForeArm", "Hand", "Leg", "Foot", "Toe", "Shoulder"]
const DE_FORA_CONFERE := ["ForeArm", "Hand", "Leg", "Foot", "Toe"]
const ESTADOS := {"parado": 0.0, "andando": 2.2, "correndo": 5.0}
const VAZIO := -99.0

var bonecos := []
var confere := "confere" in OS.get_cmdline_user_args()


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	RenderingServer.render_loop_enabled = false  # só contas: sem quadros
	var x := 0.0
	for sexo in ["m", "f"]:
		for arm in ["nenhuma"] + (["couraca_ferro"] if confere else Game.ARMORS.keys() + Game.TRAJES.keys() + Visuais.CONJUNTOS.keys()):
			if arm == "nenhuma" and bonecos.any(func(b): return b["sexo"] == sexo and b["arm"] == arm):
				continue
			var raiz := Node3D.new()
			raiz.position.x = x
			x += 3.0
			add_child(raiz)
			var m := VJ.montar(raiz, VJ.normalizar({"sexo": sexo, "cabelo": "cabelo_03", "cor": "castanho", "pele": "pele2"}), 1.85)
			var punho := Equipamento.punho(m)
			Equipamento.arma(punho, "machado_madeira")
			if arm != "nenhuma":
				Equipamento.armadura(m, arm)
			var c = Corpo.montar(m, raiz, punho)
			c.set_arma("machado_madeira")
			var b := {"sexo": sexo, "arm": arm, "raiz": raiz, "c": c, "malhas": _malhas(c, m), "quadros": []}
			(c._sk as Skeleton3D).skeleton_updated.connect(func():
				b["quadro"] = Costas.de(c).quadro()
				b["agora"] = range(c._sk.get_bone_count()).map(func(i): return c._sk.get_bone_global_pose(i)))
			bonecos.append(b)
	for e in ESTADOS:
		if e == "correndo" and not confere:
			continue
		var t := 0.0
		var n := 0
		while t < 2.4:
			await get_tree().process_frame
			t += get_process_delta_time()
			n += 1
			for b in bonecos:
				b["raiz"].position.z -= ESTADOS[e] * get_process_delta_time()
				if t > 1.2 and n % 12 == 0:
					_somar(b)
	if confere:
		_conferir()
		get_tree().quit()
		return
	var final := {}
	for b in bonecos:
		var g := _nova()
		for i in g.size():
			var vs: Array = b["quadros"].map(func(q): return q[i])
			vs.sort()
			g[i] = vs[vs.size() / 2]
		# casa por onde nenhum vértice passou, no meio das outras: a média delas
		var cheia := g.duplicate()
		for i in range(Costas.COLUNAS, g.size() - Costas.COLUNAS):
			var ao_lado := [g[i - 1], g[i + 1], g[i - Costas.COLUNAS], g[i + Costas.COLUNAS]].filter(func(v): return v != VAZIO)
			if ao_lado.size() >= 3:
				var media: float = ao_lado.reduce(func(a, v): return a + v, 0.0) / ao_lado.size()
				cheia[i] = maxf(g[i], media - 2.0)
		g = cheia
		final["%s %s" % [b["sexo"], b["arm"]]] = g
	print("const RELEVO := {")
	for k in final:
		var t := ""
		for v in final[k]:
			t += "." if v == VAZIO else Costas.CIFRA[clampi(roundi(v) + 20, 0, Costas.CIFRA.length() - 1)]
		print('\t"%s": "%s",' % [k, t])
	print("}")
	get_tree().quit()


func _conferir() -> void:
	for b in bonecos:
		for id in Game.WEAPONS:
			var g = Equipamento.nas_costas(b["c"], id)
			if g == null:
				continue
			var fundos := []
			for q in b["quadros"]:
				var fundo := 0.0
				for p: Node3D in g.get_children():
					for v in p.transform * Costas._pontos(p, id):
						var k := Costas._casa(v)
						# abaixo dos ombros, dos lados, há só os braços, que balançam
						if k >= 0 and q[k] != VAZIO and v.y > -0.4 and (v.y > Costas.OMBROS or absf(v.x) < 0.12):
							fundo = maxf(fundo, q[k] + v.z * 100.0)
				fundos.append(fundo)
			fundos.sort()
			print("%s, %s, %s: entra %.1f cm no pior quadro, %.1f no do meio" % [b["sexo"], b["arm"], id, fundos[-1], fundos[fundos.size() / 2]])
			g.get_parent().remove_child(g)
			g.free()


func _nova() -> PackedFloat32Array:
	var g := PackedFloat32Array()
	g.resize(Costas.LINHAS * Costas.COLUNAS)
	g.fill(VAZIO)
	return g


## De cada malha presa ao esqueleto, os pontos do tronco e da cabeça com os ossos e os pesos deles.
func _malhas(c, m: Node3D) -> Array:
	var r := []
	var sk: Skeleton3D = c._sk
	for mi: MeshInstance3D in m.find_children("*", "MeshInstance3D", true, false):
		if mi.skin == null or not mi.visible or mi.mesh == null:
			continue
		var bind := []
		var fora := []
		for i in mi.skin.get_bind_count():
			var o := mi.skin.get_bind_bone(i)
			if o < 0:
				o = sk.find_bone(mi.skin.get_bind_name(i))
			bind.append([o, mi.skin.get_bind_pose(i)])
			var nm := sk.get_bone_name(o)
			fora.append((DE_FORA_CONFERE if confere else DE_FORA).any(func(f): return nm.ends_with(f) or nm.contains("Hand")))
		var pontos := []
		var lados := []  # as arestas compridas: nelas, o relevo se mede também no meio
		for s in mi.mesh.get_surface_count():
			var a := mi.mesh.surface_get_arrays(s)
			var vs: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
			var bs = a[Mesh.ARRAY_BONES]
			var ws = a[Mesh.ARRAY_WEIGHTS]
			if bs == null:
				continue
			var por: int = bs.size() / vs.size()
			var novo := {}
			for i in vs.size():
				var p := []
				var braco := 0.0
				for k in por:
					var w: float = ws[i * por + k]
					if w > 0.02:
						p.append([bs[i * por + k], w])
						if fora[bs[i * por + k]]:
							braco += w
				if braco < 0.5:
					novo[i] = pontos.size()
					pontos.append([vs[i], p])
			var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX]
			for i in range(0, ix.size(), 3):
				for k in 3:
					var de := ix[i + k]
					var ate := ix[i + (k + 1) % 3]
					if novo.has(de) and novo.has(ate) and vs[de].distance_to(vs[ate]) * c._k > 0.03:
						lados.append([novo[de], novo[ate]])
		r.append([lados, bind, pontos])
	return r


func _somar(b: Dictionary) -> void:
	var g := _nova()
	b["quadros"].append(g)
	var poses: Array = b["agora"]
	# do esqueleto para o nó das costas (que lê a pose do esqueleto: aqui, dentro do skeleton_updated)
	var ate: Transform3D = b["quadro"].affine_inverse()
	for m in b["malhas"]:
		var ts := []
		for q in m[1]:
			ts.append(ate * (poses[q[0]] as Transform3D) * (q[1] as Transform3D))
		var onde := PackedVector3Array()
		for p in m[2]:
			var v := Vector3.ZERO
			var soma := 0.0
			for k in p[1]:
				v += (ts[k[0]] as Transform3D) * (p[0] as Vector3) * float(k[1])
				soma += k[1]
			onde.append(v / soma)
			_por(g, onde[-1])
		for l in m[0]:
			_por(g, onde[l[0]].lerp(onde[l[1]], 0.33))
			_por(g, onde[l[0]].lerp(onde[l[1]], 0.67))


func _por(g: PackedFloat32Array, v: Vector3) -> void:
	var casa := Vector2i(((Vector2(v.x, v.y) - Costas.DE) / Costas.CASA).floor())
	if v.z < 0.0 and casa == casa.clamp(Vector2i.ZERO, Vector2i(Costas.COLUNAS - 1, Costas.LINHAS - 1)):
		var i := casa.y * Costas.COLUNAS + casa.x
		g[i] = maxf(g[i], -v.z * 100.0)
