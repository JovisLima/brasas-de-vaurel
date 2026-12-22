# Ferramentas para pôr esqueleto e animação nos modelos do Tripo (que vêm sem esqueleto).
#
# Fluxo de cada criatura (ver rig_criaturas.py):
#   1. importar(glb)              -> malha única, olhando para -Y (Blender), pés em z = 0
#   2. Grafo(malha)               -> cópia remalhada em voxels (fechada e conectada) para medir
#                                    distâncias pela superfície
#   3. tracar(ponta, ...)         -> linha central de um membro, da ponta (pé, garra, cabeça) até o
#                                    corpo, pelas faixas de distância geodésica
#   4. criar_armadura(ossos)      -> ossos com nomes em português (corpo, pata_e1_a...)
#   5. pesar(malha, arm)          -> pesos pelo calor dos ossos na cópia fechada, passados para a
#                                    malha original (mais estável que direto na malha do Tripo)
#   6. Animador / amostrar(...)   -> ações por código (parado, andar, atacar, dano, morrer...)
#   7. exportar(glb)              -> .glb com esqueleto, pesos e uma animação por faixa NLA
#
# As rotações nas animações são dadas em eixos do espaço da armadura (X direita, Y trás, Z cima;
# o bicho olha para -Y) e convertidas para o espaço de repouso de cada osso.
import bpy, bmesh, math, heapq
from mathutils import Vector, Quaternion, Matrix
from mathutils.kdtree import KDTree

FPS = 30


# ---------------------------------------------------------------- cena e importação
def limpar():
    # sem read_homefile: dentro do mesmo script ele deixa o contexto sem objeto ativo
    if bpy.context.object is not None and bpy.context.object.mode != 'OBJECT':
        bpy.ops.object.mode_set(mode='OBJECT')
    for col in (bpy.data.objects, bpy.data.meshes, bpy.data.armatures, bpy.data.actions,
                bpy.data.materials, bpy.data.images, bpy.data.cameras):
        for d in list(col):
            col.remove(d)
    bpy.context.scene.render.fps = FPS


def importar(caminho):
    limpar()
    bpy.ops.import_scene.gltf(filepath=caminho)
    malhas = [o for o in bpy.data.objects if o.type == 'MESH']
    for o in list(bpy.data.objects):
        if o.type == 'EMPTY':
            bpy.data.objects.remove(o)
    # junta tudo numa malha só, com as transformações aplicadas
    for o in malhas:
        o.parent = None
    bpy.ops.object.select_all(action='DESELECT')
    for o in malhas:
        o.select_set(True)
    bpy.context.view_layer.objects.active = malhas[0]
    if len(malhas) > 1:
        bpy.ops.object.join()
    m = bpy.context.view_layer.objects.active
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    m.name = "corpo_malha"
    return m


def limites(o):
    vs = [o.matrix_world @ v.co for v in o.data.vertices]
    mn = Vector([min(v[i] for v in vs) for i in range(3)])
    mx = Vector([max(v[i] for v in vs) for i in range(3)])
    return mn, mx


