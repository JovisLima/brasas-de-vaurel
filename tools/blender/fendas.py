# Os cinco chefes das Fendas (tools/separar_fendas.py): esqueleto, pesos e clipes de cada um.
#
#   python3 tools/blender/fendas.py <pasta com os .glb separados> assets/modelos/tripo [nomes...]
#
# As linhas PASSO vão para "marcha" em scripts/inimigo_tripo.gd. Lado "d" é x > 0, o bicho olha para -Y. As juntas foram
# medidas em fatias da malha.
import os
import sys

_aqui = os.path.dirname(os.path.abspath(__file__))
_eu_f, __name__ = __name__, "fendas"
exec(open(os.path.join(_aqui, "padrao.py"), encoding="utf-8").read(), globals())
__name__ = _eu_f
sys.path.append(os.path.dirname(_aqui))
from amarrar_pecas_glb import amarrar

# nome -> {rig, anim, pesos (acerto depois do peso automático) ou pesar (no lugar dele), voxel, prende, junto, dura (regra da cor do
# que não dobra), cortes (ver fatiar), encaixes [(ossos da peça, fundo da boca nela, fundo da boca no corpo)]}
FENDAS = {}


# ---------------------------------------------------------------- malha
def soldada(m):
    """(lugar soldado de cada vértice, rede das arestas, pontos): a costura do UV não separa vizinhos."""
    import numpy as np
    from scipy.sparse import coo_matrix
    co = pontos_da_malha(m)
    _, junto = np.unique(co.round(5), axis=0, return_inverse=True)
    junto = junto.ravel()
    E = np.array([e.vertices[:] for e in m.data.edges])
    _, uma = np.unique(np.sort(junto[E], 1), axis=0, return_index=True)  # na costura a aresta aparece duas vezes
    E = E[uma]
    longo = np.linalg.norm(co[E[:, 0]] - co[E[:, 1]], axis=1) + 1e-6
    n = junto.max() + 1
    return junto, coo_matrix((longo, (junto[E[:, 0]], junto[E[:, 1]])), (n, n)).tocsr(), co


def cor_dos_pontos(m):
    """A cor da pintura em cada vértice (0..1, como está na imagem)."""
    import numpy as np
    t = m.data.materials[0].node_tree
    img = next(l.from_node for l in t.links if l.to_socket.name == "Base Color").image
    w, h = img.size
    px = np.empty(w * h * 4, "f4")
    img.pixels.foreach_get(px)
    px = px.reshape(h, w, 4)
    uv = np.empty(len(m.data.loops) * 2, "f4")
    m.data.uv_layers.active.data.foreach_get("uv", uv)
    uv = uv.reshape(-1, 2) % 1.0
    vs = np.empty(len(m.data.loops), int)
    m.data.loops.foreach_get("vertex_index", vs)
    c = px[np.minimum((uv[:, 1] * h).astype(int), h - 1), np.minimum((uv[:, 0] * w).astype(int), w - 1), :3]
    r = np.zeros((len(m.data.vertices), 3))
    np.add.at(r, vs, c)
    return r / np.maximum(np.bincount(vs, minlength=len(r)), 1)[:, None]


def ler_pesos(m):
    import numpy as np
    W = np.zeros((len(m.data.vertices), len(m.vertex_groups)))
    for v in m.data.vertices:
        for g in v.groups:
            W[v.index, g.group] = g.weight
    return W, [g.name for g in m.vertex_groups]


def por_pesos(m, W, nomes, quais=None):
    """Grava W (vértice x osso), quatro ossos por vértice no máximo."""
    import numpy as np
    quais = np.arange(len(W)) if quais is None else quais
    grupos = {g.name: g for g in m.vertex_groups}
    for o in nomes:
        if o not in grupos:
            grupos[o] = m.vertex_groups.new(name=o)
    for g in grupos.values():
        g.remove([int(i) for i in quais])
    w = W[quais].copy()
    if w.shape[1] > 4:
        w[w < np.sort(w, 1)[:, [-4]]] = 0
    w /= np.maximum(w.sum(1, keepdims=True), 1e-9)
    for k, o in enumerate(nomes):
        for i in np.nonzero(w[:, k] > 0.004)[0]:
            grupos[o].add([int(quais[i])], float(w[i, k]), 'REPLACE')


def peca_dura(m, regra, minimo=6):
    """Cristal, placa e sino não dobram: cada pedaço ligado do que a `regra`(cor, ponto) aponta leva o mesmo peso inteiro, o da
    beirada onde ele nasce no corpo."""
    import numpy as np
    from scipy.sparse.csgraph import connected_components
    junto, rede, co = soldada(m)
    duro = np.zeros(junto.max() + 1)
    np.maximum.at(duro, junto, regra(cor_dos_pontos(m), co).astype(float))
    duro = duro > 0
    ilha = connected_components(rede[duro][:, duro], directed=False)[1]
    quem = np.full(len(duro), -1)
    quem[duro] = ilha
    W, nomes = ler_pesos(m)
    vizinho = np.asarray((rede[:, duro] > 0).sum(1)).ravel() > 0
    feitos = 0
    for i in range(ilha.max() + 1 if duro.any() else 0):
        meus = np.nonzero(quem[junto] == i)[0]
        if len(meus) < minimo:
            continue
        toca = np.zeros(len(duro))
        toca[quem == i] = 1
        beira = np.nonzero(vizinho & ~duro & (np.asarray((rede > 0) @ toca).ravel() > 0))[0]
        base = np.nonzero(np.isin(junto, beira))[0]
        w = W[base if len(base) else meus].mean(0)
        W[meus] = w
        feitos += 1
    por_pesos(m, W, nomes, np.nonzero(quem[junto] >= 0)[0])
    print("DURAS", m.name, feitos)


def longe_de(co, arm, ossos):
    """Distância de cada ponto ao osso mais próximo da lista."""
    import numpy as np
    d = np.full(len(co), 9.0)
    for b in (arm.data.bones[o] for o in ossos):
        a, v = np.array(b.head_local), np.array(b.tail_local - b.head_local)
        d = np.minimum(d, np.linalg.norm(co - a - np.clip((co - a) @ v / (v @ v), 0, 1)[:, None] * v, axis=1))
    return d


def so_perto(m, arm, limites, voltas=4):
    """O peso automático vaza do braço para a axila e as costas, que esticam quando ele se ergue. limites: [(ossos, até onde o
    peso vale inteiro, onde acaba, quem fica com ele)]. Depois os pesos do corpo se misturam com os vizinhos, `voltas` vezes."""
    import numpy as np
    from scipy.sparse import diags
    junto, rede, co = soldada(m)
    W, nomes = ler_pesos(m)
    for ossos, cheio, fim, dono in limites:
        k = [nomes.index(o) for o in ossos if o in nomes]
        vale = np.clip((fim - longe_de(co, arm, ossos)) / (fim - cheio), 0, 1)
        vale = vale * vale * (3 - 2 * vale)
        W[:, nomes.index(dono)] += (W[:, k] * (1 - vale)[:, None]).sum(1)
        W[:, k] *= vale[:, None]
    n = junto.max() + 1
    S = np.zeros((n, len(nomes)))
    np.add.at(S, junto, W)
    S /= np.maximum(S.sum(1, keepdims=True), 1e-9)
    liga = (rede + rede.T > 0).astype(float)
    liga = diags(1 / np.maximum(np.asarray(liga.sum(1)).ravel(), 1)) @ liga
    for _ in range(voltas):
        S = 0.5 * S + 0.5 * (liga @ S)
    por_pesos(m, S[junto], nomes)


def cortar(m, lado, onde):
    """Separa o que é de um `lado` (verdadeiro ou falso por vértice) do outro onde `onde`(centro) vale, e tapa os dois buracos: a
    barra do pano encosta na perna e, sem o corte, estica como borracha quando ele abre."""
    import bmesh
    bm = bmesh.new()
    bm.from_mesh(m.data)
    fora = [f for f in bm.faces if 0 < sum(bool(lado[v.index]) for v in f.verts) < len(f.verts) and onde(f.calc_center_median())]
    n = len(fora)
    antes = {e for e in bm.edges if e.is_boundary}
    bmesh.ops.delete(bm, geom=fora, context="FACES_ONLY")
    uv = bm.loops.layers.uv.active
    beira = [e for e in bm.edges if e.is_boundary and e not in antes and bool(lado[e.verts[0].index]) == bool(lado[e.verts[1].index])]
    novas = [f for f in bmesh.ops.holes_fill(bm, edges=beira, sides=0)["faces"]]
    for f in bmesh.ops.triangulate(bm, faces=novas)["faces"]:
        for c in f.loops:  # a pintura do remendo é a da beirada
            c[uv].uv = next((o[uv].uv.copy() for o in c.vert.link_loops if o.face not in novas and o.face is not f), c[uv].uv)
    bm.to_mesh(m.data)
    bm.free()
    m.data.update()
    return n, len(novas)


def fatiar(m, cortes):
    """Põe arestas na malha ao longo de cada corte (ponto, normal, onde(centro da face)), para as peças se separarem numa linha limpa."""
    import bmesh
    import numpy as np
    bm = bmesh.new()
    bm.from_mesh(m.data)
    luz = bm.loops.layers.float_vector.new("luz")
    for c, n in zip((c for f in bm.faces for c in f.loops), m.data.corner_normals):
        c[luz] = n.vector
    n = len(bm.verts)
    for ponto, normal, onde in cortes:
        fs = [f for f in bm.faces if onde(f.calc_center_median())]
        geo = set(fs) | {e for f in fs for e in f.edges} | {v for f in fs for v in f.verts}
        bmesh.ops.bisect_plane(bm, geom=list(geo), dist=1e-6, plane_co=ponto, plane_no=normal)
    bmesh.ops.triangulate(bm, faces=[f for f in bm.faces if len(f.verts) > 3])
    bm.verts.index_update()
    novos = [v for v in bm.verts if v.index >= n]
    lugar = {}
    for v in novos:  # as duas beiradas da costura do UV caem no mesmo ponto
        v.co = lugar.setdefault(tuple(round(x, 4) for x in v.co), v.co.copy())
    bm.to_mesh(m.data)
    bm.free()
    sombra_de_antes(m)
    print("FATIAS", m.name, len(novos), "pontos novos")


def sombra_de_antes(m):
    """A malha mudou, a luz não: as normais guardadas na camada "luz" voltam, senão a emenda aparece."""
    import numpy as np
    z = np.empty(len(m.data.loops) * 3, "f4")
    m.data.update()
    m.data.attributes["luz"].data.foreach_get("vector", z)
    m.data.attributes.remove(m.data.attributes["luz"])
    z = z.reshape(-1, 3)
    m.data.normals_split_custom_set(z / np.maximum(np.linalg.norm(z, axis=1), 1e-9)[:, None])


def encaixe(m, lado, fundo, folga=0.0004):
    """Junta de peças rígidas: solta o que é de um `lado` (verdadeiro ou falso por vértice) sem tirar nada do lugar. A tira que ligava
    os dois passa inteira para o lado falso (o corte fica na última linha do lado verdadeiro: ver fatiar) e cada boca é tapada até
    um ponto de `fundo` (do lado falso, do verdadeiro). Parada, a malha é a mesma; mexendo, uma peça gira dentro da outra, em vez de
    esticar a pele entre elas."""
    import bmesh
    import numpy as np
    from mathutils import Vector
    junto, _, co = soldada(m)
    W, nomes = ler_pesos(m)
    bm = bmesh.new()
    bm.from_mesh(m.data)
    bm.verts.ensure_lookup_table()
    uv, luz = bm.loops.layers.uv.active, bm.loops.layers.float_vector.new("luz")  # a sombra de antes: a emenda não pode aparecer
    for c, n in zip((c for f in bm.faces for c in f.loops), m.data.corner_normals):
        c[luz] = n.vector
    tira = [f for f in bm.faces if 0 < sum(bool(lado[v.index]) for v in f.verts) < 3]
    peso, centro = {}, {j: Vector(p) for j, p in zip(junto, co)}
    for f in tira:  # o ponto repetido segue os vizinhos do lado falso
        w = np.mean([W[v.index] for v in f.verts if not lado[v.index]], axis=0)
        for v in f.verts:
            if lado[v.index]:
                peso.setdefault(junto[v.index], []).append(w)
    novos, donos, pesos = {}, [], []

    def ponto(p, w):
        donos.append(bm.verts.new(p))
        pesos.append(w)
        return donos[-1]

    def face(vs, uvs, como, luzes=None):
        n = bm.faces.new(vs)
        n.material_index, n.smooth = como.material_index, True
        n.normal_update()
        for c, u, z in zip(n.loops, uvs, luzes or [n.normal] * 3):
            c[uv].uv, c[luz] = u, z
    beira = []
    fundo_f, fundo_v = (Vector(p) for p in fundo)
    for f in tira:
        for v in f.verts:
            if lado[v.index] and v.index not in novos:
                p = centro[junto[v.index]]
                novos[v.index] = ponto(p + (fundo_f - p).normalized() * folga, np.mean(peso[junto[v.index]], axis=0))
        cantos = [(c.vert, c[uv].uv.copy()) for c in f.loops]
        face([novos.get(v.index, v) for v, _ in cantos], [u for _, u in cantos], f, [c[luz].copy() for c in f.loops])
        for (a, ua), (b, ub) in zip(cantos, cantos[1:] + cantos[:1]):
            if lado[a.index] and lado[b.index]:
                beira.append((a, b, ua, ub, f))
    # cada volta da beira tem a sua tampa; aresta entre dois triângulos da tira não é beira
    vezes = [frozenset((junto[x[0].index], junto[x[1].index])) for x in beira]
    beira = [x for x, k in zip(beira, vezes) if vezes.count(k) == 1]
    dono = {}

    def raiz(j):
        while dono.setdefault(j, j) != j:
            j = dono[j]
        return j
    for a, b, *_ in beira:
        dono[raiz(junto[a.index])] = raiz(junto[b.index])
    voltas = {}
    for x in beira:
        voltas.setdefault(raiz(junto[x[0].index]), []).append(x)
    for v in voltas.values():
        pf = ponto(fundo_f, np.mean([pesos[donos.index(novos[a.index])] for a, *_ in v], axis=0))
        pv = ponto(fundo_v, np.mean([W[a.index] for a, *_ in v], axis=0))
        for a, b, ua, ub, f in v:
            meio = (ua + ub) / 2
            face([novos[b.index], novos[a.index], pf], [ub, ua, meio], f)
            face([a, b, pv], [ua, ub, meio], f)
    bmesh.ops.delete(bm, geom=tira, context="FACES_ONLY")
    bm.verts.index_update()
    quais, novo_w = [v.index for v in donos], np.array(pesos)
    n = len(bm.verts)
    bm.to_mesh(m.data)
    bm.free()
    sombra_de_antes(m)
    T = np.zeros((n, W.shape[1]))
    T[quais] = novo_w
    por_pesos(m, T, nomes, np.array(quais))
    print("ENCAIXE", m.name, len(tira), "triângulos na tira,", len(voltas), "voltas de", sorted(len(v) for v in voltas.values()))


def lilas(c, p):
    """Cristal lilás da Fenda."""
    return (c[:, 2] > 0.42) & (c[:, 2] - c[:, 1] > 0.13)


