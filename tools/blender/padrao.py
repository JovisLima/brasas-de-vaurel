# As criaturas refeitas no estilo dos monstros da noite (tools/separar_padrao.py): esqueleto, pesos e clipes. O movimento é o
# de anim_fluida.py, que elas já usavam; aqui ficam as medidas da malha nova.
#
#   python3 tools/blender/padrao.py <pasta com os .glb separados> assets/modelos/tripo [nomes...]
#
# As linhas PASSO vão para "marcha" em scripts/inimigo_tripo.gd. Lado "d" é x > 0, o bicho olha para -Y.
import os
import sys

_aqui = os.path.dirname(os.path.abspath(__file__))
_eu, __name__ = __name__, "padrao"
exec(open(os.path.join(_aqui, "noite.py"), encoding="utf-8").read(), globals())
__name__ = _eu
from mathutils import geometry

# ---------------------------------------------------------------- quatro patas (ver QUATRO em kit_criaturas.py)
QUATRO.update({
    "fau_lobo": dict(corpo=(0.38, 0.38), nuca=(-0.35, 0.44), focinho=(-0.5, 0.37), rabo=[(0.27, 0.39), (0.34, 0.3), (0.41, 0.2), (0.49, 0.08)], orelhas=(0.05, -0.415, 0.525)),
    "fau_potro": dict(corpo=(0.42, 0.42), nuca=(-0.35, 0.59), focinho=(-0.49, 0.48), rabo=[(0.26, 0.47), (0.33, 0.42), (0.38, 0.25), (0.48, 0.07)], orelhas=(0.035, -0.41, 0.66)),
    "fau_lhama": dict(corpo=(0.46, 0.46), nuca=(-0.36, 0.78), focinho=(-0.5, 0.76), rabo=[(0.34, 0.57), (0.38, 0.62), (0.44, 0.62), (0.47, 0.48)], orelhas=(0.05, -0.39, 0.9), lim=0.4),
    "fau_carneiro": dict(corpo=(0.46, 0.46), nuca=(-0.32, 0.66), focinho=(-0.5, 0.58), rabo=[(0.43, 0.55), (0.46, 0.53), (0.5, 0.49)], lim=0.46),
    "fau_javali": dict(corpo=(0.36, 0.38), nuca=(-0.26, 0.38), focinho=(-0.49, 0.22), rabo=[(0.37, 0.45), (0.42, 0.41), (0.46, 0.35), (0.49, 0.28)], orelhas=(0.11, -0.33, 0.45), lim=0.46),
    "fau_urso_cinza": dict(corpo=(0.42, 0.42), nuca=(-0.27, 0.45), focinho=(-0.5, 0.35), rabo=[(0.46, 0.42), (0.475, 0.4), (0.49, 0.38)], orelhas=(0.09, -0.36, 0.5), lim=0.48),
    "bic_brasalisco": dict(corpo=(0.25, 0.24), nuca=(-0.33, 0.38), focinho=(-0.5, 0.37), rabo=[(0.1, 0.25), (0.24, 0.2), (0.4, 0.17), (0.48, 0.32), (0.37, 0.5)], lim=0.22),
})
TORNOZELO.update(lobo=0.05, potro=0.08, lhama=0.065, carneiro=0.06, javali=0.05, urso=0.07, brasalisco=0.05)
MARCHA_QUATRO.update({
    "lobo": ("bote", 0.2, 0.8, (18, 0.62, 0.12, 0.055), (17, 0.31, 0.19, 0.09), FASES_GALOPE),
    "potro": ("cabecada", 0.35, 0.9, (20, 0.62, 0.12, 0.06), (16, 0.34, 0.18, 0.09), FASES_GALOPE),
    "lhama": ("cabecada", 0.3, 0.7, (22, 0.62, 0.11, 0.06), (17, 0.34, 0.16, 0.09), FASES_GALOPE),
    "carneiro": ("cabecada", 0.6, 0.8, (18, 0.62, 0.08, 0.045), (14, 0.38, 0.12, 0.065), FASES_GALOPE),
    "javali": ("cabecada", 0.8, 0.7, (18, 0.62, 0.09, 0.045), (15, 0.36, 0.14, 0.07), FASES_GALOPE),
    "urso": ("patada", 1.0, 0.6, (26, 0.64, 0.12, 0.055), (18, 0.4, 0.17, 0.08), FASES_GALOPE),
    "brasalisco": ("mordida", 0.3, 0.4, (18, 0.6, 0.08, 0.04), (13, 0.46, 0.11, 0.055), FASES_TROTE),
})
GESTOS_QUATRO.update(potro=("pastar",), carneiro=("pastar",), lhama=("pastar",), urso=("farejar",))