# ---------------------------------------------------------------- grafo pela superfície
class Grafo:
    """Cópia fechada (voxel) da malha para medir distâncias pela superfície."""

    def __init__(self, malha, voxel=0.01, max_verts=40000):
        me = malha.data.copy()
        tmp = bpy.data.objects.new("_proxy", me)
        bpy.context.scene.collection.objects.link(tmp)
        mod = tmp.modifiers.new("v", 'REMESH')
        mod.mode = 'VOXEL'
        mod.voxel_size = voxel
        mod.adaptivity = 0.0
        dg = bpy.context.evaluated_depsgraph_get()
        ev = tmp.evaluated_get(dg)
        bm = bmesh.new()
        bm.from_mesh(ev.to_mesh())
        ev.to_mesh_clear()
        if len(bm.verts) > max_verts:
            # reduz pela metade das arestas até caber (só para medir; não vai para o jogo)
            r = max_verts / len(bm.verts)
            bmesh.ops.dissolve_degenerate(bm, dist=voxel * 0.1, edges=bm.edges[:])
            me2 = bpy.data.meshes.new("_proxy_d")
            bm.to_mesh(me2)
            tmp.modifiers.clear()
            tmp.data = me2
            d = tmp.modifiers.new("d", 'DECIMATE')
            d.ratio = r
            dg = bpy.context.evaluated_depsgraph_get()
            ev = tmp.evaluated_get(dg)
            bm.free()
            bm = bmesh.new()
            bm.from_mesh(ev.to_mesh())
            ev.to_mesh_clear()
        bm.verts.ensure_lookup_table()
        self.co = [v.co.copy() for v in bm.verts]
        self.viz = [[] for _ in self.co]
        for e in bm.edges:
            a, b = e.verts[0].index, e.verts[1].index
            l = e.calc_length()
            self.viz[a].append((b, l))
            self.viz[b].append((a, l))
        # malha fechada para pesar
        self.malha = bpy.data.meshes.new("_proxy_fechado")
        bm.to_mesh(self.malha)
        bm.free()
        bpy.data.objects.remove(tmp)
        self.kd = KDTree(len(self.co))
        for i, c in enumerate(self.co):
            self.kd.insert(c, i)
        self.kd.balance()

    def perto(self, p):
        return self.kd.find(Vector(p))[1]

    def dijkstra(self, origem, maxd=1e9):
        dist = {origem: 0.0}
        fila = [(0.0, origem)]
        while fila:
            d, i = heapq.heappop(fila)
            if d > dist.get(i, 1e18) or d > maxd:
                continue
            for j, l in self.viz[i]:
                nd = d + l
                if nd < dist.get(j, 1e18):
                    dist[j] = nd
                    heapq.heappush(fila, (nd, j))
        return dist

    def tracar(self, ponta, comprimento, banda=0.02, quebra=2.4):
        """Linha central de um membro a partir da ponta: centro de cada faixa de distância.
        Para quando a faixa fica `quebra` vezes mais larga que a média (chegou no corpo)."""
        o = self.perto(ponta)
        dist = self.dijkstra(o, comprimento + banda)
        faixas = {}
        for i, d in dist.items():
            k = int(d / banda)
            faixas.setdefault(k, []).append(i)
        pts = [self.co[o].copy()]
        raios = [0.0]
        for k in sorted(faixas):
            idx = faixas[k]
            c = sum((self.co[i] for i in idx), Vector()) / len(idx)
            r = sum((self.co[i] - c).length for i in idx) / len(idx)
            if len(raios) > 3:
                med = sum(raios[1:]) / (len(raios) - 1)
                if r > med * quebra:
                    break
            pts.append(c)
            raios.append(r)
        return pts, raios


def reamostrar(pts, n):
    """n+1 pontos igualmente espaçados ao longo da polilinha."""
    comp = [0.0]
    for a, b in zip(pts, pts[1:]):
        comp.append(comp[-1] + (b - a).length)
    tot = comp[-1]
    out = []
    for k in range(n + 1):
        alvo = tot * k / n
        for i in range(len(pts) - 1):
            if comp[i + 1] >= alvo:
                f = (alvo - comp[i]) / max(1e-9, comp[i + 1] - comp[i])
                out.append(pts[i].lerp(pts[i + 1], f))
                break
        else:
            out.append(pts[-1].copy())
    return out


# ---------------------------------------------------------------- armadura
def criar_armadura(ossos, nome="Esqueleto"):
    """ossos: lista de dicts {nome, cabeca, cauda, pai=None, liga=False, deforma=True}."""
    ad = bpy.data.armatures.new(nome)
    arm = bpy.data.objects.new(nome, ad)
    bpy.context.scene.collection.objects.link(arm)
    bpy.context.view_layer.objects.active = arm
    bpy.ops.object.mode_set(mode='EDIT')
    eb = ad.edit_bones
    for o in ossos:
        b = eb.new(o["nome"])
        b.head = Vector(o["cabeca"])
        b.tail = Vector(o["cauda"])
        if (b.tail - b.head).length < 1e-4:
            b.tail = b.head + Vector((0, 0, 0.02))
        b.use_deform = o.get("deforma", True)
    for o in ossos:
        if o.get("pai"):
            b = eb[o["nome"]]
            b.parent = eb[o["pai"]]
            b.use_connect = o.get("liga", False) and (b.head - b.parent.tail).length < 1e-4
    bpy.ops.object.mode_set(mode='OBJECT')
    for pb in arm.pose.bones:
        pb.rotation_mode = 'QUATERNION'
    return arm