def desabar(esq, poses, membros, solto=(), de=0.36, ate=0.58):
    """Queda de corpo inteiro. Até `de` os pés seguem plantados e as pernas cedem; em `ate` o tronco já está deitado no chão e
    cada membro (primeiro osso) desceu ou subiu, pela raiz, até encostar nele. solto: começos de nome do que não conta."""
    import numpy as np
    pele, raiz = Pele(esq.arm, esq), esq.ordem[0]
    pn = pernas_dois(esq, pele)
    ramos = {o: [o] + [f for f in esq.ordem if o in ascendentes(esq, f)] for o in membros}
    presos = {o for r in ramos.values() for o in r}
    tudo = pele.de([o for o in esq.ordem if not o.startswith(tuple(solto) or "-")])
    meio = pele.de([o for o in esq.ordem if not o.startswith(tuple(solto) or "-") and o not in presos])
    baixo = lambda po, quais: float(np.sort(pele.alturas(esq.fk(po), quais))[4])

    def sobe(po, dz):
        po[raiz][1] = po[raiz][1] + l_arm(esq.arm.pose.bones[raiz], (0, 0, dz))
    ks = []
    for i, po in enumerate(poses):
        t = i / (len(poses) - 1)
        k, planta = suave((t - de) / (ate - de)), 1 - suave((t - de + 0.04) / 0.14)
        sobe(po, -esq.fk(po)[raiz].translation.z)  # o acerto comum contou a ponta das asas
        if planta < 1:
            sobe(po, (1 - planta) * (-baixo(po, tudo) * (1 - k) - baixo(po, meio) * k))
        if planta > 0:
            firme = {o: [q.copy(), d.copy()] for o, (q, d) in po.items()}
            pn.resolver(firme, {l: Vector() for l in "de"}, {l: 0.7 * suave((t - de + 0.12) / 0.2) for l in "de"})
            for pe in pn.pes.values():
                for o in pe["ossos"] + [pe["sola"]]:
                    po[o][0] = po[o][0].slerp(firme[o][0], planta)
        ks.append(k)
    n = len(poses)
    for o in membros:
        giros = []
        quais = pele.de(ramos[o])
        for po, k in zip(poses, ks):
            a, b = (-1.3, 1.3) if k > 0 else (0.0, 0.0)
            M = esq.fk(po)
            eixo, q0 = (esq.ponta(M, ramos[o][-1]) - M[o].translation).cross(Z).normalized(), po[o][0].copy()
            while b - a > 0.005:
                c = (a + b) / 2
                po[o][0] = q0.copy()
                esq.gira_mundo(po, M, o, Quaternion(eixo, c))
                a, b = (c, b) if baixo(po, quais) < 0.002 else (a, c)
            po[o][0] = q0
            giros.append((eixo, b * k))
        for i, po in enumerate(poses):  # alisado no tempo: o chão é encontrado aos poucos, sem tranco
            perto_ = [(giros[min(n - 1, max(0, i + d))][1], math.exp(-0.5 * (d / 2.0) ** 2)) for d in range(-5, 6)]
            esq.gira_mundo(po, esq.fk(po), o, Quaternion(giros[i][0], sum(g * p for g, p in perto_) / sum(p for _, p in perto_)))


# ================================================================ Guardião da Fenda
# Morcego de pedra curvado, com as asas caídas em volta como um manto. O manto balança com a passada, se abre de lado a lado
# quando ele ruge ou ergue as garras e se fecha para a frente no golpe. As orelhas ouvem uma de cada vez.
ASAS = {"d": [(0.2, 0.0, 0.73), (0.425, -0.02, 0.54), (0.485, 0.02, 0.08)], "e": [(-0.2, -0.04, 0.73), (-0.41, -0.1, 0.54), (-0.445, -0.15, 0.08)]}
VEUS = {"d": [(0.2, 0.1, 0.64), (0.27, 0.17, 0.42), (0.3, 0.18, 0.16)], "e": [(-0.2, 0.09, 0.64), (-0.26, 0.14, 0.42), (-0.29, 0.15, 0.16)]}
CAPA = [(0, 0.14, 0.61), (0, 0.22, 0.45), (0, 0.285, 0.28)]


def ossos_guardiao():
    r = []
    for l, sg in LADOS:
        r += cadeia(f"asa_{l}", [Vector(p) for p in ASAS[l]], "peito") + cadeia(f"veu_{l}", [Vector(p) for p in VEUS[l]], "peito")
    r += cadeia("capa", [Vector(p) for p in CAPA], "peito")
    r += [osso("orelha_d", (0.055, -0.255, 0.8), (0.16, -0.26, 0.97), "cabeca"), osso("orelha_e", (-0.095, -0.245, 0.8), (-0.17, -0.235, 0.98), "cabeca"),
          osso("dedos_d", (0.255, -0.205, 0.29), (0.23, -0.22, 0.19), "mao_d"), osso("dedos_e", (-0.3, -0.215, 0.29), (-0.28, -0.22, 0.2), "mao_e")]
    return r


def pesos_guardiao(m, arm):
    """A membrana é uma folha só, da ponta de uma asa à outra: cada ponto dela segue os três fios de osso (beirada, véu e meio
    das costas) pela volta em que está, e os gomos se abrem por igual. O resto do corpo não sente o manto."""
    import numpy as np
    from scipy.sparse.csgraph import dijkstra
    so_perto(m, arm, [([f"braco_{l}_a", f"braco_{l}_b", f"clavicula_{l}"], 0.075, 0.13, "peito") for l in "de"]
             + [([f"perna_{l}_a", f"perna_{l}_b"], 0.09, 0.15, "quadril") for l in "de"])
    junto, rede, co = soldada(m)
    x, y, z = co.T
    n = junto.max() + 1

    def perto(ossos, raio):
        return longe_de(co, arm, ossos) < raio
    bracos = [f"braco_{l}_{s_}" for l in "de" for s_ in "ab"] + ["mao_d", "mao_e", "dedos_d", "dedos_e"]
    pernas = [f"perna_{l}_{s_}" for l in "de" for s_ in "ab"] + ["pe_d", "pe_e"]
    asa = ((np.abs(x) > 0.385) & (z < 0.56)) | ((np.abs(x) > 0.335) & (z > 0.56) & (z < 0.72)) | ((np.abs(x) < 0.2) & (y > 0.2) & (z > 0.3) & (z < 0.5))
    asa |= (np.abs(x) > 0.19) & (y > 0.12) & (z > 0.1) & (z < 0.48) & ~perto(pernas, 0.08) & ~perto(bracos, 0.07)  # a barra encosta na perna
    corpo = (z > 0.66) & (np.abs(x) < 0.17) | (z > 0.8) | (y < -0.2) & (z > 0.45) | (z < 0.08) & (np.abs(x) < 0.32) | (np.abs(x) < 0.15) & (y < 0.08) & (z > 0.3)
    corpo |= perto(bracos, 0.05) | perto(pernas, 0.055)
    corpo &= ~asa
    dist = [dijkstra(rede, directed=False, indices=np.unique(junto[q]), min_only=True)[junto] for q in (asa, corpo)]
    dela = dist[0] < dist[1]
    print("MANTO", int(dela.sum()), "de", len(co), "faces cortadas entre a barra e as pernas", cortar(m, dela, lambda c: c.z < 0.45))
    # quanto a membrana já se soltou das costas: distância, por dentro dela, até onde ela nasce (acima da cintura)
    dono = np.zeros(junto.max() + 1, bool)
    dono[junto[dela]] = True
    raiz_ = dono & (np.asarray((rede[:, ~dono] > 0).sum(1)).ravel() + np.asarray((rede[~dono] > 0).sum(0)).ravel() > 0)
    raiz_[junto[z < 0.45]] = False
    so = rede.tolil()
    so[~dono] = 0
    so[:, ~dono] = 0
    alto = np.minimum(dijkstra(so.tocsr(), directed=False, indices=np.nonzero(raiz_)[0], min_only=True)[junto], 9.0)
    W, nomes = ler_pesos(m)
    manto = [i for i, o in enumerate(nomes) if o.startswith(("asa_", "veu_", "capa_"))]
    W[np.ix_(~dela, manto)] = 0
    vazio = ~dela & (W.sum(1) < 1e-6)
    W[vazio, nomes.index("peito")] = 1
    # a volta de cada ponto: 0 no meio das costas, 1 na beirada da frente da asa
    volta = np.degrees(np.arctan2(np.abs(x), y + 0.02))
    faixas = np.arange(0.0, 0.84, 0.04)
    for l, sg in LADOS:
        lado = dela & (x * sg > 0)
        teto = np.array([np.percentile(volta[lado & (np.abs(z - f) < 0.04)], 99) if (lado & (np.abs(z - f) < 0.04)).sum() > 8 else np.nan for f in faixas])
        ok = ~np.isnan(teto)
        teto = np.interp(faixas, faixas[ok], teto[ok])
        u = np.clip(volta / np.interp(z, faixas, teto), 0, 1)
        k = {"capa": np.clip(1 - 2 * u, 0, 1), f"veu_{l}": 1 - np.abs(2 * u - 1), f"asa_{l}": np.clip(2 * u - 1, 0, 1)}
        w = np.zeros((len(co), len(nomes)))
        for fio, junta in (("capa", 0.45), (f"veu_{l}", 0.42), (f"asa_{l}", 0.54)):
            baixo = np.clip((junta + 0.07 - z) / 0.14, 0, 1)
            baixo = baixo * baixo * (3 - 2 * baixo)
            w[:, nomes.index(fio + "_a")] = k[fio] * (1 - baixo)
            w[:, nomes.index(fio + "_b")] = k[fio] * baixo
        nasce = np.clip((alto - 0.004) / 0.12, 0, 1)
        nasce = (nasce * nasce * (3 - 2 * nasce))[:, None]
        w *= nasce
        w[:, nomes.index("peito")] += 1 - nasce[:, 0]
        W[lado] = w[lado]
    por_pesos(m, W, nomes)


def golpe_garras(t):
    """Ergue as duas garras com as asas abertas, cresce, e rasga de cima para baixo cruzando os braços, com o corpo todo."""
    P = Pose()
    prep = curva(t, [(0, 0), (0.1, -0.12), (0.38, 1), (0.49, 1.07), (GOLPE + 0.03, 0), (1, 0)])
    vai = curva(t, [(0.47, 0), (GOLPE + 0.03, 1.05), (0.66, 1), (0.78, 0.92), (1, 0)])
    tronco(P, frente=-0.42 * prep + 0.62 * vai, cabeca=0.12 * prep - 0.42 * vai)
    P.move("quadril", (0, 0.03 * prep - 0.04 * vai, 0.02 * prep - 0.05 * vai))
    for l, sg in LADOS:
        braco(P, l, sg, frente=2.05 * prep + 0.75 * vai, abre=0.75 * prep - 0.38 * vai, cotovelo=0.75 * prep - 0.1 * vai)
        P.gira(f"mao_{l}", X, 0.5 * prep - 0.45 * vai)
        P.gira(f"dedos_{l}", X, 0.45 * prep - 0.5 * vai)
        perna(P, l, joelho=0.1 + 0.25 * vai, coxa=0.12 * vai, sg=sg)
    return P


def rugido_guardiao(t):
    """Encolhe com o manto fechado, enche o peito e abre tudo de uma vez: asas, braços e orelhas. A cabeça treme no grito."""
    P = Pose()
    junta = curva(t, [(0, 0), (0.2, 1), (0.27, 1.05), (0.4, 0), (1, 0)])
    abre = curva(t, [(0.24, 0), (0.42, 1.06), (0.5, 1), (0.76, 0.96), (1, 0)])
    treme = pulso(t, 0.6, 0.22)
    tronco(P, frente=0.42 * junta - 0.4 * abre + 0.02 * treme * onda(t, 13), giro=0.05 * treme * onda(t, 5), cabeca=0.25 * junta - 0.32 * abre)
    P.gira("cabeca", Z, 0.09 * treme * onda(t, 9)).gira("cabeca", Y, 0.06 * treme * onda(t, 9, 0.25))
    P.move("quadril", (0, 0.015 * junta - 0.03 * abre, -0.05 * junta + 0.012 * abre))
    for l, sg in LADOS:
        braco(P, l, sg, frente=0.35 * junta + 0.2 * abre, abre=-0.12 * junta + 0.8 * abre, cotovelo=0.55 * junta + 0.5 * abre)
        P.gira(f"mao_{l}", X, 0.3 * abre).gira(f"dedos_{l}", X, 0.5 * abre + 0.05 * treme * onda(t, 11, 0.3 * sg))
        perna(P, l, joelho=0.35 * junta + 0.1, coxa=0.18 * junta, sg=sg)
    return P


def manto(P, abre, vento=0.0, frente=0.0, treme=0.0):
    """abre: 0 caído, 1 de lado a lado; vento: o pano vai para trás; frente: a beirada das asas avança (fecha) ou recua."""
    for l, sg in LADOS:
        P.gira(f"asa_{l}_a", Y, -sg * (1.12 * abre + treme)).gira(f"asa_{l}_a", X, 0.5 * vento).gira(f"asa_{l}_a", Z, -sg * frente)
        P.gira(f"asa_{l}_b", Y, -sg * (0.12 * abre + 0.8 * treme)).gira(f"asa_{l}_b", X, 0.35 * vento)
        P.gira(f"veu_{l}_a", Y, -sg * (0.55 * abre + 0.6 * treme)).gira(f"veu_{l}_a", X, 0.8 * vento + 0.16 * abre)
        P.gira(f"veu_{l}_b", Y, -sg * 0.12 * abre).gira(f"veu_{l}_b", X, 0.4 * vento)
    P.gira("capa_a", X, vento + 0.12 * abre).gira("capa_b", X, 0.5 * vento)


def junto_guardiao(P, t, acao):
    if acao == "parado":
        manto(P, 0.05 + 0.035 * onda(t, 3, 0.1), 0.04 * onda(t, 2, 0.3), treme=0.05 * pulso(t, 0.6, 0.05) * onda(t, 24))
        for l, sg in LADOS:  # uma orelha de cada vez se vira para o som
            v = pulso(t, 0.27 if sg > 0 else 0.62, 0.06) + 0.6 * pulso(t, 0.4 if sg > 0 else 0.84, 0.04)
            P.gira(f"orelha_{l}", Z, 0.4 * sg * v).gira(f"orelha_{l}", X, 0.12 * v)
            P.gira(f"dedos_{l}", X, 0.18 * onda(t, 2, 0.2 * sg) - 0.05)
    elif acao in ("andar", "correr"):
        c = acao == "correr"
        manto(P, (0.3 if c else 0.06) + (0.09 if c else 0.03) * onda(t, 2, 0.1), (0.3 if c else 0.17) + (0.08 if c else 0.05) * onda(t, 2, -0.1), -0.15 if c else 0.0)
        for l, sg in LADOS:
            P.gira(f"orelha_{l}", X, (0.42 if c else 0.12) + 0.07 * onda(t, 2, 0.15 * sg))  # deitam para trás na corrida
            P.gira(f"dedos_{l}", X, 0.3 if c else 0.05)
            if c:  # corre de garras à frente, pronto para agarrar
                braco(P, l, sg, frente=0.3, abre=0.22, cotovelo=0.1)
    elif acao == "atacar":
        prep = curva(t, [(0, 0), (0.12, -0.08), (0.38, 1), (0.49, 1.08), (GOLPE + 0.05, 0.15), (0.7, 0.0), (1, 0)])
        vai = curva(t, [(0.47, 0), (GOLPE + 0.06, 1), (0.74, 0.7), (1, 0)])
        manto(P, 0.95 * prep + 0.12 * vai, 0.3 * prep + 0.35 * vai, -0.25 * prep + 0.5 * vai)
        for l, sg in LADOS:
            P.gira(f"orelha_{l}", X, 0.5 * prep + 0.3 * vai).gira(f"orelha_{l}", Y, -sg * 0.2 * prep)
    elif acao == "rugido":
        junta = curva(t, [(0, 0), (0.2, 1), (0.28, 1), (0.4, 0), (1, 0)])
        abre = curva(t, [(0.24, 0), (0.43, 1.1), (0.52, 1), (0.76, 0.96), (1, 0)])
        manto(P, abre - 0.08 * junta, 0.25 * abre - 0.05 * junta, 0.3 * junta - 0.3 * abre, 0.05 * pulso(t, 0.6, 0.22) * onda(t, 12))
        for l, sg in LADOS:
            P.gira(f"orelha_{l}", X, 0.55 * abre - 0.15 * junta).gira(f"orelha_{l}", Y, -sg * 0.25 * abre)
    elif acao == "dano":
        k = curva(t, [(0, 0), (0.2, 1), (0.6, -0.12), (1, 0)])
        manto(P, 0.35 * k, 0.15 * k)
        for l, sg in LADOS:
            P.gira(f"orelha_{l}", X, 0.5 * k)
    elif acao == "morrer":  # cai de joelhos, desaba de peito e as asas se estendem no chão dos dois lados
        P.clear()
        cede = curva(t, [(0, 0), (0.24, 1), (1, 1)])
        cai = curva(t, [(0, 0), (0.26, 0), (0.56, 1.02), (0.64, 0.97), (0.72, 1), (1, 1)])
        fica = cede * (1 - cai)
        tronco(P, frente=0.3 * fica - 0.1 * cai, cabeca=0.35 * fica - 0.4 * cai)
        P.gira("cabeca", Z, 0.4 * cai)
        P.move("quadril", (0, 0.02 * fica, -0.17 * fica)).gira("raiz", X, 1.1 * cai).move("raiz", (0, -0.12 * cai, 0))
        for l, sg in LADOS:
            perna(P, l, coxa=0.6 * fica - 0.3 * cai, joelho=0.9 * fica + (0.0 if sg > 0 else 0.25) * cai, pe=-0.9 * cai, abre=0.12 * cai, sg=sg)
            braco(P, l, sg, frente=0.4 * fica + 0.12 * cai, abre=0.2 * fica + (1.15 if sg > 0 else 1.4) * cai, cotovelo=0.5 * fica + (0.25 if sg > 0 else 0.0) * cai)
            P.gira(f"orelha_{l}", X, 0.7 * cai)
        solta = curva(t, [(0, 0), (0.2, 0.12), (0.34, 0.1), (0.6, 1), (0.7, 0.92), (1, 0.9)])
        manto(P, 0.8 * solta, 0.3 * pulso(t, 0.46, 0.22), 0.35 * solta)