def amaciar(vezes, de=0.0, presos=()):
    """Espalha os pesos de vértice em vértice, por cima das emendas da textura: a lã acompanha a perna e o pescoço sem
    amassar num ponto só. Abaixo da altura `de` (as pernas) e nos ossos `presos` (rabo, orelha) fica como está."""
    import numpy as np
    from scipy.sparse import coo_matrix, diags

    def acerto(m, arm):
        co = pontos_da_malha(m)
        _, junto = np.unique(co.round(5), axis=0, return_inverse=True)
        junto = junto.ravel()
        n, nomes = junto.max() + 1, [g.name for g in m.vertex_groups]
        W, z = np.zeros((n, len(nomes))), np.zeros(n)
        z[junto] = co[:, 2]
        for v in m.data.vertices:
            for g in v.groups:
                W[junto[v.index], g.group] = g.weight
        E = junto[np.array([e.vertices[:] for e in m.data.edges])]
        A = coo_matrix((np.ones(2 * len(E)), (np.r_[E[:, 0], E[:, 1]], np.r_[E[:, 1], E[:, 0]])), (n, n)).tocsr()
        A = diags(1 / np.maximum(1, np.asarray(A.sum(1)).ravel())) @ A
        fixo = W[:, [i for i, o in enumerate(nomes) if o.startswith(tuple(presos))]].sum(1) if presos else 0.0
        k = (np.clip((z - de) / 0.05, 0, 1) * (1 - fixo))[:, None] * 0.6
        for _ in range(vezes):
            W = W * (1 - k) + (A @ W) * k
        W[W < np.sort(W, 1)[:, [-4]]] = 0
        W /= W.sum(1, keepdims=True)
        for g in m.vertex_groups:
            g.remove(range(len(co)))
        for i, j in enumerate(junto):
            for b in np.nonzero(W[j] > 0.004)[0]:
                m.vertex_groups[int(b)].add([i], float(W[j, b]), 'REPLACE')
    return acerto


def curto(raio, regra=None):
    """Rabo no meio da lã: só o que está a menos de `raio` do osso (e dentro da `regra`) balança com ele, o resto é da anca."""
    def acerto(m, arm):
        ossos = [b for b in arm.data.bones if b.name.startswith("rabo")]
        rabo, quadril = {m.vertex_groups[b.name].index for b in ossos}, m.vertex_groups["quadril"]
        for v in m.data.vertices:
            dela = [(g.group, g.weight) for g in v.groups if g.group in rabo]
            if not dela:
                continue
            k = min((v.co - geometry.intersect_point_line(v.co, b.head_local, b.tail_local)[0]).length for b in ossos)
            sai = suave((k - raio * 0.6) / (raio * 0.4)) if not regra or regra(v.co) else 1.0
            for g, w in dela:
                m.vertex_groups[g].add([v.index], w * (1 - sai), 'REPLACE')
            quadril.add([v.index], sum(w for _, w in dela) * sai, 'ADD')
    return acerto


def nesta_ordem(*acertos):
    def acerto(m, arm):
        for a in acertos:
            a(m, arm)
    return acerto


# lã comprida: a coxa mexe por dentro dela, quem se vê andar é a canela
LA = {f"pata{p}_{l}_a": 0.06 for p in "12" for l in "de"}
# nome -> {voxel, prende (pesar_volume), pesos (acerto depois)}
PADRAO = {
    "fau_urso_cinza": dict(prende={"rabo_a": 0.12, "rabo_b": 0.12}, pesos=amaciar(6, 0.25, ("orelha", "rabo"))),
    "fau_carneiro": dict(prende={**LA, "rabo_a": 0.03, "rabo_b": 0.03}, pesos=nesta_ordem(curto(0.05), amaciar(14, 0.24, ("rabo", "cabeca")))),
    "fau_lhama": dict(prende={**LA, "rabo_a": 0.02}, pesos=nesta_ordem(curto(0.13, lambda c: abs(c.x) < 0.065 and (c.y > 0.41 or c.z > 0.585)), amaciar(10, 0.28, ("orelha", "rabo", "cabeca")))),
}
for _n in ("fau_lobo", "fau_potro", "fau_lhama", "fau_carneiro", "fau_javali", "fau_urso_cinza", "bic_brasalisco"):
    CRIATURAS[_n] = {"rig": rig_kit_quatro(_n), "anim": anim_kit_quatro(_n)}
    PADRAO.setdefault(_n, {})