def cadeia(nome, pts, pai, inicio=0):
    """Ossos ligados ao longo de pts (do corpo para a ponta): nome_a, nome_b, ..."""
    out = []
    letras = "abcdefgh"
    ant = pai
    for i in range(len(pts) - 1):
        n = f"{nome}_{letras[i + inicio]}"
        out.append({"nome": n, "cabeca": pts[i], "cauda": pts[i + 1], "pai": ant, "liga": i > 0})
        ant = n
    return out


def pesar(malha, arm, grafo=None, suavizar=2):
    """Pesos automáticos (calor dos ossos) na cópia fechada e transferidos para a malha."""
    bpy.ops.object.select_all(action='DESELECT')
    alvo = malha
    if grafo is not None:
        alvo = bpy.data.objects.new("_pesos", grafo.malha)
        bpy.context.scene.collection.objects.link(alvo)
    alvo.select_set(True)
    arm.select_set(True)
    bpy.context.view_layer.objects.active = arm
    bpy.ops.object.parent_set(type='ARMATURE_AUTO')
    sem = sum(1 for v in alvo.data.vertices if len(v.groups) == 0)
    if sem > 0.03 * len(alvo.data.vertices):
        # o calor falhou (malha com fios e furos): peso pela distância até os ossos
        if grafo is not None:
            bpy.data.objects.remove(alvo)
        for vg in list(malha.vertex_groups):
            malha.vertex_groups.remove(vg)
        pesar_proximidade(malha, arm)
        grafo = None
        alvo = malha
    if grafo is not None:
        # passa os grupos para a malha original
        for vg in alvo.vertex_groups:
            if vg.name not in malha.vertex_groups:
                malha.vertex_groups.new(name=vg.name)
        dt = malha.modifiers.new("dt", 'DATA_TRANSFER')
        dt.object = alvo
        dt.use_vert_data = True
        dt.data_types_verts = {'VGROUP_WEIGHTS'}
        dt.vert_mapping = 'POLYINTERP_NEAREST'
        dt.layers_vgroup_select_src = 'ALL'
        dt.layers_vgroup_select_dst = 'NAME'
        bpy.ops.object.select_all(action='DESELECT')
        bpy.context.view_layer.objects.active = malha
        malha.select_set(True)
        bpy.ops.object.modifier_apply(modifier=dt.name)
        bpy.data.objects.remove(alvo)
    bpy.context.view_layer.objects.active = malha
    bpy.ops.object.mode_set(mode='WEIGHT_PAINT')
    if suavizar:
        bpy.ops.object.vertex_group_smooth(group_select_mode='ALL', factor=0.5, repeat=suavizar)
    bpy.ops.object.vertex_group_limit_total(group_select_mode='ALL', limit=4)
    bpy.ops.object.vertex_group_normalize_all(lock_active=False)
    bpy.ops.object.mode_set(mode='OBJECT')
    malha.parent = arm
    for m in list(malha.modifiers):
        if m.type == 'ARMATURE':
            malha.modifiers.remove(m)
    mod = malha.modifiers.new("Armature", 'ARMATURE')
    mod.object = arm
    sem_m = sum(1 for v in malha.data.vertices if len(v.groups) == 0)
    return {"sem_peso_proxy": sem, "sem_peso": sem_m}


def pesar_proximidade(malha, arm, ossos_fixos=None, expoente=6.0):
    """Alternativa sem calor: peso pela distância até cada osso (bom para corpos rígidos, como torres)."""
    segs = []
    for b in arm.data.bones:
        if b.use_deform:
            segs.append((b.name, b.head_local.copy(), b.tail_local.copy()))
    for n, _, _ in segs:
        if n not in malha.vertex_groups:
            malha.vertex_groups.new(name=n)
    for v in malha.data.vertices:
        p = v.co
        ds = []
        for n, a, b in segs:
            ab = b - a
            t = max(0.0, min(1.0, (p - a).dot(ab) / max(1e-9, ab.length_squared)))
            ds.append((n, (a + ab * t - p).length + 1e-4))
        ds.sort(key=lambda x: x[1])
        ds = ds[:3]
        w = [1.0 / d ** expoente for _, d in ds]
        s = sum(w)
        for (n, _), wi in zip(ds, w):
            malha.vertex_groups[n].add([v.index], wi / s, 'REPLACE')