def manto_no_chao(esq, poses, acao):
    if acao == "morrer":  # quem encosta no chão é o corpo; as asas se deitam em volta
        desabar(esq, poses, [f"{n}_{l}_a" for n in ("perna", "braco") for l in "de"], ("asa_", "veu_", "capa_", "dedos_", "orelha_"))
        panos(esq, poses, [([f"asa_{l}_a", f"asa_{l}_b", f"veu_{l}_a", f"veu_{l}_b"], (sg, 0.4, 0)) for l, sg in LADOS] + [(["capa_a", "capa_b"], (0, 1, 0))], 0.02)


FENDAS["ini_guardiao"] = dict(
    rig=rig_dois([(0, 0.03, 0.42), (0, 0.02, 0.5), (0, 0.0, 0.62), (0, -0.17, 0.74), (-0.02, -0.37, 0.72)],
                 {"d": [(0.1, 0.05, 0.42), (0.13, 0.03, 0.285), (0.16, 0.18, 0.12), (0.245, 0.03, 0.015)],
                  "e": [(-0.085, 0.01, 0.42), (-0.128, -0.05, 0.285), (-0.152, 0.015, 0.12), (-0.24, -0.15, 0.015)]},
                 {"d": [(0.17, -0.07, 0.69), (0.24, -0.075, 0.53), (0.264, -0.15, 0.37), (0.255, -0.205, 0.29)],
                  "e": [(-0.19, -0.06, 0.69), (-0.25, -0.04, 0.53), (-0.293, -0.15, 0.37), (-0.3, -0.215, 0.29)]},
                 ossos_guardiao()),
    prende={f"{n}_{s_}": 5.0 for n in ("asa_d", "asa_e", "veu_d", "veu_e", "capa") for s_ in "ab"},
    pesos=pesos_guardiao, dura=lilas, junto=dict(pose=junto_guardiao, fim=manto_no_chao), voxel=0.008,
    anim=anim_dois_fluida("ini_guardiao", (24, 0.62, 0.11, 0.055), (17, 0.46, 0.14, 0.08), golpe_garras, 0.7, 0.03, 0.26, tomba=1,
                          especiais={"rugido": (46, rugido_guardiao)},
                          molas=[Mola([f"braco_{l}_b", f"mao_{l}"], 2.6, 0.45, 0.8) for l in "de"] + [Mola(["cabeca"], 3.0, 0.5, 0.6)]
                          + [Mola([f"orelha_{l}"], 4.0, 0.3, 0.8) for l in "de"] + [Mola([f"{n}_{l}_{s_}" for n in ("asa", "veu") for s_ in "ab"], 2.4, 0.55, 0.5) for l in "de"]
                          + [Mola(["capa_a", "capa_b"], 2.0, 0.5, 0.6)]))


def suave_(k):
    return k * k * (3 - 2 * k)


# ================================================================ seis patas (Besouro-Raiz e Escorpião de Sal-Gema)
def cadeia_pata(nome, pts):
    """Coxa, canela e pé: encaixe, joelho, tornozelo e ponta."""
    return cadeia(nome, [Vector(p) for p in pts], "corpo")


def patas_plantadas(esq, pele, P_, meio):
    """O pé pousa inteiro e fica plantado, com a canela e a coxa resolvidas até o tornozelo e o joelho para o lado em que veio.
    Pata que não alcança as duas pontas do passo (`meio`) pisa mais perto do encaixe."""
    import numpy as np
    pn = Pernas(esq)
    for p in P_:
        a, b, c = p.ossos
        pn.por(a[:-2], [a, b], {a: (X, Y, Z), b: (p.eixo_ergue,)}, sola=c)
    pn.calcar(pele)
    for p in P_:
        n, (a, b, _) = p.ossos[0][:-2], p.ossos
        h, j, pe = esq.rep[a].translation, esq.rep[b].translation, pn.pes[n]
        u = pe["pisa"] - h
        pn.joelho[n] = ((j - h) - u * ((j - h).dot(u) / u.length_squared)).normalized()
        cheio, z = 0.965 * (esq.comp[a] + esq.comp[b]), pe["pisa"].z + pn.rolar(n, 0.0).z - h.z
        falta = lambda q: max(0.0, *(Vector((q[0] - h.x, q[1] + s_ - h.y, z)).length - cheio for s_ in (-meio, meio)))
        solto = pe["pisa"].xy
        opcoes = [(solto.x + (h.x - solto.x) * k, solto.y + (h.y - solto.y) * v) for k in np.linspace(0, 0.5, 11) for v in np.linspace(0, 1, 41)]
        x, y = min(opcoes, key=lambda q: (round(falta(q), 3), (Vector(q) - solto).length))
        pe["pisa"] = Vector((x, y, pe["pisa"].z))
    return pn


def anim_seis(nome, andar, correr, clipes, extras, molas=(), baixa=0.0, chao=None, fim=None):
    """andar/correr: (quadros, apoio, meio passo, altura do pé). clipes: {nome: (quadros, laço, pose(t), pés(t) ou None)}, pés
    como em amostrar_fluido. extras(P, t, acao): cabeça, pinças e rabo na marcha. chao: pinças que não podem entrar nele
    (levantar). fim(esq, poses, acao): última palavra sobre o clipe pronto."""
    def fn(arm):
        esq = Esqueleto(arm)
        pele = Pele(arm, esq)
        P_ = pernas(arm, "pata", n=3)
        fases = {p.ossos[0][:-2]: p.fase for p in P_}

        def marcha(m, acao):
            k = 1.5 if acao == "correr" else 1.0

            def pose(t):
                P = Pose()  # o corpo cede logo depois que cada trio de patas pousa e pende para o lado que tem duas
                P.move("raiz", (0.005 * k * onda(t, 1, 0.05), 0, -baixa - 0.008 * k + 0.006 * k * onda(t, 2, -0.29)))
                P.gira("corpo", Y, 0.026 * k * onda(t, 1, 0.05)).gira("corpo", Z, 0.028 * k * onda(t, 1, 0.25))
                P.gira("corpo", X, 0.02 * k + 0.014 * k * onda(t, 2, -0.1))
                extras(P, t, acao)
                return P

            def pes(t):
                passo = {n: m.pe(n, t) for n in m.fases}
                return {n: d for n, (d, *_) in passo.items()}, {n: 0.4 * ar for n, (_, ar, *_) in passo.items()}
            amostrar_fluido(arm, acao, m.quadros, pose, True, patas_plantadas(esq, pele, P_, m.meio), pes, molas, esq, chao=chao)
        firme = patas_plantadas(esq, pele, P_, 0.0)
        for clipe, (quadros, laco, pose, pes) in clipes.items():
            amostrar_fluido(arm, clipe, quadros, pose, laco, firme, pes, molas, esq, cai=False, chao=chao,
                            fim=fim and (lambda poses, clipe=clipe: fim(esq, poses, clipe)))
        ma, mc = Marcha(*andar, fases), Marcha(*correr, fases)
        marcha(ma, "andar")
        marcha(mc, "correr")
        guardar_velocidade(nome, ma, mc)
    return fn


def pesos_da_pata(co, juntas, h=0.017):
    """Pata de casca: cada pedaço é duro e só a junta mistura, no plano que corta o ângulo entre os dois."""
    import numpy as np
    p = [np.array(j, float) for j in juntas]
    w = [np.ones(len(co))]
    for a, j, b in zip(p, p[1:], p[2:]):
        n = (j - a) / np.linalg.norm(j - a) + (b - j) / np.linalg.norm(b - j)
        k = np.clip(((co - j) @ n / np.linalg.norm(n) + h) / (2 * h), 0, 1)
        k = k * k * (3 - 2 * k)
        w.append(w[-1] * k)
        w[-2] = w[-2] - w[-1]
    return np.stack(w, 1)


# ================================================================ Besouro-Raiz
# Um morro que anda: pedras, musgo e raízes nas costas, com o coração de cristal. O casco não dobra; quem se mexe é a frente,
# em três peças que se encaixam (peito, gola e cabeça). Raspa o chão com a pata da frente, abaixa o chifre e ergue tudo.
PATAS_BESOURO = [[(-0.07, -0.1, 0.25), (-0.165, -0.192, 0.222), (-0.222, -0.232, 0.055), (-0.256, -0.289, 0.02)],
                 [(-0.1, 0.02, 0.215), (-0.215, 0.018, 0.2), (-0.282, 0.003, 0.05), (-0.31, -0.05, 0.02)],
                 [(-0.12, 0.16, 0.2), (-0.235, 0.245, 0.178), (-0.262, 0.308, 0.04), (-0.268, 0.272, 0.016)]]


def patas_besouro():
    return {f"pata{i + 1}_{l}": [(-x * sg, y, z) for x, y, z in p] for i, p in enumerate(PATAS_BESOURO) for l, sg in LADOS}


def rig_besouro(m, g):
    ossos = [RAIZ, osso("corpo", (0, 0.16, 0.28), (0, -0.05, 0.3), "raiz"), osso("peito", (0, -0.09, 0.38), (0, -0.2, 0.38), "corpo"),
             osso("gola", (0.015, -0.215, 0.37), (0.015, -0.3, 0.35), "peito"), osso("cabeca", (0.015, -0.31, 0.33), (0.02, -0.42, 0.33), "gola")]
    ossos += [osso(f"boca_{l}", (0.015 + 0.03 * sg, -0.355, 0.262), (0.015 + 0.04 * sg, -0.38, 0.215), "cabeca") for l, sg in LADOS]
    for n, p in patas_besouro().items():
        ossos += cadeia_pata(n, p)
    return criar_armadura(ossos)


def pesar_besouro(m, arm):
    import numpy as np
    from scipy.sparse.csgraph import connected_components
    junto, rede, co = soldada(m)
    peca = connected_components(rede, directed=False)[1][junto]
    x, y, z = co.T
    nomes = [b.name for b in arm.data.bones if b.use_deform]
    W = np.zeros((len(co), len(nomes)))
    vai = lambda v, h: (lambda k: k * k * (3 - 2 * k))(np.clip((v + h) / (2 * h), 0, 1))
    # as frestas entre as placas, vistas de lado: onde elas passam em cada altura
    fresta = {"peito": np.interp(z, [0.26, 0.3, 0.56], [-0.05, -0.06, -0.1]), "gola": np.interp(z, [0.24, 0.3, 0.425], [-0.165, -0.19, -0.235]),
              "cabeca": np.interp(z, [0.2, 0.29, 0.37], [-0.3, -0.306, -0.31])}
    k = {"peito": vai(fresta["peito"] - y, 0.02) * vai(z - 0.25, 0.03), "gola": vai(fresta["gola"] - y, 0.012 + 0.03 * np.clip((0.3 - z) / 0.06, 0, 1)),
         "cabeca": vai(fresta["cabeca"] - y, 0.012)}
    k["peito"] = np.maximum(k["peito"], k["gola"])
    W[:, nomes.index("corpo")] = 1 - k["peito"]
    W[:, nomes.index("peito")] = k["peito"] - k["gola"]
    W[:, nomes.index("gola")] = k["gola"] - k["cabeca"]
    dente = vai(-0.352 - y, 0.006) * vai(0.256 - z, 0.006)
    for l, sg in LADOS:
        W[:, nomes.index(f"boca_{l}")] = k["cabeca"] * dente * vai((x - 0.015) * sg - 0.012, 0.006)
    W[:, nomes.index("cabeca")] = k["cabeca"] - W[:, [nomes.index("boca_d"), nomes.index("boca_e")]].sum(1)
    soltas = 0
    for p in range(peca.max() + 1):
        q = np.nonzero(peca == p)[0]
        if len(q) > len(co) // 3 or len(q) < 200:  # o corpo, ou uma lasca de musgo solta dele
            continue
        n = min(patas_besouro(), key=lambda n: np.median(longe_de(co[q], arm, [f"{n}_{s_}" for s_ in "abc"])))
        W[q] = 0
        W[np.ix_(q, [nomes.index(f"{n}_{s_}") for s_ in "abc"])] = pesos_da_pata(co[q], patas_besouro()[n])
        soltas += 1
    for n in nomes:
        m.vertex_groups.new(name=n)
    por_pesos(m, W, nomes)
    m.parent = arm
    m.modifiers.new("Armature", 'ARMATURE').object = arm
    return f"{soltas} patas soltas"


def cabeca_besouro(P, x=0.0, z=0.0, y=0.0):
    """Abaixar (x), virar (z) e entortar (y) a frente, repartido entre as três peças."""
    P.gira("peito", X, 0.12 * x).gira("peito", Z, 0.12 * z)
    P.gira("gola", X, 0.4 * x).gira("gola", Z, 0.4 * z).gira("gola", Y, 0.4 * y)
    P.gira("cabeca", X, 0.55 * x).gira("cabeca", Z, 0.55 * z).gira("cabeca", Y, 0.6 * y)


def boca_besouro(P, abre):
    for l, sg in LADOS:
        P.gira(f"boca_{l}", Y, -sg * 0.5 * abre).gira(f"boca_{l}", X, -0.3 * abre)


def passos_besouro(f):
    """pés(t) de um clipe: f(t, fila 1 a 3, sinal do lado) -> (desvio, inclinação do pé)."""
    def pes(t):
        r = {f"pata{i}_{l}": f(t, i, sg) for i in (1, 2, 3) for l, sg in LADOS}
        return {n: Vector(d) for n, (d, _) in r.items()}, {n: a for n, (_, a) in r.items()}
    return pes