# ---------------------------------------------------------------- muitas patas
# Patas: (encaixe, pé); o joelho é o meio da perna de verdade. Garras, cauda e antenas: do corpo para a ponta. O número é o
# raio em volta do osso que ainda é daquele membro: o resto da malha, a concha inteira, é do corpo e não dobra.
MEMBROS = {
    "kit_eremita": dict(z=0.26, patas=0.055, pes={
        "d": [((0.28, -0.13, 0.25), (0.445, -0.277)), ((0.29, 0.0, 0.2), (0.441, 0.011)), ((0.19, 0.16, 0.2), (0.222, 0.262)), ((0.1, 0.28, 0.24), (0.191, 0.492))],
        "e": [((-0.08, -0.18, 0.25), (-0.25, -0.339)), ((-0.22, -0.12, 0.23), (-0.391, -0.151)), ((-0.08, 0.3, 0.16), (-0.063, 0.439))]},
        outros={"pinca_d": (0.1, [(0.15, -0.19, 0.27), (0.23, -0.25, 0.26), (0.24, -0.33, 0.19), (0.13, -0.43, 0.02)]),
                "pinca_e": (0.065, [(-0.01, -0.19, 0.26), (-0.06, -0.26, 0.25), (-0.08, -0.34, 0.16), (-0.04, -0.43, 0.01)])}),
    "kit_lagosta": dict(z=0.18, patas=0.055, pes={
        "d": [((0.035, -0.28, 0.12), (0.087, -0.389)), ((0.055, -0.23, 0.12), (0.172, -0.295)), ((0.07, -0.16, 0.12), (0.273, -0.139)), ((0.06, -0.1, 0.12), (0.146, -0.059))],
        "e": [((-0.035, -0.28, 0.12), (-0.056, -0.366)), ((-0.055, -0.23, 0.12), (-0.193, -0.296)), ((-0.07, -0.13, 0.12), (-0.154, -0.09)), ((-0.06, -0.03, 0.1), (-0.11, 0.104))]},
        outros={"pinca_d": (0.12, [(0.07, -0.26, 0.16), (0.15, -0.28, 0.18), (0.23, -0.34, 0.17), (0.19, -0.47, 0.03)]),
                "pinca_e": (0.12, [(-0.07, -0.27, 0.16), (-0.13, -0.31, 0.18), (-0.2, -0.38, 0.17), (-0.08, -0.48, 0.03)]),
                "cauda": (0.24, [(0, 0.0, 0.17), (0, 0.13, 0.15), (0, 0.29, 0.12), (0, 0.48, 0.08)]),
                "antena_d": (0.06, [(0.055, -0.33, 0.265), (0.15, -0.31, 0.32), (0.3, -0.25, 0.22)]),
                "antena_e": (0.06, [(-0.055, -0.33, 0.265), (-0.15, -0.31, 0.32), (-0.3, -0.27, 0.22)])}),
}
MARCHA_PATAS.update({
    "kit_eremita": ((16, 0.56, 0.07, 0.045), (10, 0.48, 0.09, 0.05)),
    "kit_lagosta": ((18, 0.56, 0.065, 0.04), (11, 0.48, 0.085, 0.045)),
})
POSTURA_PATAS.update({
    "kit_eremita": dict(n=4, baixa=0.01, chao={"pinca_d_a": 0.005, "pinca_e_a": 0.005}),
    "kit_lagosta": dict(n=4, vira=0.15, baixa=0.005, chao={"pinca_d_a": 0.005, "pinca_e_a": 0.005, "cauda_a": 0.0}),
})


