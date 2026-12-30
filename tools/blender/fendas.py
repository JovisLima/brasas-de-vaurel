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
# que não dobra)}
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


def anim_seis(nome, andar, correr, clipes, extras, molas=(), baixa=0.0):
    """andar/correr: (quadros, apoio, meio passo, altura do pé). clipes: {nome: (quadros, laço, pose(t), pés(t) ou None)}, pés
    como em amostrar_fluido. extras(P, t, acao): cabeça, pinças e rabo na marcha."""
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
            amostrar_fluido(arm, acao, m.quadros, pose, True, patas_plantadas(esq, pele, P_, m.meio), pes, molas, esq)
        firme = patas_plantadas(esq, pele, P_, 0.0)
        for clipe, (quadros, laco, pose, pes) in clipes.items():
            amostrar_fluido(arm, clipe, quadros, pose, laco, firme, pes, molas, esq, cai=False)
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


def construir_fenda(nome, origem, destino):
    d = FENDAS[nome]
    m = importar(os.path.join(origem, nome + ".glb"))
    arm = d["rig"](m, None)
    if "pesar" in d:
        info = d["pesar"](m, arm)
    else:
        info = pesar_volume(m, arm, d.get("voxel", 0.01), prende=d.get("prende"))
        pesar_soltos(m)
    if "pesos" in d:
        d["pesos"](m, arm)
    if "dura" in d:
        peca_dura(m, d["dura"])
    soldar_pesos(m)
    _junto.clear()
    _junto.update(d.get("junto", {}))
    d["anim"](arm)
    exportar(arm, m, os.path.join(destino, nome + ".glb"))
    amarrar(os.path.join(destino, nome + ".glb"))
    print("FENDA", nome, "ossos", len(arm.data.bones), "acoes", [t.name for t in arm.animation_data.nla_tracks], info)


if __name__ == "__main__":
    for _n in sys.argv[3:] or list(FENDAS):
        construir_fenda(_n, sys.argv[1], sys.argv[2])