def parado_besouro(t):
    P = Pose()
    olha = curva(t, [(0, 0), (0.08, 0), (0.18, 1), (0.32, 1), (0.44, -0.85), (0.58, -0.85), (0.69, 0), (1, 0)])
    sacode = pulso(t, 0.82, 0.075) * onda(t, 24)  # sacode a terra do casco
    P.move("raiz", (0.008 * olha, 0, -0.007 + 0.006 * onda(t, 3) - 0.008 * pulso(t, 0.8, 0.12)))
    P.gira("corpo", Z, 0.045 * olha + 0.012 * sacode).gira("corpo", Y, 0.02 * olha + 0.022 * sacode).gira("corpo", X, 0.01 * onda(t, 3, 0.2))
    cabeca_besouro(P, 0.07 * onda(t, 3, 0.3) + 0.12 * pulso(t, 0.8, 0.12), 0.3 * olha, 0.12 * olha - 0.12 * sacode)
    mastiga = pulso(t, 0.25, 0.13) + pulso(t, 0.51, 0.13)
    boca_besouro(P, 0.45 * mastiga * (0.5 + 0.5 * onda(t, 20)) + 0.08 * onda(t, 3))
    return P


def pes_parado_besouro(t, i, sg):
    ergue = pulso(t, {(1, 1): 0.13, (2, -1): 0.24, (3, 1): 0.38, (1, -1): 0.5, (2, 1): 0.62, (3, -1): 0.93}[(i, int(sg))], 0.03)
    return (0, 0, 0.03 * ergue), 0.3 * ergue


def ataque_besouro(t):
    P = Pose()
    prep = curva(t, [(0, 0), (0.09, -0.08), (0.35, 1), (0.48, 1.07), (GOLPE + 0.02, 0), (1, 0)])
    ergue = curva(t, [(0.47, 0), (GOLPE + 0.03, 1.06), (0.65, 0.97), (0.79, 0), (1, 0)])
    vai = curva(t, [(0, 0), (0.34, -0.45), (0.48, -0.5), (GOLPE + 0.02, 1), (0.8, 0.95), (0.97, 0), (1, 0)])
    bate = pulso(t, 0.82, 0.06)
    P.move("raiz", (0, -0.11 * vai, -0.028 * prep + 0.02 * ergue - 0.022 * bate))
    P.gira("corpo", X, 0.1 * prep - 0.25 * ergue + 0.045 * bate).gira("corpo", Z, 0.03 * curva(t, [(0.05, 0), (0.2, 1), (0.36, 0)]))
    cabeca_besouro(P, 0.62 * prep - 0.85 * ergue + 0.18 * bate)
    boca_besouro(P, 0.4 * prep + 0.6 * ergue)
    return P


def pes_ataque_besouro(t, i, sg):
    passo = curva(t, [(0.47, 0), (GOLPE + 0.02, 1), (0.84 + 0.012 * i, 1), (0.95, 0), (1, 0)])
    volta = pulso(t, 0.895 + 0.006 * i, 0.055)
    if i == 1:
        no_ar = curva(t, [(0.49, 0), (0.58, 1), (0.68, 0.85), (0.79, 0), (1, 0)])
        d = Vector((0, -0.1 * passo, 0.115 * no_ar + 0.03 * volta))
        if sg > 0:  # raspa o chão: leva a pata à frente e a arrasta para trás
            d += Vector((0, curva(t, [(0.03, 0), (0.13, -0.045), (0.34, 0.05), (0.46, 0.05), (GOLPE, 0)]), 0.045 * pulso(t, 0.09, 0.06)))
        return d, 0.5 * no_ar + 0.3 * volta
    return (0, -0.075 * passo, 0.028 * pulso(t, 0.525, 0.04) + 0.026 * volta), 0.25 * volta


def dano_besouro(t):
    P = Pose()
    k = curva(t, [(0, 0), (0.16, 1), (0.45, -0.2), (0.7, 0.06), (1, 0)])
    P.move("raiz", (0, 0.04 * k, -0.02 * abs(k))).gira("corpo", X, -0.09 * k).gira("corpo", Y, 0.05 * k)
    cabeca_besouro(P, -0.35 * k, 0.25 * k, 0.15 * k)
    boca_besouro(P, 0.8 * max(0.0, k))
    return P


def rugido_besouro(t):
    P = Pose()
    junta = curva(t, [(0, 0), (0.18, 1), (0.26, 1.06), (0.38, 0), (1, 0)])
    abre = curva(t, [(0.25, 0), (0.42, 1.06), (0.5, 1), (0.74, 0.97), (0.86, 0), (1, 0)])
    treme, bate = pulso(t, 0.6, 0.2), pulso(t, 0.88, 0.065)
    P.move("raiz", (0, 0.03 * junta + 0.03 * abre, -0.04 * junta + 0.03 * abre - 0.028 * bate))
    P.gira("corpo", X, 0.08 * junta - 0.3 * abre + 0.05 * bate).gira("corpo", Y, 0.022 * treme * onda(t, 9))
    cabeca_besouro(P, 0.5 * junta - 0.62 * abre + 0.05 * treme * onda(t, 12) + 0.2 * bate, 0.22 * treme * onda(t, 5), 0.12 * treme * onda(t, 5, 0.2))
    boca_besouro(P, 1.2 * abre + 0.25 * treme * onda(t, 12))
    return P


def pes_rugido_besouro(t, i, sg):
    if i > 1:
        return (0, 0, 0), 0.0
    alto = curva(t, [(0.27, 0), (0.42, 1.05), (0.5, 1), (0.74, 0.97), (0.86, 0), (1, 0)])
    return (0.03 * sg * alto, -0.06 * alto, 0.2 * alto + 0.03 * pulso(t, 0.6, 0.2) * onda(t, 5, 0.25 * sg)), 0.7 * alto


def morte_besouro(t):
    """Ergue o chifre uma última vez, as patas escorregam para os lados e o morro inteiro senta torto no chão; a cabeça cai por
    último, virada, e as patas do lado que ficou no alto se encolhem devagar."""
    P = Pose()
    ergue = pulso(t, 0.14, 0.14)
    cai = curva(t, [(0, 0), (0.18, 0), (0.25, 0.1), (0.44, 1.03), (0.51, 0.93), (0.59, 1), (1, 1)])
    aderna = curva(t, [(0.2, 0), (0.44, 0.75), (0.53, 1.06), (0.62, 0.96), (0.7, 1), (1, 1)])
    tomba = curva(t, [(0.3, 0), (0.55, 1.05), (0.63, 0.9), (0.72, 1), (1, 1)])
    P.move("raiz", (0.02 * aderna, 0.01 * ergue, -0.148 * cai + 0.01 * ergue))
    P.gira("corpo", X, -0.13 * ergue + 0.05 * cai).gira("corpo", Y, 0.02 * pulso(t, 0.2, 0.12) * onda(t, 8) + 0.2 * aderna)
    cabeca_besouro(P, -0.35 * ergue + 0.28 * tomba, 0.34 * tomba, 0.38 * tomba)
    boca_besouro(P, 0.8 * ergue + 0.35 * tomba)
    return P


def pes_morte_besouro(t, i, sg):
    abre = curva(t, [(0.22, 0), (0.45, 1), (1, 1)])
    x, y = {1: (0.055, -0.045), 2: (0.082, 0.0), 3: (0.055, 0.055)}[i]
    ultimo = 0.02 * (pulso(t, 0.6 + 0.04 * i, 0.04) + 0.6 * pulso(t, 0.72 + 0.05 * i, 0.04))
    fecha = suave((t - 0.62 - 0.03 * i) / 0.24) if sg < 0 else 0.0
    d = Vector((sg * x * abre, y * abre, 0.02 * pulso(t, 0.33 + 0.02 * i, 0.09) + ultimo))
    return d + fecha * Vector((0.1 - sg * -x, -0.3 * y, 0.055)), 5 * ultimo + 0.9 * fecha


def extras_besouro(P, t, acao):
    k = 1.5 if acao == "correr" else 1.0
    cabeca_besouro(P, 0.05 * k + 0.07 * k * onda(t, 2, 0.12) + (0.12 if acao == "correr" else 0.0), -0.06 * k * onda(t, 1, 0.2), -0.05 * k * onda(t, 1, 0.05))
    boca_besouro(P, 0.15 + 0.1 * onda(t, 2, 0.3))


FENDAS["fen_besouro_raiz"] = dict(
    rig=rig_besouro, pesar=pesar_besouro,
    anim=anim_seis("fen_besouro_raiz", (18, 0.58, 0.08, 0.055), (13, 0.5, 0.095, 0.06), {
        "parado": (140, True, parado_besouro, passos_besouro(pes_parado_besouro)), "atacar": (42, False, ataque_besouro, passos_besouro(pes_ataque_besouro)),
        "dano": (18, False, dano_besouro, None), "morrer": (64, False, morte_besouro, passos_besouro(pes_morte_besouro)),
        "rugido": (46, False, rugido_besouro, passos_besouro(pes_rugido_besouro))}, extras_besouro))


# ================================================================ Escória Viva
# Golem de ferro e metal derretido, de peças inteiras: o cadinho (lado e) e a manga de rocha com o punho (lado d) giram no
# cotovelo, a ombreira acompanha metade do giro do braço e o tronco é um bloco que só dobra na cintura. Anda pesado, ergue o
# cadinho por cima da cabeça e o derruba; para rugir, bate o punho nele como num gongo.
def ossos_escoria():
    return [osso(f"ombreira_{l}", (sg * 0.215, 0.02, 0.68), (sg * 0.3, 0.02, 0.77), f"clavicula_{l}") for l, sg in LADOS]


CORTE_X, CORTE_Z = 0.168, 0.6  # o braço sai do tronco num plano em pé, e abaixo do sovaco o plano abre para fora


def cortes_escoria():
    perto = lambda c, sg: abs(c.x * sg - 0.185) < 0.06 and 0.5 < c.z < 0.86
    return [x for _, sg in LADOS for x in (
        ((0, 0, CORTE_Z), (0, 0, 1), lambda c, sg=sg: perto(c, sg)),
        ((sg * CORTE_X, 0, CORTE_Z), (sg, 0, 0), lambda c, sg=sg: perto(c, sg) and c.z > CORTE_Z),
        ((sg * CORTE_X, 0, CORTE_Z), (sg * 0.05, 0, 0.032), lambda c, sg=sg: perto(c, sg) and c.z < CORTE_Z))]


def pesos_escoria(m, arm):
    import numpy as np
    junto, _, co = soldada(m)
    x, y, z = co.T
    ax = np.abs(x)
    W, nomes = ler_pesos(m)
    k = {o: i for i, o in enumerate(nomes)}
    for o in ("ombreira_d", "ombreira_e"):
        k.setdefault(o, len(nomes))
        if o not in nomes:
            nomes.append(o)
            W = np.c_[W, np.zeros(len(W))]

    def todo(quais, o):
        W[quais] = 0
        W[quais, k[o]] = 1
    do_braco = {l: W[:, [k[f"{n}_{l}{f_}"] for n, f_ in (("braco", "_a"), ("braco", "_b"), ("mao", ""))]].sum(1) > 0.5 for l in "de"}
    # tronco: cinto no quadril, peito e costas num bloco, a cintura no meio
    corte = CORTE_X + 0.64 * np.clip(CORTE_Z - z, 0, 0.05) + 1e-5
    meio = (ax <= corte) & (z > 0.425)
    sobe = lambda de, ate: suave_(np.clip((z - de) / (ate - de), 0, 1))
    W[meio] = 0
    W[meio, k["quadril"]] = (1 - sobe(0.468, 0.497))[meio]
    W[meio, k["peito"]] = sobe(0.505, 0.55)[meio]
    W[meio, k["coluna"]] = (sobe(0.468, 0.497) - sobe(0.505, 0.55))[meio]
    todo((np.abs(x + 0.003) < 0.064) & (y < -0.085) & (z > 0.632), "cabeca")
    # braços
    for l, sg in LADOS:
        lado = x * sg > 0
        aba = 0.61 + np.where(ax > 0.225, 0.75 * (ax - 0.225), 0.9 * (0.225 - ax))
        ombro = lado & (ax > corte) & (z > aba)
        braco_ = lado & (ax > corte) & (z > 0.42) & ~ombro
        todo(braco_, f"braco_{l}_a")
        todo(ombro, f"ombreira_{l}")
    todo(do_braco["e"] & (z < 0.602 - 0.239 * (x + 0.45)), "braco_e_b")
    todo(do_braco["d"] & (z < 0.49 + 0.45 * (x - 0.25)), "braco_d_b")
    # a bota é uma peça só, do calcanhar aos dedos
    for l, sg in LADOS:
        pe_ = (x * sg > 0) & (z < 0.12) & ~do_braco[l]
        bota = 1 - sobe(0.062, 0.1)
        W[pe_] = 0
        W[pe_, k[f"pe_{l}"]], W[pe_, k[f"perna_{l}_b"]] = bota[pe_], 1 - bota[pe_]
    n = junto.max() + 1
    S_ = np.zeros((n, W.shape[1]))
    np.add.at(S_, junto, W)
    por_pesos(m, S_[junto], nomes)


def golpe_cadinho(t):
    """Ergue o cadinho por cima da cabeça com o tronco torcido para trás, segura um instante e o derruba na frente com o peso todo."""
    P = Pose()
    prep = curva(t, [(0, 0), (0.1, -0.08), (0.36, 1), (0.48, 1.05), (GOLPE + 0.02, 0), (1, 0)])
    vai = curva(t, [(0.47, 0), (GOLPE + 0.02, 1.04), (0.62, 0.98), (0.76, 0.95), (1, 0)])
    P.gira("quadril", X, -0.08 * prep + 0.3 * vai)
    tronco(P, frente=-0.22 * prep + 0.46 * vai, giro=-0.3 * prep + 0.3 * vai, cabeca=0.12 * prep - 0.35 * vai)
    P.move("quadril", (0, 0.02 * prep - 0.03 * vai, -0.12 * vai))
    braco(P, "e", -1, frente=2.35 * prep + 1.02 * vai, abre=0.12 * prep - 0.18 * vai, cotovelo=0.55 * prep)
    braco(P, "d", 1, frente=-0.3 * prep - 0.45 * vai, abre=0.3 * prep + 0.25 * vai, cotovelo=0.45 * prep + 0.3 * vai)
    return P


def rugido_escoria(t):
    """Junta os braços na frente do peito e bate o punho no cadinho; depois abre os dois, estufa o peito e ruge tremendo."""
    P = Pose()
    junta = curva(t, [(0, 0), (0.17, 0.75), (0.23, 0.6), (0.3, 1.0), (0.35, 0.97), (0.47, 0), (1, 0)])
    abre = curva(t, [(0.33, 0), (0.5, 1.06), (0.57, 1), (0.8, 0.96), (1, 0)])
    treme = pulso(t, 0.65, 0.2)
    tronco(P, frente=0.1 * junta - 0.34 * abre + 0.012 * treme * onda(t, 13), cabeca=0.16 * junta - 0.06 * abre)
    P.gira("cabeca", Z, 0.07 * treme * onda(t, 9)).gira("cabeca", Y, 0.05 * treme * onda(t, 9, 0.25))
    P.move("quadril", (0, -0.01 * abre, -0.03 * junta + 0.004 * abre))
    braco(P, "e", -1, frente=1.0 * junta + 0.1 * abre, abre=-0.35 * junta + 0.42 * abre, cotovelo=0.75 * junta + 0.25 * abre, gira=-0.75 * junta)
    braco(P, "d", 1, frente=1.0 * junta + 0.1 * abre, abre=-0.35 * junta + 0.45 * abre, cotovelo=0.75 * junta + 0.35 * abre, gira=-0.75 * junta)
    return P