def rig_membros(nome):
    def f(m, g):
        L = MEMBROS[nome]
        vs, z = [v.co for v in m.data.vertices], L["z"]
        ossos = [RAIZ, osso("corpo", (0, 0.12, z), (0, -0.08, z), "raiz")]
        for lado, lista in L["pes"].items():
            for i, (topo, pe) in enumerate(lista):
                topo = Vector(topo)
                p = min(vs, key=lambda v: (v.x - pe[0]) ** 2 + (v.y - pe[1]) ** 2 + 0.6 * v.z ** 2)
                d = (p - topo).xy
                meio = []
                for v in vs:
                    k = (v - topo).xy.dot(d) / d.length_squared
                    if 0.42 < k < 0.62 and abs((v - topo).xy.cross(d)) / d.length < 0.03 and v.z < topo.z + 0.05:
                        meio.append(v)
                ossos += cadeia(f"pata{i + 1}_{lado}", [topo, sum(meio, Vector()) / len(meio) if meio else topo.lerp(p, 0.5), p.copy()], "corpo")
        for n, (_, pts) in L["outros"].items():
            ossos += cadeia(n, [Vector(q) for q in pts], "corpo")
        return criar_armadura(ossos)
    return f


def pesar_membros(m, arm, L):
    """Casca dura: cada vértice é do membro que passa por ele, e só as juntas (e o encaixe no corpo) misturam. Perna e garra
    que se encostam não se confundem: andando pela casca desde a ponta do membro, o vizinho fica longe."""
    import numpy as np
    from scipy.sparse import coo_matrix
    from scipy.sparse.csgraph import dijkstra
    co = pontos_da_malha(m)
    _, junto = np.unique(co.round(5), axis=0, return_inverse=True)
    junto = junto.ravel()
    E = np.array([e.vertices[:] for e in m.data.edges])
    longo = np.linalg.norm(co[E[:, 0]] - co[E[:, 1]], axis=1)
    N = junto.max() + 1
    rede = coo_matrix((longo, (junto[E[:, 0]], junto[E[:, 1]])), (N, N)).tocsr()
    raio = {f"pata{i + 1}_{l}": L["patas"] for l, v in L["pes"].items() for i in range(len(v))}
    raio.update({n: r for n, (r, _) in L["outros"].items()})
    nota, dela = np.full(len(co), 1.0), np.full(len(co), -1)
    dist, dentro, cadeias = [], [], []
    for k, (n, r) in enumerate(raio.items()):
        ossos = [b for b in arm.data.bones if b.name[:-2] == n]
        ds = []
        for i, b in enumerate(ossos):
            a, v = np.array(b.head_local), np.array(b.tail_local - b.head_local)
            t = (co - a) @ v / (v @ v)
            if i == 0:
                fora = t * b.length  # quanto já saiu do corpo
            ds.append(np.linalg.norm(co - a - np.clip(t, 0, 1)[:, None] * v, axis=1))
        ds = np.stack(ds, 1)
        q = ds.min(1) / r
        q[fora < -0.02] = 9
        if n != "cauda":
            ponta = junto[np.linalg.norm(co - np.array(ossos[-1].tail_local), axis=1).argmin()]
            q[dijkstra(rede, directed=False, indices=ponta)[junto] > 1.3 * sum(b.length for b in ossos) + 0.03] = 9
        ganha = q < nota
        nota[ganha], dela[ganha] = q[ganha], k
        dist.append(ds)
        dentro.append(fora)
        cadeias.append(ossos)
    for b in arm.data.bones:
        if b.use_deform:
            m.vertex_groups.new(name=b.name)
    for i in range(len(co)):
        w = {"corpo": 1.0}
        if dela[i] >= 0:
            k = dela[i]
            x = suave((dentro[k][i] + 0.02) / 0.05) * suave((1 - nota[i]) / 0.15)
            p = (dist[k][i] + 0.004) ** -5.0
            w = {b.name: x * float(y) for b, y in zip(cadeias[k], p / p.sum())}
            w["corpo"] = 1 - x
        for o, y in w.items():
            if y > 0.004:
                m.vertex_groups[o].add([i], y, 'REPLACE')
    m.parent = arm
    m.modifiers.new("Armature", 'ARMATURE').object = arm
    return {n: int((dela == k).sum()) for k, n in enumerate(raio)}


def anim_membros(nome):
    """Como anim_kit_patas, com a cauda da lagosta mais pesada: arrasta atrás do corpo em vez de chicotear."""
    molas = [Mola([f"pinca_{l}_b", f"pinca_{l}_c"], 4.0, 0.5, 0.8) for l in "de"]
    molas += [Mola([f"antena_{l}_a", f"antena_{l}_b"], 2.8, 0.4, 0.6) for l in "de"] + [Mola(["cauda_a", "cauda_b", "cauda_c"], 4.0, 0.7, 0.35)]
    return anim_volta_fluida(nome, *MARCHA_PATAS[nome], extras_patas(nome), False, molas, **POSTURA_PATAS[nome])