# ---------------------------------------------------------------- animação
def q_eixo(pb, eixo, ang):
    """Rotação em torno de um eixo do espaço da armadura, convertida para o repouso do osso."""
    m = pb.bone.matrix_local.to_3x3().inverted()
    a = (m @ Vector(eixo)).normalized()
    return Quaternion(a, ang)


def q_soma(pb, giros):
    q = Quaternion()
    for eixo, ang in giros:
        q = q_eixo(pb, eixo, ang) @ q
    return q


def l_arm(pb, v):
    """Deslocamento no espaço da armadura convertido para o espaço local do osso (só osso raiz)."""
    m = pb.bone.matrix_local.to_3x3().inverted()
    return m @ Vector(v)


def amostrar(arm, nome, quadros, fn, passo=2, laco=True):
    """Cria a ação `nome` chamando fn(t, pose) para t em [0, 1]. fn devolve {osso: (giros, desloc)}
    com giros = [(eixo, angulo), ...] no espaço da armadura e desloc em metros (só raiz) ou None."""
    act = bpy.data.actions.new(nome)
    if arm.animation_data is None:
        arm.animation_data_create()
    arm.animation_data.action = act
    pbs = arm.pose.bones
    frames = list(range(0, quadros + 1, passo))
    if frames[-1] != quadros:
        frames.append(quadros)
    for f in frames:
        t = f / quadros
        if laco and f == quadros:
            t = 0.0  # fecha o laço
        poses = fn(t)
        for pb in pbs:
            g, d = poses.get(pb.name, ([], None))
            pb.rotation_quaternion = q_soma(pb, g)
            pb.location = l_arm(pb, d) if d is not None else Vector()
            pb.keyframe_insert("rotation_quaternion", frame=f)  # do quadro 0: senão o jogo repete a 1ª pose
            pb.keyframe_insert("location", frame=f)
    # guarda na NLA, uma faixa por ação (o exportador faz uma animação por faixa)
    tr = arm.animation_data.nla_tracks.new()
    tr.name = nome
    tr.strips.new(nome, 0, act)
    arm.animation_data.action = None
    for pb in pbs:
        pb.rotation_quaternion = Quaternion()
        pb.location = Vector()
    return act


def suave(x):
    x = max(0.0, min(1.0, x))
    return x * x * (3 - 2 * x)


def curva(t, pontos):
    """Interpola (suave) uma lista [(t, valor), ...]; t em [0, 1]."""
    if t <= pontos[0][0]:
        return pontos[0][1]
    for (t0, v0), (t1, v1) in zip(pontos, pontos[1:]):
        if t <= t1:
            f = suave((t - t0) / max(1e-9, t1 - t0))
            return v0 + (v1 - v0) * f
    return pontos[-1][1]


# ---------------------------------------------------------------- exportação
def soldar_pesos(malha):
    """Vértices no mesmo lugar (emendas da textura) ficam com o mesmo peso: senão a malha abre frestas ao mexer."""
    juntos = {}
    for v in malha.data.vertices:
        juntos.setdefault((round(v.co.x, 5), round(v.co.y, 5), round(v.co.z, 5)), []).append(v)
    for vs in juntos.values():
        if len(vs) < 2:
            continue
        soma = {}
        for v in vs:
            total = sum(g.weight for g in v.groups) or 1.0
            for g in v.groups:
                soma[g.group] = soma.get(g.group, 0.0) + g.weight / total
        maiores = sorted(soma.items(), key=lambda x: -x[1])[:4]
        total = sum(w for _, w in maiores) or 1.0
        for v in vs:
            for g in [g.group for g in v.groups]:
                malha.vertex_groups[g].remove([v.index])
            for g, w in maiores:
                malha.vertex_groups[g].add([v.index], w / total, 'REPLACE')


def exportar(arm, malha, caminho):
    soldar_pesos(malha)
    bpy.ops.object.select_all(action='DESELECT')
    arm.select_set(True)
    malha.select_set(True)
    bpy.context.view_layer.objects.active = arm
    bpy.ops.export_scene.gltf(
        filepath=caminho, export_format='GLB', use_selection=True,
        export_animations=True, export_animation_mode='NLA_TRACKS',
        export_force_sampling=True, export_frame_step=1, export_optimize_animation_size=True,
        export_skins=True, export_all_influences=False, export_def_bones=True,
        export_yup=True, export_apply=False, export_image_format='AUTO')
    return caminho