def junto_escoria(P, t, acao):
    if acao == "parado":  # de vez em quando ergue o cadinho, olha para dentro e o sacode
        k = curva(t, [(0, 0), (0.44, 0), (0.55, 1), (0.7, 1), (0.8, 0), (1, 0)])
        braco(P, "e", -1, frente=0.35 * k, cotovelo=0.6 * k + 0.06 * k * onda(t, 12), abre=-0.12 * k, gira=-0.4 * k)
        P.gira("cabeca", X, 0.16 * k)
    elif acao in ("andar", "correr"):  # o cadinho cheio balança menos que o punho
        c = acao == "correr"
        braco(P, "e", -1, cotovelo=-0.3 if c else -0.1, abre=0.05)
        braco(P, "d", 1, cotovelo=-0.2 if c else 0.0, abre=0.05)
    elif acao == "morrer":  # deitado de peito, as pernas ficam esticadas com o bico da bota no chão
        cai = curva(t, [(0, 0), (0.36, 0), (0.6, 1), (1, 1)])
        for l, sg in LADOS:
            perna(P, l, joelho=-0.35 * cai, pe=-0.75 * cai, sg=sg)
        P.gira("cabeca", Z, 0.35 * cai)
    for l in "de":  # a ombreira cobre o ombro: vai com metade do giro do braço
        for eixo, ang in P.get(f"braco_{l}_a", ([], None))[0]:
            P.gira(f"ombreira_{l}", eixo, 0.5 * ang)


def escoria_no_chao(esq, poses, acao):
    if acao == "morrer":
        desabar(esq, poses, ["perna_d_a", "perna_e_a", "braco_d_a", "braco_e_a"])


FENDAS["fen_escoria"] = dict(
    rig=rig_dois([(0, 0.03, 0.4), (0, 0.025, 0.48), (0, 0.02, 0.54), (0, -0.07, 0.7), (0, -0.19, 0.74)],
                 {"d": [(0.1, 0.03, 0.385), (0.152, -0.005, 0.24), (0.166, 0.055, 0.09), (0.205, -0.1, 0.015)],
                  "e": [(-0.1, 0.03, 0.385), (-0.168, 0.0, 0.24), (-0.208, 0.058, 0.09), (-0.262, -0.095, 0.015)]},
                 {"d": [(0.215, 0.02, 0.68), (0.345, 0.035, 0.515), (0.382, -0.01, 0.34), (0.37, -0.04, 0.18)],
                  "e": [(-0.215, 0.02, 0.68), (-0.335, 0.03, 0.555), (-0.37, 0.0, 0.36), (-0.39, -0.025, 0.21)]},
                 ossos_escoria()),
    expoente=12.0, pesos=pesos_escoria, cortes=cortes_escoria(),
    encaixes=[((f"ombreira_{l}", f"braco_{l}_a", f"braco_{l}_b", f"mao_{l}"), (sg * 0.12, 0.02, 0.68), (sg * 0.15, 0.02, 0.68)) for l, sg in LADOS],
    junto=dict(pose=junto_escoria, fim=escoria_no_chao), voxel=0.008,
    anim=anim_dois_fluida("fen_escoria", (22, 0.6, 0.1, 0.05), (17, 0.52, 0.14, 0.075), golpe_cadinho, 1.0, 0.04, 0.22, tomba=1, pedra=True,
                          especiais={"rugido": (46, rugido_escoria)}, molas=[Mola(["cabeca"], 3.4, 0.6, 0.3)]))


# ================================================================ Escorpião de Sal-Gema
# Baixo e largo: a carapaça de cristais é uma peça só. Quem fala são as pinças e o rabo, que segue sempre erguido com o bulbo
# aceso e bate por cima da cabeça. Cada membro sai do corpo num anel, achado pela distância andando na malha a partir da ponta,
# e cada pedra dele é dura: só o sulco entre duas pedras dobra.
PATAS_SAL = {  # encaixe, joelho, começo da garra e ponta; até onde a pata vai
    "pata1_d": ([(0.079, -0.13, 0.144), (0.215, -0.138, 0.238), (0.322, -0.214, 0.079), (0.318, -0.244, 0.003)], 0.465),
    "pata2_d": ([(0.096, -0.047, 0.146), (0.226, -0.022, 0.238), (0.359, -0.053, 0.081), (0.376, -0.063, 0.001)], 0.465),
    "pata3_d": ([(0.104, 0.06, 0.134), (0.208, 0.13, 0.24), (0.312, 0.186, 0.086), (0.327, 0.193, 0.003)], 0.465),
    "pata1_e": ([(-0.108, -0.128, 0.146), (-0.232, -0.126, 0.252), (-0.364, -0.2, 0.134), (-0.377, -0.214, 0.053)], 0.46),
    "pata2_e": ([(-0.128, -0.042, 0.157), (-0.236, -0.004, 0.266), (-0.348, -0.033, 0.083), (-0.366, -0.036, 0.001)], 0.495),
    "pata3_e": ([(-0.15, 0.111, 0.17), (-0.2, 0.158, 0.232), (-0.258, 0.241, 0.081), (-0.268, 0.263, 0.002)], 0.35)}
PINCAS_SAL = {  # ombro, cotovelo, pulso e ponta do dedo grande; para onde os sulcos do cotovelo e do pulso olham; até onde o braço
    # vai; encaixe e ponta do dedo pequeno, e até onde ele vai
    "d": ([(0.076, -0.221, 0.163), (0.195, -0.213, 0.19), (0.221, -0.294, 0.16), (0.106, -0.478, 0.012)], [(0.92, -0.39, 0), (0, -0.86, -0.5)],
          0.53, (0.119, -0.369, 0.111), (0.052, -0.456, 0.048), 0.15),
    "e": ([(-0.098, -0.216, 0.163), (-0.204, -0.251, 0.192), (-0.216, -0.333, 0.175), (-0.056, -0.476, 0.014)], [(-0.72, -0.69, 0), (0.06, -0.86, -0.5)],
          0.54, (-0.129, -0.38, 0.107), (-0.055, -0.416, 0.046), 0.122)}
RABO_SAL = [(0.024, 0.314, 0.261), (0.038, 0.373, 0.288), (0.054, 0.436, 0.36), (0.058, 0.449, 0.443), (0.047, 0.431, 0.535), (0.022, 0.383, 0.6),
            (-0.009, 0.305, 0.626), (-0.026, 0.179, 0.62), (-0.011, 0.097, 0.434)]
SULCOS_SAL = [(0, 0.61, 0.79), (0, 0.78, 0.62), (0, 0.17, 0.98), (0, -0.08, 1), (0, -0.39, 0.92), (0, -0.62, 0.79), (0, -1, 0.05), (0, -0.94, -0.35)]
GOMOS = [f"rabo{i}" for i in range(1, len(RABO_SAL) - 1)] + ["ferrao"]


def rig_escorpiao(m, g):
    ossos = [RAIZ, osso("corpo", (0, 0.12, 0.2), (0, -0.1, 0.2), "raiz")]
    for n, a, b, pai in zip(GOMOS, RABO_SAL, RABO_SAL[1:], ["corpo"] + GOMOS):
        ossos.append(osso(n, a, b, pai))
    for l, ((ombro, cotovelo, pulso_, ponta), _, _, encaixe, dedo, _) in PINCAS_SAL.items():
        ossos += [osso(f"pinca_{l}_a", ombro, cotovelo, "corpo"), osso(f"pinca_{l}_b", cotovelo, pulso_, f"pinca_{l}_a"),
                  osso(f"garra_{l}", pulso_, ponta, f"pinca_{l}_b"), osso(f"dedo_{l}", encaixe, dedo, f"garra_{l}")]
    for n, (p, _) in PATAS_SAL.items():
        ossos += cadeia_pata(n, p)
    return criar_armadura(ossos)


def passou(co, ponto, normal, h):
    """0 antes do plano, 1 depois, com a mistura de `h` para cada lado."""
    import numpy as np
    n = np.array(normal, float)
    return suave_(np.clip(((co - np.array(ponto)) @ n / np.linalg.norm(n) + h) / (2 * h), 0, 1))


def pesos_do_fio(co, juntas, sulcos, h):
    """Membro enrolado (rabo, pinça): cada ponto é do trecho do fio mais perto dele e só mistura com os vizinhos, no plano do sulco."""
    import numpy as np
    p = np.array(juntas, float)
    t = p[1:] - p[:-1]
    k = np.clip(((co[:, None] - p[:-1]) * t).sum(2) / (t ** 2).sum(1), 0, 1)
    i = np.linalg.norm(co[:, None] - p[:-1] - k[..., None] * t, axis=2).argmin(1)
    W = np.zeros((len(co), len(t)))
    for a in range(len(t)):
        q = i == a
        antes = 1 - passou(co[q], p[a], sulcos[a - 1], h) if a else 0
        depois = passou(co[q], p[a + 1], sulcos[a], h) if a < len(t) - 1 else 0
        W[q, a] = np.maximum(1 - antes - depois, 0)
        if a:
            W[q, a - 1] = antes
        if a < len(t) - 1:
            W[q, a + 1] = depois
    return W


def pesar_escorpiao(m, arm):
    import numpy as np
    from scipy.sparse.csgraph import dijkstra
    junto, rede, co = soldada(m)
    nomes = [b.name for b in arm.data.bones if b.use_deform]
    W = np.zeros((len(co), len(nomes)))
    corpo = np.ones(len(co))
    da_ponta = lambda p: dijkstra(rede, directed=False, indices=junto[np.linalg.norm(co - np.array(p), axis=1).argmin()])[junto]

    def membro(ponta, ate, ossos, pesos, h, anel=None):
        """O que está a menos de `ate` da ponta, andando na malha, e depois do anel (ponto, normal, mistura) de onde o membro sai."""
        d = da_ponta(ponta)
        k = suave_(np.clip((ate + h - d) / (2 * h), 0, 1))
        if anel:  # só vale perto dele: a garra e o ferrão se enrolam de volta para trás do plano
            k = np.where(d > 0.65 * ate, k * passou(co, *anel), k)
        q = k > 0
        corpo[q] -= k[q]
        W[np.ix_(q, [nomes.index(o) for o in ossos])] = pesos(co[q], d[q]) * k[q, None]
    for n, (p, ate) in PATAS_SAL.items():
        membro(p[-1], ate, [f"{n}_{s_}" for s_ in "abc"], lambda c, _, p=p: pesos_da_pata(c, p, 0.013), 0.012)
    for l, (p, sulcos, ate, _, dedo, ate_dedo) in PINCAS_SAL.items():
        sg = 1 if l == "d" else -1
        membro(p[-1], ate, [f"pinca_{l}_a", f"pinca_{l}_b", f"garra_{l}"], lambda c, d, p=p, s_=sulcos: np.where(d[:, None] < 0.27, (0, 0, 1), pesos_do_fio(c, p, s_, 0.011)), 0.014,
               (p[0], (sg, -0.05, 0.12), 0.026))
        d = da_ponta(dedo)
        k, q = suave_(np.clip((ate_dedo + 0.01 - d) / 0.02, 0, 1)), d < ate_dedo + 0.02
        corpo[q], W[q] = 0, 0
        W[q, nomes.index(f"dedo_{l}")], W[q, nomes.index(f"garra_{l}")] = k[q], 1 - k[q]
    membro(RABO_SAL[-1], 0.94, GOMOS, lambda c, _: pesos_do_fio(c, RABO_SAL, SULCOS_SAL[1:], 0.011), 0.03, (RABO_SAL[0], SULCOS_SAL[0], 0.022))
    W[:, nomes.index("corpo")] = np.maximum(corpo, 0)
    for n in nomes:
        m.vertex_groups.new(name=n)
    por_pesos(m, W, nomes)
    m.parent = arm
    m.modifiers.new("Armature", 'ARMATURE').object = arm
    q = W[:, nomes.index("corpo")] > 0.9
    return {"barriga": round(float(co[q, 2].min()), 3), **{n: int(k) for n, k in zip(nomes, (W > 0.5).sum(0))}}


# o rabo em graus, contado do corpo, da base ao ferrão: 0 aponta para trás, 90 para cima, 180 para a frente
REPOUSO_SAL = [math.degrees(math.atan2(b[2] - a[2], b[1] - a[1])) % 360 for a, b in zip(RABO_SAL, RABO_SAL[1:])]
ARMA_SAL = (12, 32, 60, 84, 114, 154, 186, 216)
BATE_SAL = (82, 120, 145, 160, 172, 184, 197, 226)


def rabo_sal(P, sobe, tomba=None, vira=None):
    """sobe(i), tomba(i) e vira(i): quantos graus o gomo i (0 na base, 7 no ferrão) saiu do repouso, contados do corpo, para a
    frente por cima dele, para o lado d e girando em pé."""
    for eixo, f in ((X, sobe), (Y, tomba), (Z, vira)):
        ant = 0.0
        for i, g in enumerate(GOMOS if f else ()):
            P.gira(g, eixo, math.radians(f(i) - ant))
            ant = f(i)


def pinca_sal(P, l, sobe=0.0, frente=0.0, abre=0.0, punho=0.0, dedo=0.0):
    """A partir da guarda (pinças fora do chão, meio abertas). sobe e frente: o braço no ombro; abre: antebraço para fora;
    punho: ergue a ponta da garra; dedo: abre a garra."""
    sg = 1 if l == "d" else -1
    P.gira(f"pinca_{l}_a", Y, -sg * (0.12 + sobe)).gira(f"pinca_{l}_a", Z, -sg * frente)
    P.gira(f"pinca_{l}_b", Z, sg * abre).gira(f"pinca_{l}_b", X, -0.4 * (0.26 + punho))
    P.gira(f"garra_{l}", X, -0.6 * (0.26 + punho)).gira(f"dedo_{l}", Z, -sg * (0.06 + dedo))


def estalo(t, quando):
    """A garra abre devagar, fecha de uma vez e volta."""
    return curva(t, [(quando - 0.1, 0), (quando - 0.02, 0.34), (quando, 0.36), (quando + 0.018, -0.34), (quando + 0.04, -0.28), (quando + 0.12, 0)])


def parado_sal(t):
    P = Pose()
    olha = curva(t, [(0, 0), (0.1, 0), (0.22, 1), (0.4, 1), (0.54, -0.8), (0.7, -0.8), (0.84, 0), (1, 0)])
    P.move("raiz", (0.006 * olha, 0, -0.006 + 0.005 * onda(t, 3))).gira("corpo", Z, 0.05 * olha).gira("corpo", Y, 0.016 * olha)
    P.gira("corpo", X, 0.012 * onda(t, 3, 0.2))
    mira = pulso(t, 0.32, 0.16) + pulso(t, 0.64, 0.16)  # o ferrão se arma e aponta para onde ele olha
    rabo_sal(P, lambda i: 2.5 * onda(t, 3, -0.045 * i) - 0.35 * mira * (REPOUSO_SAL[i] - ARMA_SAL[i]),
             lambda i: (3 + 0.8 * i) * onda(t, 2, 0.1 - 0.05 * i), lambda i: 9 * olha if i > 5 else 0.0)
    for l, f in (("d", 0.0), ("e", 0.37)):
        P_ = 0.5 + 0.5 * onda(t, 2, f)
        pinca_sal(P, l, 0.05 * P_ + 0.12 * pulso(t, 0.3 + f, 0.14), 0.05 * onda(t, 1, f), 0.05 * onda(t, 2, f + 0.3), 0.06 * P_ + 0.1 * pulso(t, 0.3 + f, 0.14),
                  estalo(t, 0.27 + f) + estalo(t, 0.35 + f))
    return P


def pes_parado_sal(t, i, sg):
    ergue = pulso(t, {(1, 1): 0.16, (2, -1): 0.27, (3, 1): 0.45, (1, -1): 0.58, (2, 1): 0.74, (3, -1): 0.88}[(i, int(sg))], 0.028)
    return (0, 0, 0.03 * ergue), 0.3 * ergue