for _n in MEMBROS:
    CRIATURAS[_n] = {"rig": rig_membros(_n), "anim": anim_membros(_n)}
    PADRAO[_n] = {}


# ---------------------------------------------------------------- dois pés: o Capitão e a Ruína Andante
def golpe_gancho(t):
    """Capitão: abre o braço direito atrás do corpo, torcido, e varre um gancho na altura do peito com o passo à frente."""
    P = Pose()
    prep = curva(t, [(0, 0), (0.12, -0.1), (0.4, 1), (0.49, 1.06), (GOLPE + 0.03, 0), (1, 0)])
    vai = curva(t, [(0.46, 0), (GOLPE + 0.03, 1.08), (0.68, 1), (0.8, 0.85), (1, 0)])
    tronco(P, frente=-0.08 * prep + 0.34 * vai, giro=0.65 * prep - 0.6 * vai, lado=0.12 * prep - 0.1 * vai, cabeca=-0.12 * vai)
    P.gira("cabeca", Z, -0.5 * prep + 0.4 * vai)
    P.gira("quadril", Z, 0.18 * prep - 0.22 * vai)
    braco(P, "d", 1, frente=0.35 * prep + 1.45 * vai, abre=0.95 * prep - 0.1 * vai, cotovelo=0.95 * prep + 0.35 * vai)
    braco(P, "e", -1, frente=0.7 * prep - 0.3 * vai, abre=0.12 * prep + 0.35 * vai, cotovelo=1.0 * prep + 0.6 * vai)
    for l, sg in LADOS:
        perna(P, l, joelho=0.14 + 0.12 * prep + 0.2 * vai, coxa=0.1 * vai, sg=sg)
    P.move("quadril", (0.015 * prep - 0.01 * vai, 0, -0.03 * prep - 0.035 * vai))
    return P


def fixar(*regioes):
    """regioes: (quais(pontos) -> máscara, osso): a peça dura inteira num osso só."""
    def acerto(m, arm):
        co = pontos_da_malha(m)
        for quais, o in regioes:
            trocar_pesos(m, quais(co).nonzero()[0], lambda p, o=o: {o: 1.0})
    return acerto


def elmo(co):
    import numpy as np
    x, y, z = co.T
    return ((np.hypot(x, y + 0.064) < 0.106) & (z > 0.862)) | ((abs(y + 0.075) < 0.035) & (z > 0.885) & (abs(x) < 0.135)) | ((abs(x) < 0.05) & (y < -0.06) & (z > 0.825))


def sacudir(t):
    """Ruininha parada: balança a casa de um lado para o outro e o sino toca."""
    P = Pose()
    k = pulso(t, 0.5, 0.42)
    P.gira("quadril", Y, 0.11 * k * onda(t, 5))
    P.gira("quadril", Z, 0.08 * k * onda(t, 5, 0.2))
    P.move("quadril", (0.02 * k * onda(t, 5), 0, -0.012 * k))
    for l, sg in LADOS:
        braco(P, l, sg, abre=0.12 + 0.3 * k, cotovelo=0.25 * k, frente=0.1 * k * onda(t, 5, 0.25))
        perna(P, l, joelho=0.12 * k, sg=sg)
    return P


def casa_e_sino(m, arm):
    """A casa inteira é um bloco no peito; o sino do arco fica solto no osso dele."""
    import numpy as np
    bloco = {m.vertex_groups[n].index for n in ("quadril", "coluna", "cabeca", "clavicula_d", "clavicula_e")}
    peito = m.vertex_groups["peito"]
    for v in m.data.vertices:
        w = sum(g.weight for g in v.groups if g.group in bloco)
        if w:
            peito.add([v.index], w, 'ADD')
            for g in [g.group for g in v.groups if g.group in bloco]:
                m.vertex_groups[g].remove([v.index])
    x, y, z = pontos_da_malha(m).T
    r = np.hypot(x - 0.006, y + 0.083)
    trocar_pesos(m, ((z > 0.508) & (z < 0.638) & (r < np.where(z > 0.612, 0.036, 0.0635))).nonzero()[0], lambda p: {"sino": 1.0})