def ataque_sal(t):
    """Encolhe, abre as pinças no alto e puxa o rabo para trás; salta para a frente e o ferrão desce por cima da cabeça, no meio das pinças que fecham."""
    P = Pose()
    arma = lambda t: curva(t, [(0, 0), (0.27, 1), (0.4, 1.07), (GOLPE - 0.02, 0), (1, 0)])
    bate = lambda t: curva(t, [(0.38, 0), (GOLPE - 0.01, 1.05), (0.6, 0.98), (0.7, 1), (0.93, 0), (1, 0)])
    a, b = arma(t), bate(t)
    vai = curva(t, [(0, 0), (0.27, -0.3), (0.4, -0.36), (GOLPE, 1.03), (0.62, 1), (0.72, 0.97), (0.95, 0), (1, 0)])
    treme = pulso(t, 0.33, 0.09) * onda(t, 16)
    P.move("raiz", (0, -0.17 * vai, -0.004 * a + 0.055 * b)).gira("corpo", X, -0.11 * a + 0.29 * b)
    rabo_sal(P, lambda i: arma(t - 0.004 * i) * (ARMA_SAL[i] - REPOUSO_SAL[i]) + bate(t - 0.004 * i) * (BATE_SAL[i] - REPOUSO_SAL[i]) + 0.35 * i * treme)
    for l in "de":
        pinca_sal(P, l, 0.42 * a + 0.1 * b, -0.22 * a + 0.22 * b, 0.3 * a - 0.12 * b, 0.42 * a + 0.12 * b, 0.4 * a - 0.38 * b)
    return P


def pes_ataque_sal(t, i, sg):
    vai = curva(t, [(0.41, 0), (GOLPE - 0.01, 1), (0.74 + 0.016 * i, 1), (0.88 + 0.016 * i, 0), (1, 0)])
    ar = pulso(t, 0.475, 0.07) + pulso(t, 0.81 + 0.016 * i, 0.07)
    return (0, {1: -0.13, 2: -0.09, 3: -0.05}[i] * vai, 0.035 * ar), 0.3 * ar


def dano_sal(t):
    P = Pose()
    k = curva(t, [(0, 0), (0.18, 1), (0.48, -0.22), (0.72, 0.07), (1, 0)])
    P.move("raiz", (0, 0.045 * k, -0.018 * abs(k))).gira("corpo", X, -0.1 * k).gira("corpo", Y, 0.06 * k)
    rabo_sal(P, lambda i: -(8 + 2 * i) * curva(t - 0.02 * i, [(0, 0), (0.18, 1), (0.48, -0.3), (0.72, 0.1), (1, 0)]), lambda i: 1.6 * i * k)
    for l, m_ in (("d", 1.0), ("e", 0.75)):
        pinca_sal(P, l, 0.22 * k * m_, -0.12 * k, -0.25 * k * m_, 0.25 * k, -0.3 * max(0.0, k))
    return P


# caído: o rabo se desenrola para trás e deita no chão em curva (giro em pé de cada gomo)
CAI_SAL = (-20, -42, -30, -10, -4, 0, -2, 10)
CURVA_SAL = (4, 10, 20, 34, 50, 68, 88, 112)
QUEDA_SAL = 0.088


def tombo_sal(t):
    return curva(t, [(0.24, 0), (0.6, 1), (1, 1)])


def morte_sal(t):
    """O rabo se estica num último espasmo, as patas abrem e a barriga bate no chão; as pinças caem abertas e o rabo desaba por último."""
    P = Pose()
    puxa = pulso(t, 0.13, 0.13)
    cai = curva(t, [(0, 0), (0.15, 0), (0.22, 0.1), (0.4, 1.02), (0.47, 0.93), (0.55, 1), (1, 1)])
    aderna = curva(t, [(0.18, 0), (0.42, 1.12), (0.52, 0.88), (0.6, 1), (1, 1)])
    larga = curva(t, [(0.22, 0), (0.45, 1.04), (0.53, 0.92), (0.61, 1), (1, 1)])
    P.move("raiz", (-0.012 * aderna, 0.02 * puxa, 0.012 * puxa - QUEDA_SAL * cai))
    P.gira("corpo", X, -0.12 * puxa + 0.03 * cai).gira("corpo", Y, -0.12 * aderna).gira("corpo", Z, 0.05 * aderna)
    rabo_sal(P, lambda i: -(10 + 3 * i) * puxa + tombo_sal(t - 0.014 * i) * (CAI_SAL[i] - REPOUSO_SAL[i]))
    pinca_sal(P, "d", 0.4 * puxa - 0.05 * larga, -0.1 * puxa - 0.12 * larga, 0.2 * puxa + 0.62 * larga, 0.3 * puxa + 0.06 * larga, 0.35 * puxa + 0.3 * larga)
    pinca_sal(P, "e", 0.4 * puxa - 0.12 * larga, -0.1 * puxa + 0.34 * larga, 0.2 * puxa + 0.16 * larga, 0.3 * puxa - 0.02 * larga, 0.35 * puxa + 0.2 * larga)
    return P


def pes_morte_sal(t, i, sg):
    abre = curva(t, [(0.18, 0), (0.4, 1), (1, 1)])
    x, y = {1: (0.05, -0.05), 2: (0.06, 0.0), 3: (0.045, 0.05)}[i]
    ultimo = 0.02 * (pulso(t, 0.58 + 0.04 * i, 0.04) + 0.6 * pulso(t, 0.7 + 0.05 * i, 0.04))
    fecha = suave((t - 0.6 - 0.04 * i) / 0.24) if sg > 0 else 0.0  # o lado que ficou no alto encolhe as patas
    d = Vector((sg * x * abre, y * abre, 0.02 * pulso(t, 0.3 + 0.02 * i, 0.09) + ultimo))
    return d + fecha * Vector((-0.12 * sg, -0.3 * y, 0.05)), 5 * ultimo + 0.8 * fecha


def extras_sal(P, t, acao):
    k = 1.5 if acao == "correr" else 1.0
    rabo_sal(P, lambda i: 2.2 * k * onda(t, 2, -0.1 - 0.05 * i) + (5.0 if acao == "correr" else 0.0), lambda i: (3 + 0.6 * i) * k * onda(t, 1, 0.12 - 0.045 * i))
    for l, f in (("d", 0.0), ("e", 0.5)):
        pinca_sal(P, l, 0.035 * k * onda(t, 2, f * 0.5), 0.07 * k * onda(t, 1, f + 0.2), 0.05 * k * onda(t, 1, f), 0.05 * k * onda(t, 2, 0.2), 0.08 * k * (0.5 + 0.5 * onda(t, 1, f)))


def deitar_rabo(esq, poses, acao):
    """Na queda o rabo faz a curva no chão, e o gomo que passaria dele para em cima, um depois do outro, da base ao ferrão."""
    raio = (0.05, 0.05, 0.05, 0.05, 0.05, 0.048, 0.042, 0.03)
    for f, po in enumerate(poses if acao == "morrer" else ()):
        ant = 0.0
        for i, (g, r) in enumerate(zip(GOMOS, raio)):
            giro = CURVA_SAL[i] * tombo_sal(f / (len(poses) - 1) - 0.014 * i)
            esq.gira_mundo(po, esq.fk(po), g, Quaternion(Z, math.radians(giro - ant)))
            ant = giro
            M = esq.fk(po)
            h, p = M[g].translation, esq.ponta(M, g)
            if p.z < r:
                d = p - h
                z = max(-d.length, min(d.length, r - h.z))
                plano = Vector((d.x, d.y, 0)).normalized() * math.sqrt(d.length_squared - z * z)
                esq.gira_mundo(po, M, g, d.rotation_difference(plano + Vector((0, 0, z))))


FENDAS["fen_escorpiao_sal"] = dict(
    rig=rig_escorpiao, pesar=pesar_escorpiao,
    anim=anim_seis("fen_escorpiao_sal", (22, 0.6, 0.08, 0.05), (16, 0.5, 0.1, 0.055), {
        "parado": (130, True, parado_sal, passos_besouro(pes_parado_sal)), "atacar": (36, False, ataque_sal, passos_besouro(pes_ataque_sal)),
        "dano": (16, False, dano_sal, None), "morrer": (54, False, morte_sal, passos_besouro(pes_morte_sal))},
        extras_sal, chao={"garra_d": 0.004, "garra_e": 0.004}, fim=deitar_rabo))


# ================================================================ Sapo-Badalo
# Um monte de carne em cima de quatro pernas dobradas. Quem fala é o peso: amassa, estica, cai e treme; o sino balança solto na
# boca e o badalo bate nele por dentro.
TRONCO_SAPO = [(0.012, 0.34, 0.33), (0.016, 0.09, 0.4), (0.02, -0.15, 0.47), (0.0, -0.38, 0.6)]  # anca, meio, nuca, focinho
PATAS_SAPO = {  # ombro, cotovelo, pulso, dedo; quadril, joelho, calcanhar, planta, dedo
    "1_d": [(0.215, -0.1, 0.4), (0.31, -0.115, 0.25), (0.25, -0.19, 0.07), (0.225, -0.3, 0.015)],
    "1_e": [(-0.19, -0.1, 0.39), (-0.25, -0.11, 0.25), (-0.212, -0.18, 0.07), (-0.215, -0.3, 0.015)],
    "2_d": [(0.17, 0.28, 0.31), (0.345, 0.115, 0.265), (0.215, 0.425, 0.165), (0.25, 0.275, 0.05), (0.262, 0.14, 0.012)],
    "2_e": [(-0.16, 0.26, 0.31), (-0.32, 0.065, 0.265), (-0.21, 0.41, 0.165), (-0.25, 0.245, 0.05), (-0.285, 0.11, 0.012)]}
SINO_SAPO = [(0.0245, -0.3053, 0.5182), (-0.0084, -0.3834, 0.337), (0.0302, -0.2913, 0.5166), (-0.0035, -0.3713, 0.3309)]  # coroa e boca do sino; argola e bola do badalo
OLHOS_SAPO = {"d": (0.12, -0.29, 0.645), "e": (-0.085, -0.31, 0.645)}


def ossos_da_pata(n):
    return [f"pata{n}_{x}" for x in "abc"[:len(PATAS_SAPO[n]) - 2]] + [f"pe{n}"]


def rig_sapo(m, g):
    t = TRONCO_SAPO
    ossos = [RAIZ, osso("quadril", t[0], t[1], "raiz"), osso("peito", t[1], t[2], "quadril", liga=True), osso("cabeca", t[2], t[3], "peito", liga=True),
             osso("barriga", (0.015, 0.08, 0.32), (0.015, 0.08, 0.14), "quadril"), osso("papo", (0.02, -0.12, 0.3), (0.02, -0.26, 0.26), "peito"),
             osso("sino", *SINO_SAPO[:2], "cabeca"), osso("badalo", *SINO_SAPO[2:], "sino")]
    ossos += [osso(f"olho_{l}", p, (p[0], p[1] - 0.03, p[2] + 0.02), "cabeca") for l, p in OLHOS_SAPO.items()]
    for n, p in PATAS_SAPO.items():
        nomes = ossos_da_pata(n)
        ossos += [osso(o, p[i], p[i + 1], nomes[i - 1] if i else "peito" if n[0] == "1" else "quadril", liga=i > 0) for i, o in enumerate(nomes)]
    return criar_armadura(ossos)


def pesar_por_dobras(rede, junto, co, nor, sementes, dobra=6.0):
    """Peso de cada região a partir de `sementes` {região: vértices que são só dela}: o valor passa de vizinho a vizinho e quase não
    atravessa uma dobra funda da pele, então a mistura acontece na dobra. Devolve {região: peso de cada vértice}."""
    import numpy as np
    from scipy.sparse import coo_matrix, diags
    from scipy.sparse.linalg import splu
    n = rede.shape[0]
    um = np.zeros(n, int)
    um[junto] = np.arange(len(junto))
    P, N = co[um], np.stack([np.bincount(junto, nor[:, k], n) for k in range(3)], 1)
    N /= np.linalg.norm(N, axis=1)[:, None] + 1e-9
    r = rede.tocoo()
    i, j, L = np.r_[r.row, r.col], np.r_[r.col, r.row], np.r_[r.data, r.data]
    e = (P[j] - P[i]) / L[:, None]
    fundo = np.maximum(0, -((N[j] - N[i]) * e).sum(1))
    c = np.exp(-dobra * fundo) / L + 1e-6
    A = coo_matrix((c, (i, j)), (n, n)).tocsr()
    A = diags(np.asarray(A.sum(1)).ravel() + 1e-9) - A
    preso, dono = np.zeros(n, bool), {k: np.unique(junto[v]) for k, v in sementes.items()}
    for v in dono.values():
        preso[v] = True
    conta = splu(A[~preso][:, ~preso].tocsc())
    saida = {}
    for k, v in dono.items():
        x = np.zeros(n)
        x[v] = 1
        x[~preso] = conta.solve(-(A[~preso][:, preso] @ x[preso]))
        saida[k] = np.clip(x, 0, 1)[junto]
    return saida


def no_trecho(co, a, b):
    """(fração ao longo do trecho a-b, distância até ele) de cada ponto."""
    import numpy as np
    a, b = np.array(a, float), np.array(b, float)
    k = (co - a) @ (b - a) / ((b - a) ** 2).sum()
    return k, np.linalg.norm(co - a - np.clip(k, 0, 1)[:, None] * (b - a), axis=1)


def pesar_sapo(m, arm):
    import numpy as np
    from scipy.sparse.csgraph import connected_components
    junto, rede, co = soldada(m)
    nor = np.array([v.normal[:] for v in m.data.vertices])
    nomes = [b.name for b in arm.data.bones if b.use_deform]
    W = {n: np.zeros(len(co)) for n in nomes}
    peca = connected_components(rede, directed=False)[1][junto]
    da_peca = lambda p: peca == peca[np.linalg.norm(co - np.array(p), axis=1).argmin()]
    sino, badalo = da_peca((-0.008, -0.501, 0.397)), da_peca((0.0, -0.377, 0.303))
    corpo = np.bincount(peca).argmax() == peca
    x, y, z = co.T
    sementes = {"tronco": corpo & (((z > 0.44) & (y > -0.22)) | ((np.abs(x - 0.015) < 0.11) & (z > 0.08)) | (y < -0.34) & (z > 0.4))}
    for n, p in PATAS_SAPO.items():
        ossos = ossos_da_pata(n)
        # até onde a semente chega em cada trecho, e a que distância do osso ainda é dele
        faixa = {"a": (0.45, 0.72, 0.1), "b": (0.3, 0.7, 0.085), "pe": (0.12, 9, 0.2)} if n[0] == "1" else {
            "a": (0.45, 0.85, 0.085), "b": (0.25, 0.72, 0.095), "c": (0.4, 0.7, 0.08), "pe": (0.12, 9, 0.2)}
        dist = {o: no_trecho(co, p[i], p[i + 1]) for i, o in enumerate(ossos)}
        for o in ossos:
            de, ate, raio = faixa["pe" if o.startswith("pe") else o[-1]]
            k, d = dist[o]
            outros = np.min([dist[q][1] for q in ossos if q != o], axis=0)
            sementes[o] = corpo & (k > de) & (k < ate) & (d < raio) & (d < outros - 0.004) & (np.sign(x) == (1 if n[-1] == "d" else -1)) & ~sementes["tronco"]
            if o.startswith("pe"):
                sementes[o] &= z < 0.08  # os dedos passam por baixo da barriga
    print("SEMENTES", {k: int(v.sum()) for k, v in sementes.items()})
    pele = np.nonzero(corpo)[0]
    _, novo = np.unique(junto[pele], return_inverse=True)
    usa = np.unique(junto[pele])
    H = pesar_por_dobras(rede[usa][:, usa], novo, co[pele], nor[pele], {k: np.nonzero(v[pele])[0] for k, v in sementes.items()})
    resto = np.ones(len(co))
    for o, w in H.items():
        if o != "tronco":
            W[o][pele] = w
            resto[pele] -= w
    resto = np.maximum(resto, 0)
    # o tronco: cabeça, peito e anca em faixas largas; barriga, papo e olhos por cima
    cabeca = passou(co, (0, -0.17, 0.49), (0, -0.86, 0.5), 0.085)
    frente = passou(co, (0, 0.1, 0.4), (0, -1, 0), 0.17)
    W["cabeca"] += resto * cabeca
    W["peito"] += resto * (1 - cabeca) * frente
    W["quadril"] += resto * (1 - cabeca) * (1 - frente)
    bar = 0.85 * (1 - passou(co, (0, 0, 0.24), (0, 0, 1), 0.13)) * resto
    W["barriga"] = bar
    for n in ("cabeca", "peito", "quadril"):
        W[n] *= 1 - 0.85 * (1 - passou(co, (0, 0, 0.24), (0, 0, 1), 0.13))
    pp = 0.9 * suave_(np.clip(1.25 - np.linalg.norm((co - [0.02, -0.25, 0.25]) / [0.2, 0.13, 0.13], axis=1), 0, 1)) * resto
    for n in ("cabeca", "peito", "quadril", "barriga"):
        W[n] *= 1 - pp / np.maximum(resto, 1e-6)
    W["papo"] = pp
    for l, p in OLHOS_SAPO.items():
        k = suave_(np.clip(1.6 - np.linalg.norm(co - np.array(p), axis=1) / 0.038, 0, 1)) * resto
        for n in ("cabeca", "peito"):
            W[n] *= 1 - k
        W[f"olho_{l}"] = k
    for q, n in ((sino, "sino"), (badalo, "badalo")):
        for o in nomes:
            W[o][q] = 1.0 if o == n else 0.0
    W = np.stack([W[n] for n in nomes], 1)
    for n in nomes:
        m.vertex_groups.new(name=n)
    por_pesos(m, W, nomes)
    m.parent = arm
    m.modifiers.new("Armature", 'ARMATURE').object = arm
    return {n: int(k) for n, k in zip(nomes, (W > 0.5).sum(0))}