DOIS_PES = {
    "acp_chefinho": dict(
        rig=rig_dois([(0, 0, 0.45), (0, 0, 0.54), (0, 0.01, 0.67), (0, -0.03, 0.83), (0, -0.064, 0.98)],
                     [(0.1, -0.02, 0.45), (0.155, -0.01, 0.25), (0.17, 0.02, 0.08), (0.2, -0.13, 0.015)],
                     [(0.2, 0.01, 0.76), (0.285, 0.03, 0.6), (0.335, -0.01, 0.45), (0.32, -0.05, 0.33)],
                     cadeia("capa", [Vector(p) for p in [(0, 0.12, 0.82), (0, 0.155, 0.66), (0, 0.16, 0.5), (0, 0.15, 0.36)]], "peito")
                     + cadeia("saia", [Vector(p) for p in [(0, -0.14, 0.49), (0, -0.155, 0.35), (0, -0.13, 0.21)]], "quadril")
                     + cadeia("cauda", [Vector(p) for p in [(0, 0.08, 0.48), (0, 0.09, 0.36), (0, 0.11, 0.22)]], "quadril")),
        pesos=nesta_ordem(amaciar(3, 0.3), fixar((elmo, "cabeca"))),
        anim=anim_dois_fluida("acp_chefinho", (22, 0.62, 0.115, 0.055), (17, 0.45, 0.155, 0.085), golpe_gancho, 0.8, 0.07, 0.3,
                              molas=[Mola([f"braco_{l}_b", f"mao_{l}"], 2.8, 0.45, 0.8) for l in "de"] + [Mola(["cabeca"], 3.2, 0.5, 0.5)]
                              + [Mola(["capa_a", "capa_b", "capa_c"], 2.0, 0.5, 0.9), Mola(["saia_a", "saia_b"], 2.6, 0.45, 0.9), Mola(["cauda_a", "cauda_b"], 2.6, 0.45, 0.9)])),
    "and_ruina": dict(
        rig=rig_dois([(0, 0, 0.42), (0, 0, 0.5), (0, 0, 0.62), (0, 0, 0.76), (0, 0, 0.92)],
                     {"d": [(0.1, -0.01, 0.42), (0.165, -0.02, 0.27), (0.2, 0.0, 0.11), (0.25, -0.17, 0.015)],
                      "e": [(-0.13, -0.03, 0.42), (-0.17, 0.0, 0.27), (-0.175, 0.015, 0.11), (-0.2, -0.16, 0.015)]},
                     {"d": [(0.25, 0.0, 0.68), (0.34, 0.02, 0.52), (0.43, -0.04, 0.24), (0.38, -0.05, 0.12)],
                      "e": [(-0.25, -0.03, 0.68), (-0.345, -0.055, 0.53), (-0.42, -0.12, 0.25), (-0.36, -0.16, 0.13)]},
                     [osso("sino", (0.006, -0.083, 0.64), (0.006, -0.083, 0.5), "peito")]),
        expoente=14.0, pesos=casa_e_sino,
        anim=anim_dois_fluida("and_ruina", (32, 0.62, 0.1, 0.05), (18, 0.3, 0.15, 0.08), golpe_marreta, 1.0, 0.03, 0.2, pedra=True, salto=0.03,
                              molas=[Mola(["sino"], 1.35, 0.1, 1.5)] + [Mola([f"mao_{l}"], 2.4, 0.35, 0.5) for l in "de"], especiais={"gesto": (72, sacudir)})),
}
for _n, _d in DOIS_PES.items():
    CRIATURAS[_n] = {"rig": _d["rig"], "anim": _d["anim"]}
    PADRAO[_n] = _d


def construir_padrao(nome, origem, destino):
    d = PADRAO[nome]
    m = importar(os.path.join(origem, nome + ".glb"))
    arm = CRIATURAS[nome]["rig"](m, None)
    info = pesar_membros(m, arm, MEMBROS[nome]) if nome in MEMBROS else pesar_volume(m, arm, d.get("voxel", 0.01), d.get("expoente", 6.0), d.get("prende"))
    pesar_soltos(m)
    if "pesos" in d:
        d["pesos"](m, arm)
    soldar_pesos(m)
    if nome in QUATRO:
        apoiar_patas(m, arm)
    _junto.clear()
    CRIATURAS[nome]["anim"](arm)
    exportar(arm, m, os.path.join(destino, nome + ".glb"))
    print("PADRAO", nome, "ossos", len(arm.data.bones), "acoes", [t.name for t in arm.animation_data.nla_tracks], info, "limites", limites(m))


if __name__ == "__main__":
    for _n in sys.argv[3:] or list(PADRAO):
        construir_padrao(_n, sys.argv[1], sys.argv[2])