FASES_SAPO = {"2_e": 0.0, "1_e": 0.25, "2_d": 0.5, "1_d": 0.75}  # andando, uma pata por vez
FASES_PULO = {"1_d": 0.0, "1_e": 0.985, "2_d": 0.87, "2_e": 0.855}


def sino_sapo(P, frente=0.0, lado=0.0, bola_frente=0.0, bola_lado=0.0):
    """O sino para fora da garganta e para o lado d; o badalo, contado do sino."""
    P.gira("sino", X, -frente).gira("sino", Y, -lado)
    P.gira("badalo", X, -bola_frente).gira("badalo", Y, -bola_lado)


def toque(t, quando, forca=1.0, vezes=5, cai=0.09):
    """O sino depois da batida: balança depressa e vai parando."""
    u = t - quando
    return forca * math.sin(TAU * vezes * u) * math.exp(-u / cai) if u > 0 else 0.0


# morto: por onde anda cada pulso e cada tornozelo, contado do corpo {pata: [(momento, lugar)]}, e o giro final do pé
MOLES_SAPO = {
    "1_e": ([(0.13, None), (0.24, (-0.42, -0.24, 0.3)), (0.36, (-0.4, -0.3, 0.42)), (0.48, (-0.36, -0.33, 0.16)), (0.6, (-0.43, -0.17, 0.27)), (0.7, (-0.38, -0.28, 0.17)), (0.82, (-0.41, -0.24, 0.23)), (1, (-0.415, -0.23, 0.235))], 0.7),
    "2_e": ([(0.17, None), (0.28, (-0.42, 0.44, 0.12)), (0.38, (-0.5, 0.5, 0.26)), (0.5, (-0.3, 0.36, 0.05)), (0.6, (-0.45, 0.56, 0.18)), (0.7, (-0.33, 0.4, 0.05)), (0.8, (-0.42, 0.5, 0.13)), (0.87, (-0.38, 0.45, 0.1)), (0.93, (-0.42, 0.5, 0.14)), (1, (-0.42, 0.49, 0.135))], 0.8),
    "1_d": ([(0.27, None), (0.38, (0.3, -0.3, 0.17)), (0.5, (0.37, -0.31, 0.15)), (0.6, (0.44, -0.2, 0.26)), (0.7, (0.39, -0.28, 0.18)), (0.8, (0.44, -0.22, 0.27)), (1, (0.44, -0.21, 0.285))], 0.7),
    "2_d": ([(0.29, None), (0.4, (0.3, 0.42, 0.1)), (0.5, (0.36, 0.54, 0.08)), (0.6, (0.33, 0.38, 0.04)), (0.7, (0.45, 0.52, 0.16)), (0.8, (0.4, 0.43, 0.12)), (0.9, (0.46, 0.46, 0.18)), (1, (0.46, 0.46, 0.19))], 0.8)}


def trilha(pontos):
    """Curva que passa pelos pontos [(momento, valor)] sem parar em nenhum e sem passar deles."""
    from scipy.interpolate import PchipInterpolator
    f = PchipInterpolator(*zip(*pontos))
    return lambda t: f(min(max(t, pontos[0][0]), pontos[-1][0]))


def membros_moles(esq, pn, poses, moles):
    """Depois que solta o chão, cada pata segue um caminho contado do corpo, que gira por baixo dela, e o pé fica mole."""
    n = len(poses) - 1
    for nome, (pontos, pende) in moles.items():
        pe = pn.pes[nome]
        ossos, sola = pe["ossos"], pe["sola"]
        pai = esq.pai[ossos[0]]
        solta = math.ceil(pontos[0][0] * n) - 1  # o último quadro com o pé no chão
        corpo = lambda M: M[pai] @ esq.rep[pai].inverted()
        M = esq.fk(poses[solta])
        inicio = corpo(M).inverted() @ esq.ponta(M, ossos[-1])
        vai = [trilha([(solta / n if p is None else k, (p or inicio)[e]) for k, p in pontos]) for e in range(3)]
        pe0 = poses[solta][sola][0].copy()
        for f in range(solta + 1, n + 1):
            po = poses[f]
            for o in ossos:
                po[o][0] = poses[f - 1][o][0].copy()
            M = esq.fk(po)
            esq.alcancar(po, M, ossos, corpo(M) @ Vector([float(c(f / n)) for c in vai]), pe["eixos"])
            po[sola][0] = pe0.slerp(Quaternion(l_eixo(esq, sola, X), pende), suave((f - solta) / (0.25 * n)))


def l_eixo(esq, osso, eixo):
    """Um eixo do mundo, em repouso, nos eixos do osso."""
    return esq.rep[osso].to_quaternion().inverted() @ Vector(eixo)


def no_chao(esq, pele, poses, quais, de, folga=150):
    """O corpo nunca entra no chão e, a partir de `de`, descansa nele. `folga`: quantos vértices podem passar (as folhas amassadas)."""
    import numpy as np
    n, raiz, dz = len(poses) - 1, esq.ordem[0], []
    for f, po in enumerate(poses):
        baixo = float(np.partition(pele.alturas(esq.fk(po), quais), folga)[folga])
        k = suave((f / n - de + 0.1) / 0.1)
        dz.append(max(0.0, -baixo) * (1 - k) - baixo * k)
    for f, po in enumerate(poses):
        perto = [(dz[min(n, max(0, f + d))], math.exp(-0.5 * (d / 1.2) ** 2)) for d in range(-3, 4)]
        po[raiz][1] = po[raiz][1] + l_arm(esq.arm.pose.bones[raiz], (0, 0, sum(a * b for a, b in perto) / sum(b for _, b in perto)))


def sino_solto(esq, poses):
    """O sino escapa da boca quando o corpo bate de lado, cai, quica e rola em arco, como rola um sino: a boca larga dá a volta em
    torno da ponta estreita. Dentro dele o badalo cai para onde é baixo."""
    n = len(poses) - 1
    coroa, boca = Vector(SINO_SAPO[0]), Vector(SINO_SAPO[1])
    eixo = (boca - coroa).normalized()
    raio, fino, comp = 0.127, 0.082, 0.2     # raio na boca e no ombro, e a distância entre eles
    deita = math.asin((raio - fino) / comp)  # deitado, o eixo aponta um pouco para cima do lado da boca
    volta = raio / math.sin(deita)           # da ponta do cone até a beira da boca
    fs = round(0.4 * n)
    solta, bate, fim = fs / n, 0.57, 0.94
    M0 = esq.fk(poses[fs])["sino"] @ esq.rep["sino"].inverted()
    meio = coroa + eixo * 0.1
    p0, q0 = M0 @ meio, M0.to_quaternion()
    rola = trilha([(0, 0), (bate, 0.0), (0.65, -0.32), (0.75, -0.66), (0.84, -0.83), (0.9, -0.79), (fim, -0.78), (1, -0.78)])
    rumo0 = math.atan2(-1.0, 0.1)            # para onde a boca do sino olha ao cair

    def no_piso(t):
        """(lugar do meio do sino, giro) dele deitado, depois de rolar rola(t) em volta da ponta do cone."""
        g = float(rola(t))
        r = rumo0 + g
        frente = Vector((math.cos(r) * math.cos(deita), math.sin(r) * math.cos(deita), math.sin(deita)))
        ponta = cai + Vector((-math.cos(rumo0), -math.sin(rumo0), 0)) * volta * math.cos(deita)
        c = ponta + frente * (volta * math.cos(deita) - comp / 2)
        q = Quaternion(frente, -g * volta / raio) @ Quaternion(Z, g) @ base
        return c, q
    cai = Vector((p0.x - 0.03, p0.y - 0.36, 0.0))  # onde a beira da boca toca o chão
    f0 = Vector((math.cos(rumo0) * math.cos(deita), math.sin(rumo0) * math.cos(deita), math.sin(deita)))
    base = (q0 @ eixo).rotation_difference(f0) @ q0
    alto = no_piso(bate)[0].z
    for f in range(fs, n + 1):
        t = f / n
        c, q = no_piso(max(t, bate))
        if t < bate:
            u = (t - solta) / (bate - solta)
            c = Vector((p0.x + (c.x - p0.x) * u, p0.y + (c.y - p0.y) * (1 - (1 - u) ** 1.6), p0.z + 0.05 * math.sin(math.pi * u) * (1 - u) + (alto - p0.z) * u * u))
            q = q0.slerp(q if q0.dot(q) >= 0 else -q, suave(u) * 0.6 + 0.4 * u)
        else:
            for quando, largo, sobe in ((0.62, 0.05, 0.05), (0.695, 0.025, 0.014)):
                c.z += sobe * max(0.0, 1 - ((t - quando) / largo) ** 2)
        W = Matrix.Translation(c) @ q.to_matrix().to_4x4() @ Matrix.Translation(-meio) @ esq.rep["sino"]
        M = esq.fk(poses[f])
        B = (M[esq.pai["sino"]] @ esq.loc["sino"]).inverted() @ W
        poses[f]["sino"][0], poses[f]["sino"][1] = B.to_quaternion(), B.translation.copy()
    # o badalo: um pêndulo que pende para baixo dentro do sino e bate nas paredes
    a, v = Vector((0, 0)), Vector((0, 0))
    q_b = esq.rep["badalo"].to_quaternion()
    haste = (Vector(SINO_SAPO[3]) - Vector(SINO_SAPO[2])).normalized()
    lx = haste.orthogonal().normalized()
    ly = haste.cross(lx)
    for f in range(0, n + 1):
        M = esq.fk(poses[f])
        g = (M["sino"].to_quaternion() @ esq.rep["sino"].to_quaternion().inverted()).inverted() @ Vector((0, 0, -1))
        for _ in range(8):
            v += (Vector((g.dot(lx), g.dot(ly))) * 0.045 - v * 0.012)
            a += v / 8 * 0.5
            if a.length > 0.33:  # bateu no bronze
                e = a.normalized()
                a = e * 0.33
                v -= e * max(0.0, v.dot(e)) * 1.45
        gira = Quaternion(haste.cross(lx * a.x + ly * a.y).normalized(), a.length) if a.length > 1e-6 else Quaternion()
        poses[f]["badalo"][0] = q_b.inverted() @ gira @ q_b


def anim_sapo(arm):
    esq = Esqueleto(arm)
    pele = Pele(arm, esq)
    pn = Pernas(esq)
    for n in PATAS_SAPO:
        o = ossos_da_pata(n)
        pn.por(n, o[:-1], {q: (X, Y, Z) for q in o[:-1]}, sola=o[-1])
    pn.calcar(pele)
    molas = [Mola(["barriga"], 2.4, 0.22, 0.6), Mola(["cabeca"], 3.2, 0.5, 0.35), Mola(["sino"], 1.7, 0.16, 0.45), Mola(["badalo"], 2.3, 0.1, 0.9)]
    incha = {}  # clipe -> papo(t), barriga(t)

    def fim(poses, clipe):
        """O sino não entra na garganta e o badalo não atravessa o bronze; papo e barriga enchem."""
        rep = {o: esq.rep[o].to_quaternion() for o in ("sino", "badalo")}
        papo, barriga = incha.get(clipe, (lambda t: 1.0, lambda t: 1.0))
        for i, po in enumerate(poses):
            t = i / (len(poses) - 1)
            for o, (tras, frente, lado) in (("sino", (0.05, 0.6, 0.2)), ("badalo", (0.3, 0.3, 0.3))):
                q = rep[o] @ po[o][0] @ rep[o].inverted()
                q = q if q.w >= 0 else -q
                e = q.axis * q.angle if q.angle > 1e-6 else Vector()
                macio = lambda v, a, b: (b * math.tanh(v / b) if v > 0 else -a * math.tanh(-v / a))
                e = Vector((-macio(-e.x, tras, frente), macio(e.y, lado, lado), 0.5 * e.z))
                po[o][0] = rep[o].inverted() @ (Quaternion(e.normalized(), e.length) if e.length > 1e-6 else Quaternion()) @ rep[o]
            k, b_ = papo(t), barriga(t)
            po["papo"].append(Vector((k, k, k)))
            po["barriga"].append(Vector((b_, 2 - b_, b_)))
        if clipe == "morrer":
            membros_moles(esq, pn, poses, MOLES_SAPO)
            no_chao(esq, pele, poses, pele.de([o for o in esq.ordem if o not in ("sino", "badalo")]), 0.3)
            sino_solto(esq, poses)

    def clipe(nome, quadros, pose, laco, pes, inchar=None, **k):
        if inchar:
            incha[nome] = inchar
        amostrar_fluido(arm, nome, quadros, pose, laco, pn if pes is not False else None, pes or None, molas, esq, fim=lambda poses: fim(poses, nome), **k)

    # ---- andar: arrasta o peso de um lado para o outro, uma pata por vez
    ma = Marcha(36, 0.66, 0.1, 0.06, FASES_SAPO)

    def andar(t):
        P = Pose()
        P.move("quadril", (-0.02 * onda(t, 1, 0.05), 0, -0.02 + 0.009 * onda(t, 2, 0.1)))
        P.gira("quadril", Y, 0.045 * onda(t, 1, 0.05)).gira("quadril", Z, -0.05 * math.cos(TAU * (t - 0.4))).gira("quadril", X, 0.018 * onda(t, 2, 0.3))
        P.gira("peito", Z, -0.075 * math.cos(TAU * (t - 0.1)) + 0.05 * math.cos(TAU * (t - 0.4))).gira("peito", Y, -0.02 * onda(t, 1, 0.12))
        P.gira("cabeca", Z, 0.06 * math.cos(TAU * (t - 0.1))).gira("cabeca", X, 0.035 * onda(t, 2, 0.05)).gira("cabeca", Y, -0.03 * onda(t, 1, 0.05))
        P.move("barriga", (0, 0, -0.008 * onda(t, 2, -0.02)))
        sino_sapo(P, 0.05 + 0.05 * onda(t, 2, 0.25), 0.09 * onda(t, 1, -0.08), 0.12 * onda(t, 2, 0.05), 0.22 * onda(t, 1, -0.22))
        return P

    def pes_andar(t):
        r, so = {}, {}
        for n in ma.fases:
            d, ar, u, k = ma.pe(n, t)
            r[n] = d
            so[n] = (0.35 * suave((k - 0.72) / 0.28) if n[0] == "2" else 0.2 * suave((k - 0.75) / 0.25)) if u is None else (0.35 if n[0] == "2" else 0.2) * (1 - suave(u / 0.6)) + 0.25 * ar
        return r, so
    clipe("andar", ma.quadros, andar, True, pes_andar, (lambda t: 1.03 + 0.03 * onda(t, 4), lambda t: 1 + 0.012 * onda(t, 2, 0.1)))

    # ---- correr: o pulo pesado. As mãos caem primeiro, as pernas de trás chegam logo, o corpo amassa e estica
    mc = Marcha(34, 0.4, 0.125, 0.05, FASES_PULO)
    alto, solta = 0.1, 0.145 + mc.apoio

    def voo(t):
        u = (t - solta + 0.02) / (1 - solta + 0.02)
        return 4 * u * (1 - u) if 0 < u < 1 else 0.0

    def correr(t):
        P = Pose()
        v = voo(t)
        amassa = curva(t, [(0, 0.2), (0.17, 1), (0.28, 0.95), (0.47, -0.4), (solta + 0.04, -0.25), (0.8, 0), (1, 0.2)])
        empina = curva(t, [(0, 0.8), (0.12, 0.55), (0.3, -0.1), (0.47, -1), (solta + 0.06, -0.95), (0.85, 0.6), (1, 0.8)])
        P.move("quadril", (0, 0, alto * v - 0.055 * amassa - 0.01))
        P.gira("quadril", X, 0.2 * empina).gira("quadril", Z, 0.02 * onda(t))
        P.gira("peito", X, 0.06 * amassa - 0.04 * empina)
        P.gira("cabeca", X, -0.17 * empina - 0.06 * amassa)
        P.move("barriga", (0, 0, 0.03 * max(0.0, amassa) - 0.02 * v))
        sino_sapo(P, 0.05 + 0.3 * pulso(t, 0.1, 0.16) - 0.1 * pulso(t, 0.5, 0.15) + toque(t, 0.1, 0.05, 6, 0.12), 0.0, 0.3 * pulso(t, 0.12, 0.1) - 0.3 * pulso(t, 0.24, 0.1) + 0.2 * pulso(t, 0.7, 0.2), 0.05 * onda(t))
        return P

    def pes_correr(t):
        r, so = {}, {}
        for n in FASES_PULO:
            d, ar, u, k = mc.pe(n, t)
            if n[0] == "2":
                if u is None:  # no fim do apoio o calcanhar sobe e o dedo empurra
                    so[n] = 0.7 * suave((k - 0.55) / 0.45)
                else:  # sai esticada para trás e se recolhe antes de cair
                    d = d + Vector((0, 0.12 * pulso(u, 0.25, 0.35), 0.85 * alto * voo(t)))
                    so[n] = 0.7 * (1 - suave(u / 0.9)) + 0.45 * pulso(u, 0.3, 0.35)
            elif u is None:
                so[n] = 0.3 * suave((k - 0.75) / 0.25)
            else:
                d = d + Vector((0, -0.03 * pulso(u, 0.75, 0.3), 0.95 * alto * voo(t)))
                so[n] = 0.5 * pulso(u, 0.35, 0.4) - 0.3 * pulso(u, 0.9, 0.14)
            r[n] = d
        return r, so
    clipe("correr", mc.quadros, correr, True, pes_correr, (lambda t: 1 + 0.16 * pulso(t, 0.16, 0.16) - 0.05 * pulso(t, 0.5, 0.2), lambda t: 1 + 0.05 * pulso(t, 0.2, 0.18) - 0.03 * pulso(t, 0.6, 0.25)))

    # ---- parado: respira, olha aos arrancos, pisca com o olho para dentro e, uma vez por ciclo, coaxa: o papo enche e empurra o sino
    coaxa = lambda t: curva(t, [(0.6, 0), (0.7, 1), (0.725, 1.02), (0.76, 0.35), (0.79, 0.75), (0.83, 0), (1, 0)])
    pisca = lambda t: sum(pulso(t, q, 0.022) for q in (0.14, 0.4, 0.44, 0.76, 0.93))

    def olhos(P, fecha):
        for l in OLHOS_SAPO:
            P.move(f"olho_{l}", (0, 0.012 * fecha, -0.024 * fecha))

    def parado(t):
        P = Pose()
        olha = curva(t, [(0, 0), (0.12, 0), (0.17, 1), (0.38, 1), (0.43, -0.7), (0.56, -0.7), (0.61, 0), (1, 0)])
        lado = curva(t, [(0, 0), (0.24, 1), (0.5, -0.8), (0.72, 0), (1, 0)])
        r, c = onda(t, 4), coaxa(t)
        P.move("quadril", (0.018 * lado, 0, -0.008 + 0.006 * r - 0.012 * c)).gira("quadril", Y, 0.03 * lado).gira("quadril", X, 0.012 * r)
        P.gira("peito", X, -0.018 * r - 0.05 * c).gira("peito", Z, 0.05 * olha)
        P.gira("cabeca", Z, 0.16 * olha).gira("cabeca", Y, -0.07 * olha).gira("cabeca", X, 0.02 * onda(t, 4, -0.2) - 0.07 * c)
        sino_sapo(P, 0.02 + 0.34 * c + toque(t, 0.765, 0.07, 14, 0.06), 0.05 * onda(t, 2, 0.1) - 0.05 * olha, 0.12 * onda(t, 3) + 0.35 * c - 0.5 * pulso(t, 0.765, 0.03) + toque(t, 0.78, 0.2, 10, 0.07), 0.1 * onda(t, 2, 0.3))
        olhos(P, min(1.0, pisca(t)))
        return P

    def pes_parado(t):
        e = {"1_d": 0.045 * pulso(t, 0.5, 0.04), "1_e": 0.045 * pulso(t, 0.22, 0.04)}
        return {n: Vector((0, 0, e.get(n, 0))) for n in PATAS_SAPO}, {n: 7 * v for n, v in e.items()}
    clipe("parado", 140, parado, True, pes_parado, (lambda t: 1.02 + 0.035 * onda(t, 18) * (1 - pulso(t, 0.72, 0.16)) + 0.4 * coaxa(t), lambda t: 1 + 0.02 * onda(t, 4, -0.05)))

    # ---- atacar: agacha, empina com as mãos no alto e despenca com o corpo todo; o sino bate junto
    BATE = GOLPE + 0.005

    def atacar(t):
        P = Pose()
        agacha = pulso(t, 0.1, 0.12)
        prep = curva(t, [(0.04, 0), (0.2, 0.42), (0.38, 1), (0.45, 1.05), (BATE, 0), (1, 0)])
        vai = curva(t, [(0.45, 0), (BATE, 1), (0.6, 0.92), (0.72, 0.8), (0.95, 0), (1, 0)])
        quica = pulso(t, 0.665, 0.07)
        enche = curva(t, [(0, 0), (0.15, 0.55), (0.3, 1), (0.46, 1), (BATE, 0), (1, 0)])  # o papo cheio empurra o sino para a frente
        P.move("quadril", (0, 0.05 * agacha + 0.06 * prep - 0.05 * vai, -0.035 * agacha + 0.1 * prep + 0.07 * pulso(t, 0.475, 0.07) - 0.07 * vai + 0.012 * quica))
        P.gira("quadril", X, 0.05 * agacha - 0.62 * prep + 0.13 * vai - 0.05 * quica)
        P.gira("peito", X, 0.04 * agacha - 0.16 * prep + 0.05 * vai)
        P.gira("cabeca", X, 0.05 * agacha + 0.36 * prep - 0.13 * vai + 0.05 * quica)
        P.move("barriga", (0, -0.02 * prep, -0.03 * prep + 0.045 * vai))
        sino_sapo(P, 0.02 + 0.12 * agacha + 0.46 * enche + 0.3 * pulso(t, BATE + 0.05, 0.09) + toque(t, BATE + 0.03, 0.13, 9, 0.12), toque(t, BATE + 0.05, 0.06, 7, 0.14),
                  -0.2 * prep + 0.5 * pulso(t, BATE + 0.02, 0.05) + toque(t, BATE + 0.03, 0.45, 8, 0.14), toque(t, BATE + 0.04, 0.2, 6, 0.14))
        olhos(P, max(pulso(t, BATE + 0.03, 0.07), 0.7 * agacha))
        return P

    def pes_atacar(t):
        r, so = {}, {}
        for i, l in enumerate("de"):
            sg = 1 if l == "d" else -1
            sobe = curva(t, [(0.1, 0), (0.34 + 0.02 * i, 1), (0.45, 1.05), (BATE + 0.005 * i, 0), (1, 0)])
            vai = curva(t, [(0.44, 0), (BATE, 1), (0.82 + 0.05 * i, 1), (0.92 + 0.05 * i, 0), (1, 0)])
            r[f"1_{l}"] = Vector((0.03 * sg * sobe + 0.02 * sg * vai, 0.03 * sobe - 0.06 * vai, 0.36 * sobe + 0.03 * pulso(t, 0.87 + 0.05 * i, 0.055)))
            so[f"1_{l}"] = 0.55 * sobe
            r[f"2_{l}"] = Vector((0, 0, 0.03 * pulso(t, 0.475, 0.06)))
            so[f"2_{l}"] = 0.22 * prep_pe(t)
        return r, so
    prep_pe = lambda t: curva(t, [(0.15, 0), (0.36, 0.6), (0.48, 1.0), (BATE, 0), (1, 0)])
    clipe("atacar", 36, atacar, False, pes_atacar, (lambda t: 1 + 0.27 * curva(t, [(0, 0), (0.2, 0.35), (0.42, 1), (0.48, 1), (BATE + 0.02, -0.35), (0.7, 0.1), (1, 0)]),
                                                    lambda t: 1 + 0.03 * curva(t, [(0, 0), (0.4, -1), (0.5, -1), (BATE + 0.02, 2.4), (0.66, 0.6), (0.72, 1.3), (0.85, 0), (1, 0)])))

    # ---- dano: encolhe para trás, o olho afunda e o sino bate
    def dano(t):
        P = Pose()
        k = curva(t, [(0, 0), (0.18, 1), (0.46, -0.22), (0.72, 0.07), (1, 0)])
        P.move("quadril", (0.015 * k, 0.05 * k, -0.03 * abs(k))).gira("quadril", X, -0.08 * k).gira("quadril", Y, 0.06 * k)
        P.gira("peito", Z, 0.07 * k).gira("cabeca", X, -0.13 * k).gira("cabeca", Z, 0.14 * k)
        sino_sapo(P, 0.28 * max(0.0, k) + toque(t, 0.2, 0.12, 4, 0.2), 0.12 * k, toque(t, 0.12, 0.4, 3, 0.25), -0.2 * k)
        olhos(P, pulso(t, 0.2, 0.22))
        return P
    clipe("dano", 16, dano, False, None, (lambda t: 1 + 0.12 * pulso(t, 0.3, 0.25), lambda t: 1 - 0.02 * pulso(t, 0.2, 0.2) + 0.03 * pulso(t, 0.45, 0.2)))

    # ---- morrer: perde o pé de um lado, rola como um barril até ficar de barriga para cima, e o sino que ele engoliu sai rolando
    vira = trilha([(0, 0), (0.09, -0.09), (0.15, -0.05), (0.25, 0.4), (0.35, 1.3), (0.43, 1.75), (0.52, 2.3), (0.6, 2.78), (0.68, 2.62), (0.77, 2.72), (0.87, 2.67), (1, 2.68)])
    anda = trilha([(0, 0), (0.09, -0.02), (0.16, 0), (0.25, 0.06), (0.35, 0.21), (0.43, 0.27), (0.6, 0.37), (0.68, 0.355), (0.77, 0.365), (1, 0.365)])

    def morrer(t):
        P = Pose()
        a, golpe = vira(t), pulso(t, 0.09, 0.09)
        mole = suave((t - 0.3) / 0.4)
        P.move("quadril", (anda(t), 0.03 * golpe, 0.0)).gira("quadril", X, -0.1 * golpe + 0.03 * mole).gira("quadril", Y, a)
        P.gira("peito", Y, 0.1 * pulso(t, 0.24, 0.12) - 0.07 * pulso(t, 0.42, 0.12))
        P.gira("cabeca", X, -0.22 * golpe + 0.1 * pulso(t, 0.42, 0.12) - 0.14 * mole).gira("cabeca", Z, -0.14 * pulso(t, 0.25, 0.14) + 0.12 * mole)
        P.move("barriga", Vector((math.sin(a), 0, 1 - math.cos(a))) * 0.028)  # a barriga pesa para onde é baixo
        sino_sapo(P, 0.3 * golpe + 0.45 * pulso(t, 0.36, 0.2), 0.3 * suave((t - 0.18) / 0.2), 0.3 * golpe, 0.3 * suave((t - 0.15) / 0.2))
        olhos(P, max(pulso(t, 0.1, 0.1), suave((t - 0.4) / 0.12)))
        return P

    def pes_morrer(t):
        firme = {"1_e": 0.13, "2_e": 0.17, "1_d": 0.27, "2_d": 0.29}
        return {n: Vector() if t < firme[n] else None for n in PATAS_SAPO}, {n: 0.0 for n in PATAS_SAPO}
    clipe("morrer", 66, morrer, False, pes_morrer, (lambda t: 1 + 0.2 * pulso(t, 0.1, 0.1) + 0.15 * pulso(t, 0.36, 0.08) - 0.12 * suave((t - 0.4) / 0.2),
                                                    lambda t: 1 + 0.045 * pulso(t, 0.375, 0.07) + 0.05 * pulso(t, 0.61, 0.07) - 0.02 * pulso(t, 0.68, 0.06)), cai=False)
    guardar_velocidade("fen_sapo_badalo", ma, mc)


FENDAS["fen_sapo_badalo"] = dict(rig=rig_sapo, pesar=pesar_sapo, anim=anim_sapo, amarra=SINO_SAPO[0])


def construir_fenda(nome, origem, destino):
    d = FENDAS[nome]
    m = importar(os.path.join(origem, nome + ".glb"))
    if "cortes" in d:
        fatiar(m, d["cortes"])
    arm = d["rig"](m, None)
    if "pesar" in d:
        info = d["pesar"](m, arm)
    else:
        info = pesar_volume(m, arm, d.get("voxel", 0.01), prende=d.get("prende"), expoente=d.get("expoente", 6.0))
        pesar_soltos(m)
    if "pesos" in d:
        d["pesos"](m, arm)
    if "dura" in d:
        peca_dura(m, d["dura"])
    soldar_pesos(m)
    for ossos, *fundo in d.get("encaixes", []):
        W, nomes = ler_pesos(m)
        encaixe(m, W[:, [i for i, o in enumerate(nomes) if o in ossos]].sum(1) < 0.5, fundo)
    _junto.clear()
    _junto.update(d.get("junto", {}))
    d["anim"](arm)
    exportar(arm, m, os.path.join(destino, nome + ".glb"))
    amarrar(os.path.join(destino, nome + ".glb"), perto=d.get("amarra"))
    print("FENDA", nome, "ossos", len(arm.data.bones), "acoes", [t.name for t in arm.animation_data.nla_tracks], info)


if __name__ == "__main__":
    for _n in sys.argv[3:] or list(FENDAS):
        construir_fenda(_n, sys.argv[1], sys.argv[2])
