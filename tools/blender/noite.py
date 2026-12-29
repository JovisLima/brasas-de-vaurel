# Os monstros da noite (tools/separar_noite.py): esqueleto, pesos e clipes de cada um, e a máscara que diz ao jogo o que é
# sólido e o que é fumaça (Enfumado, Vulto e a cabeça do Rastejante; ver scripts/nevoa_corpo.gd).
#
# Rodar sem abrir o Blender (pip install bpy):
#   python3 tools/blender/noite.py <pasta com os ini_*.glb separados> assets/modelos/tripo [nomes...]
#
# Máscara, na cor dos vértices: R = 1 sólido, 0 fumaça; G = perto do peito, onde a brasa de dentro aparece; B = raio do
# tufo que nasce ali. As linhas PASSO vão para "marcha" em scripts/inimigo_tripo.gd.
# As juntas foram medidas em fatias da malha: x > 0 é o lado "d", o bicho olha para -Y.
import os
import sys

_aqui = os.path.dirname(os.path.abspath(__file__))
_quem, __name__ = __name__, "noite"
exec(open(os.path.join(_aqui, "antigos.py"), encoding="utf-8").read(), globals())
__name__ = _quem

# nome -> {rig, anim, pesos (acerto depois do peso automático), voxel, fumaca (meio e raio do peito, tufos)}
NOITE = {}
_amostrar_noite = amostrar_fluido
_junto = {}  # o que o monstro da vez põe em todo clipe: "pose"(P, t, clipe) e "fim"(esq, poses, clipe)


def amostrar_fluido(arm, nome, quadros, fn, laco=True, pernas=None, pes=None, molas=(), esq=None, **k):
    """A de anim_fluida, com o que este monstro tem a mais (rabo, papo, pano, carga) em cima de todos os clipes."""
    esq = esq or Esqueleto(arm)
    if "pose" in _junto:
        base, junto = fn, _junto["pose"]

        def fn(t):
            P = base(t)
            junto(P, t, nome)
            return P
    if "fim" in _junto:
        fim, junto_fim = k.get("fim"), _junto["fim"]

        def acaba(poses):
            if fim:
                fim(poses)
            junto_fim(esq, poses, nome)
        k["fim"] = acaba
    return _amostrar_noite(arm, nome, quadros, fn, laco, pernas, pes, molas, esq, **k)


def osso(nome, a, b, pai, **k):
    return dict(nome=nome, cabeca=Vector(a), cauda=Vector(b), pai=pai, **k)


RAIZ = dict(nome="raiz", cabeca=(0, 0, 0), cauda=(0, 0.1, 0), deforma=False)


def lados(j):
    """Juntas do lado d; o outro é o espelho, a não ser que venha medido à parte: {"d": [...], "e": [...]}."""
    return j if isinstance(j, dict) else {"d": j, "e": [(-x, y, z) for x, y, z in j]}


def rig_dois(tronco_, perna_, braco_, extras=()):
    """Dois pés, com cada junta medida. tronco_: quadril, cintura, peito, nuca, topo; perna_: quadril, joelho, tornozelo,
    bico do pé; braco_: ombro, cotovelo, pulso, ponta."""
    def rig(m, g):
        ossos = [RAIZ]
        for i, n in enumerate(("quadril", "coluna", "peito", "cabeca")):
            ossos.append(osso(n, tronco_[i], tronco_[i + 1], ("raiz", "quadril", "coluna", "peito")[i], liga=i > 0))
        for l, p in lados(perna_).items():
            ossos += [osso(f"perna_{l}_a", p[0], p[1], "quadril"), osso(f"perna_{l}_b", p[1], p[2], f"perna_{l}_a", liga=True),
                      osso(f"pe_{l}", p[2], p[3], f"perna_{l}_b", liga=True)]
        for l, p in lados(braco_).items():
            o = Vector(p[0])
            ossos += [osso(f"clavicula_{l}", (0.2 * o.x, o.y, o.z - 0.01), o, "peito"), osso(f"braco_{l}_a", o, p[1], f"clavicula_{l}", liga=True),
                      osso(f"braco_{l}_b", p[1], p[2], f"braco_{l}_a", liga=True), osso(f"mao_{l}", p[2], p[3], f"braco_{l}_b", liga=True)]
        return criar_armadura(ossos + list(extras))
    return rig


def pontos_da_malha(m):
    import numpy as np
    return np.array([v.co[:] for v in m.data.vertices])


def pesar_volume(m, arm, grao=0.01, expoente=6.0, prende=None):
    """Peso pela distância até cada osso andando por dentro do corpo, em cubinhos. O calor dos ossos do Blender desiste
    destas malhas (pano aberto, corrente, fumaça e osso soltos); assim a mão não puxa a coxa que está ao lado.
    prende: {osso: distância}, soma à distância de quem não deve puxar o vizinho (a manga, a carga)."""
    import numpy as np
    from scipy import ndimage as nd
    from scipy.sparse import coo_matrix
    from scipy.sparse.csgraph import dijkstra
    co = pontos_da_malha(m)
    F = np.array([p.vertices[:3] for p in m.data.polygons])
    n = 12
    g = np.array([(a, b, n - a - b) for a in range(n + 1) for b in range(n + 1 - a)]) / n
    pts = np.einsum("gk,fkc->fgc", g, co[F]).reshape(-1, 3)
    lo = co.min(0) - 3 * grao
    dim = np.ceil((co.max(0) + 3 * grao - lo) / grao).astype(int)
    cheio = np.zeros(dim, bool)
    cel = lambda q: tuple(np.clip(((np.asarray(q) - lo) / grao).astype(int), 0, dim - 1).T)
    cheio[cel(pts)] = True
    cheio = nd.binary_fill_holes(nd.binary_closing(cheio, iterations=1) | cheio)
    ossos = [b for b in arm.data.bones if b.use_deform]
    linhas = [cel(np.array([b.head_local.lerp(b.tail_local, k)[:] for k in np.linspace(0, 1, max(2, int(2 * b.length / grao)))])) for b in ossos]
    for l in linhas:
        cheio[l] = True
    num = np.full(dim, -1)
    num[cheio] = np.arange(cheio.sum())
    a_, b_, d_ = [], [], []
    for v in [(i, j, k) for i in (-1, 0, 1) for j in (-1, 0, 1) for k in (-1, 0, 1) if (i, j, k) > (0, 0, 0)]:
        de = num[tuple(slice(max(0, -x), min(D, D - x)) for x, D in zip(v, dim))]
        para = num[tuple(slice(max(0, x), min(D, D + x)) for x, D in zip(v, dim))]
        ok = (de >= 0) & (para >= 0)
        a_.append(de[ok]); b_.append(para[ok]); d_.append(np.full(ok.sum(), grao * math.sqrt(sum(x * x for x in v))))
    N = int(cheio.sum())
    rede = coo_matrix((np.concatenate(d_), (np.concatenate(a_), np.concatenate(b_))), (N, N)).tocsr()
    onde = num[cel(co)]
    dist = np.stack([dijkstra(rede, directed=False, indices=np.unique(num[l]), min_only=True)[onde] for l in linhas], 1)
    solto = ~np.isfinite(dist).any(1)
    if solto.any():  # caco solto no ar: vale a distância em linha reta
        from scipy.spatial import cKDTree
        dist[solto] = dist[~solto][cKDTree(co[~solto]).query(co[solto])[1]]
    dist = dist + 0.5 * grao + np.array([(prende or {}).get(b.name, 0.0) for b in ossos])
    w = (dist.min(1, keepdims=True) / dist) ** expoente
    w[w < np.sort(w, 1)[:, [-4]]] = 0
    w /= w.sum(1, keepdims=True)
    for k, b in enumerate(ossos):
        gr = m.vertex_groups.new(name=b.name)
        for i in np.nonzero(w[:, k] > 0.004)[0]:
            gr.add([int(i)], float(w[i, k]), 'REPLACE')
    bpy.context.view_layer.objects.active = m
    bpy.ops.object.mode_set(mode='WEIGHT_PAINT')
    bpy.ops.object.vertex_group_smooth(group_select_mode='ALL', factor=0.5, repeat=2)
    bpy.ops.object.vertex_group_limit_total(group_select_mode='ALL', limit=4)
    bpy.ops.object.vertex_group_normalize_all(lock_active=False)
    bpy.ops.object.mode_set(mode='OBJECT')
    m.parent = arm
    m.modifiers.new("Armature", 'ARMATURE').object = arm
    return {"cubinhos": N, "soltos": int(solto.sum())}


def trocar_pesos(m, quais, regra):
    """regra(ponto) -> {osso: peso} nos vértices de `quais`, no lugar do peso automático."""
    grupos = {g.name: g for g in m.vertex_groups}
    for i in quais:
        v = m.data.vertices[int(i)]
        w = regra(v.co)
        for g in list(v.groups):
            m.vertex_groups[g.group].remove([v.index])
        t = sum(w.values())
        for o, k in w.items():
            if k > 1e-4:
                if o not in grupos:
                    grupos[o] = m.vertex_groups.new(name=o)
                grupos[o].add([v.index], k / t, 'REPLACE')


def panos(esq, poses, cadeias, piso=0.012):
    """Pano que passaria do chão se deita nele, para fora do corpo. cadeias: [(ossos, direção de fora)]."""
    for po in poses:
        for ossos, fora in cadeias:
            fora = Vector(fora).normalized()
            for o in ossos:
                M = esq.fk(po)
                h, p = M[o].translation, esq.ponta(M, o)
                if p.z >= piso:
                    continue
                L, d = esq.comp[o], p - h
                desce = max(-L, min(L, h.z - piso))
                chato = Vector((d.x, d.y, 0)) * 0.6 + fora * L * 0.8
                q = chato.normalized() * math.sqrt(max(0.0, L * L - desce * desce)) - Vector((0, 0, desce))
                esq.gira_mundo(po, M, o, d.rotation_difference(q))


# ================================================================ Enfumado
# Um tronco de fumaça de capuz, sem pernas: anda e corre cravando as garras no chão e se puxando, com a cauda de fumaça
# arrastando atrás.
def rig_enfumado(m, g):
    ossos = [
        RAIZ,
        osso("coluna", (-0.02, 0.1, 0.44), (0, 0.06, 0.6), "raiz"),
        osso("peito", (0, 0.06, 0.6), (0, -0.05, 0.82), "coluna"),
        osso("cabeca", (0, -0.07, 0.84), (-0.01, -0.29, 0.78), "peito"),
        osso("cauda_a", (-0.02, 0.1, 0.44), (0.04, 0.08, 0.27), "raiz"),
        osso("cauda_b", (0.04, 0.08, 0.27), (0.08, 0.1, 0.12), "cauda_a"),
        osso("cauda_c", (0.08, 0.1, 0.12), (-0.04, 0.2, 0.08), "cauda_b"),
        osso("cauda_d", (-0.04, 0.2, 0.08), (0.08, 0.36, 0.05), "cauda_c"),
        osso("capa_a", (0, 0.13, 0.82), (0, 0.2, 0.67), "peito"),
        osso("capa_b", (0, 0.2, 0.67), (0, 0.22, 0.48), "capa_a"),
    ]
    ossos += cadeia("tira_d", [Vector(p) for p in ((0.16, -0.08, 0.62), (0.175, -0.08, 0.47), (0.195, -0.06, 0.31))], "peito")
    ossos += cadeia("tira_e", [Vector(p) for p in ((-0.16, -0.09, 0.62), (-0.185, -0.08, 0.45), (-0.2, -0.07, 0.28))], "peito")
    for lado, sg, cot, pul, mao, dedos in (("d", 1, (0.35, -0.04, 0.52), (0.37, -0.16, 0.26), (0.39, -0.24, 0.14), (0.39, -0.31, 0.01)),
                                           ("e", -1, (-0.385, -0.06, 0.52), (-0.39, -0.16, 0.26), (-0.385, -0.24, 0.14), (-0.385, -0.31, 0.01))):
        ossos += [osso(f"clavicula_{lado}", (0.05 * sg, 0, 0.8), (0.2 * sg, 0.02, 0.77), "peito"),
                  osso(f"braco_{lado}_a", (0.22 * sg, 0.02, 0.75), cot, f"clavicula_{lado}"),
                  osso(f"braco_{lado}_b", cot, pul, f"braco_{lado}_a"),
                  osso(f"mao_{lado}", pul, mao, f"braco_{lado}_b"),
                  osso(f"dedos_{lado}", mao, dedos, f"mao_{lado}")]
    return criar_armadura(ossos)


def garras(esq, pele):
    """Os braços são as patas da frente: o punho segue o caminho do passo e a mão fica espalmada no chão."""
    pes = Pernas(esq)
    for lado, sg in LADOS:
        pes.por(lado, [f"braco_{lado}_a", f"braco_{lado}_b"], {f"braco_{lado}_a": (X, Y, Z), f"braco_{lado}_b": (X, Y)}, sola=f"mao_{lado}")
        pe = pes.pes[lado]
        junta = esq.rep[f"mao_{lado}"].translation
        pe["planta"] = pele.co[pele.de([f"mao_{lado}", f"dedos_{lado}"])][:, :3] - [*junta]
        pe["alto"] = junta.z
    return pes


def anim_enfumado(arm):
    esq = Esqueleto(arm)
    pele = Pele(arm, esq)
    pernas = garras(esq, pele)
    ANDAR = Marcha(24, 0.6, 0.16, 0.09, {"d": 0.0, "e": 0.5})
    CORRER = Marcha(14, 0.45, 0.25, 0.17, {"d": 0.0, "e": 0.16})
    guardar_velocidade("ini_enfumado", ANDAR, CORRER)

    def ombros(P, d=0.0, e=0.0, encolhe=0.0):
        for (lado, sg), k in zip(LADOS, (d, e)):
            P.gira(f"clavicula_{lado}", Z, -sg * k)        # leva o ombro para a frente
            P.gira(f"clavicula_{lado}", Y, -sg * encolhe)  # e para cima

    def dedos(P, lado, fecha, mao=0.0):
        P.gira(f"dedos_{lado}", X, -fecha)
        P.gira(f"mao_{lado}", X, -mao)

    def cauda(P, t, atras=0.0, onda_=0.12, n=1, lados_=0.12):
        """Da cintura para baixo pende para trás conforme a pressa; o que está deitado no chão só serpenteia."""
        for i, (l, k) in enumerate(zip("abcd", (0.55, 0.45, -0.5, -0.35))):
            P.gira(f"cauda_{l}", X, atras * k + onda_ * (0.5 + 0.2 * i) * onda(t, n, -0.17 * i) * (1 if i < 2 else 0.5))
            P.gira(f"cauda_{l}", Y if i < 2 else Z, lados_ * (0.5 + 0.5 * i) * onda(t, n, 0.25 - 0.2 * i))

    def capa(P, t, sopra=0.0, n=1):
        P.gira("capa_a", X, sopra + 0.05 * onda(t, n))
        P.gira("capa_b", X, 0.8 * sopra + 0.12 * onda(t, n, -0.2))
        P.gira("capa_b", Y, 0.06 * onda(t, n, 0.1))
        for l, sg in LADOS:
            P.gira(f"tira_{l}_a", X, 0.7 * sopra + 0.06 * onda(t, n, 0.3 * sg))
            P.gira(f"tira_{l}_b", X, 0.6 * sopra + 0.1 * onda(t, n, 0.3 * sg - 0.2))

    # ---- parado: ofega apoiado nas garras, fareja de um lado para o outro e troca o peso de braço
    def parado(t):
        P = Pose()
        r, lado = onda(t, 2), onda(t)
        P.move("raiz", (0.018 * lado, 0, -0.012 + 0.012 * r))
        P.gira("coluna", X, 0.04 + 0.03 * r).gira("coluna", Y, 0.05 * lado)
        P.gira("peito", X, 0.05 * onda(t, 2, 0.12)).gira("peito", Z, 0.05 * onda(t, 1, 0.1))
        vira = curva(t, [(0, 0), (0.12, 0.42), (0.38, 0.38), (0.55, -0.42), (0.86, -0.36), (1, 0)])
        P.gira("cabeca", Z, vira).gira("cabeca", X, 0.1 * onda(t, 2, 0.3) - 0.1 * pulso(t, 0.7, 0.2)).gira("cabeca", Y, 0.18 * vira)
        ombros(P, encolhe=0.05 + 0.06 * onda(t, 2, 0.05))
        cauda(P, t, onda_=0.1, lados_=0.14)
        capa(P, t)
        return P

    def pes_parado(t):
        # a garra direita tamborila e a esquerda se ajeita uma vez por laço
        u, v = pulso(t, 0.3, 0.07), pulso(t, 0.78, 0.09)
        return {"d": Vector((0, -0.02 * u, 0.02 * u)), "e": Vector((0.0, -0.03 * v, 0.05 * v))}, {"d": -0.25 * u, "e": 0.35 * v}

    # ---- andar: um braço de cada vez, o ombro vai junto e o tronco roda por cima da garra cravada
    def anda(t):
        P = Pose()
        s1, s2 = onda(t, 1, 0.2), onda(t, 2, 0.1)
        P.move("raiz", (-0.022 * onda(t, 1, 0.0), 0, -0.03 + 0.014 * s2))
        P.gira("coluna", X, 0.12 + 0.04 * s2).gira("coluna", Z, 0.12 * s1).gira("coluna", Y, 0.08 * onda(t, 1, 0.0))
        P.gira("peito", Z, 0.14 * onda(t, 1, 0.14)).gira("peito", X, 0.04 * onda(t, 2, 0.0))
        P.gira("cabeca", Z, -0.2 * onda(t, 1, 0.12)).gira("cabeca", X, -0.1 - 0.06 * onda(t, 2, -0.1))
        ombros(P, 0.22 * onda(t, 1, 0.2), -0.22 * onda(t, 1, 0.2), 0.06)
        cauda(P, t, atras=0.35, onda_=0.12, lados_=0.18)
        capa(P, t, 0.12, 2)
        return P

    def pes_de(marcha, vira):
        def pes(t):
            desv, solas = {}, {}
            for lado, sg in LADOS:
                d, ar, voo, apoio = marcha.pe(lado, t)
                d = d + Vector((sg * 0.035 * ar, 0, 0))  # a mão passa por fora do corpo
                desv[lado] = d
                # sai do chão pela ponta das garras, passa com a mão caída e chega aberta
                solas[lado] = (vira * suave((apoio - 0.6) / 0.4) if voo is None else
                               vira * (1 - suave(voo / 0.45)) * 1.3 - 0.35 * suave((voo - 0.45) / 0.35) * (1 - suave((voo - 0.85) / 0.15)))
            return desv, solas
        return pes

    # ---- correr: os dois braços quase juntos; crava, puxa o corpo inteiro por cima e se atira
    def corre(t):
        P = Pose()
        sobe = onda(t, 1, 0.62)  # no alto com as duas garras no ar
        P.move("raiz", (0, 0.02 * onda(t, 1, 0.35), -0.055 + 0.05 * sobe))
        arfa = onda(t, 1, 0.36)
        P.gira("coluna", X, 0.32 + 0.16 * arfa).gira("coluna", Z, 0.05 * onda(t, 1, 0.1))
        P.gira("peito", X, 0.02 + 0.14 * onda(t, 1, 0.28)).gira("peito", Y, 0.05 * onda(t, 1, 0.2))
        P.gira("cabeca", X, -0.32 - 0.2 * onda(t, 1, 0.24))
        ombros(P, 0.28 * onda(t, 1, 0.28), 0.28 * onda(t, 1, 0.44), 0.1 + 0.08 * onda(t, 1, 0.1))
        cauda(P, t, atras=0.95, onda_=0.24, lados_=0.12)
        capa(P, t, 0.3 + 0.18 * onda(t, 1, 0.0))
        return P

    # ---- atacar: empina com a garra no alto, rasga de cima para baixo cruzando o corpo e volta a se apoiar
    def ataca(t):
        P = Pose()
        prep = curva(t, [(0, 0), (0.36, 1), (0.46, 1.05), (GOLPE, 0), (1, 0)])
        vai = curva(t, [(0.42, 0), (GOLPE, 1), (0.66, 1.0), (1, 0)])
        P.move("raiz", (0, 0.05 * prep - 0.13 * vai, 0.05 * prep - 0.09 * vai))
        P.gira("coluna", X, -0.35 * prep + 0.42 * vai).gira("coluna", Z, -0.3 * prep + 0.4 * vai)
        P.gira("peito", X, -0.28 * prep + 0.3 * vai).gira("peito", Z, -0.35 * prep + 0.45 * vai).gira("peito", Y, -0.15 * prep + 0.2 * vai)
        P.gira("cabeca", X, 0.42 * prep - 0.45 * vai).gira("cabeca", Z, 0.5 * prep - 0.55 * vai)
        ombros(P, -0.35 * prep + 0.45 * vai, 0.2 * prep - 0.3 * vai, 0.25 * prep)
        braco(P, "d", 1, frente=1.75 * prep + 0.85 * vai, abre=0.5 * prep - 0.35 * vai, cotovelo=1.0 * prep + 0.15 * vai, gira=0.55 * vai)
        dedos(P, "d", -0.45 * prep + 0.6 * vai, -0.5 * prep + 0.35 * vai)
        cauda(P, t, atras=-0.2 * prep + 0.5 * vai, onda_=0.14, n=1, lados_=0.2)
        capa(P, t, -0.1 * prep + 0.45 * vai)
        return P

    def pes_ataca(t):
        # a esquerda segura o corpo; a direita só volta ao chão no fim
        k = suave((t - 0.8) / 0.2)
        solta = suave(t / 0.08)
        d = Vector() if t <= 0.0 or t >= 1.0 else None
        return {"d": d, "e": Vector((-0.02 * solta * (1 - k), -0.05 * solta * (1 - k), 0))}, {"e": 0.0}

    # ---- dano: a cabeça chicoteia para trás e o ombro cede
    def dano(t):
        P = Pose()
        k = curva(t, [(0, 0), (0.18, 1), (0.45, 0.45), (1, 0)])
        P.move("raiz", (0.01 * k, 0.07 * k, -0.03 * k))
        P.gira("coluna", X, -0.35 * k).gira("coluna", Z, 0.25 * k)
        P.gira("peito", X, -0.25 * k).gira("peito", Y, 0.2 * k)
        P.gira("cabeca", X, -0.55 * k + 0.35 * pulso(t, 0.5, 0.25)).gira("cabeca", Z, 0.4 * k)
        ombros(P, -0.4 * k, 0.15 * k, 0.15 * k)
        cauda(P, t, atras=-0.35 * k, onda_=0.16 * k, n=2)
        capa(P, t, -0.2 * k)
        return P

    def pes_dano(t):
        k = curva(t, [(0, 0), (0.2, 1), (0.7, 0.2), (1, 0)])
        return {"d": Vector((0.03 * k, 0.05 * k, 0.05 * k)), "e": Vector((-0.01 * k, 0.02 * k, 0))}, {"d": 0.4 * k, "e": 0.0}

    # ---- morrer: ergue-se num espasmo enquanto a fumaça escapa e o que sobra é o pano e as garras, que caem vazios
    def morre(t):
        P = Pose()
        ergue = curva(t, [(0, 0), (0.2, 1), (0.34, 0.9), (0.6, 0), (1, 0)])
        cai = curva(t, [(0.3, 0), (0.62, 1), (1, 1)])
        P.move("raiz", (0, 0.05 * ergue - 0.02 * cai, 0.02 * ergue))
        P.gira("coluna", X, -0.3 * ergue + 0.5 * cai).gira("coluna", Z, 0.15 * onda(t * 2.2) * ergue)
        P.gira("peito", X, -0.3 * ergue + 0.35 * cai)
        P.gira("cabeca", X, -0.6 * ergue - 0.75 * cai).gira("cabeca", Z, 0.3 * onda(t * 3) * ergue + 0.35 * cai).gira("cabeca", Y, 0.3 * cai)
        for lado, sg in LADOS:
            tarde = curva(t, [(0.36, 0), (0.7, 1), (1, 1)])
            braco(P, lado, sg, frente=0.25 * ergue + 0.8 * tarde, abre=0.7 * ergue + 0.5 * tarde, cotovelo=0.8 * ergue + 0.35 * tarde)
            dedos(P, lado, -0.5 * ergue + 0.35 * tarde, -0.4 * ergue)
        ombros(P, encolhe=0.3 * ergue)
        P.move("coluna", (0, 0, -0.44 * cai))  # o corpo de fumaça se vai: o peito desce até o chão, levando capuz e capa
        cauda(P, t, atras=0.3 * cai, onda_=0.2, n=2, lados_=0.3)
        capa(P, t, -0.2 * ergue + 0.25 * cai)
        return P

    def deitar(poses):
        """No fim, o que é sólido encosta no chão: mãos, capuz e capa, cada um com a sua altura."""
        import numpy as np
        rgb = np.array([c.color[:] for c in arm.children[0].data.color_attributes["Fumaca"].data])
        duro = np.nonzero(rgb[:, 0] > 0.6)[0]
        dono = np.array(pele.grupos)[pele.W.argmax(1)]
        for i, po in enumerate(poses):
            t = i / (len(poses) - 1)
            k = suave((t - 0.45) / 0.27)
            if t < 0.3:
                continue
            pano = duro[np.isin(dono[duro], ("coluna", "peito", "capa_a", "capa_b", "clavicula_d", "clavicula_e"))]
            baixo = float(np.quantile(pele.alturas(esq.fk(po), pano), 0.4 if len(pano) else 0))
            po["coluna"][1] = po["coluna"][1] + l_arm(arm.pose.bones["coluna"], (0, 0, max(0.0, 0.03 - baixo) * (1 - k) + (0.03 - baixo) * k))
            for o, ramo in (("cabeca", ("cabeca",)), ("braco_d_a", ("braco_d_b", "mao_d", "dedos_d")), ("braco_e_a", ("braco_e_b", "mao_e", "dedos_e"))):
                quais = duro[np.isin(dono[duro], ramo)]
                for _ in range(4):
                    M = esq.fk(po)
                    baixo = float(np.quantile(pele.alturas(M, quais), 0.08))
                    sobe = max(0.0, 0.004 - baixo) * (1 - k) + (0.004 - baixo) * k
                    if o == "cabeca":
                        base = (M["peito"] @ esq.loc["cabeca"]).to_3x3().inverted()
                        po[o][1] = po[o][1] + base @ Vector((0, 0, sobe))
                    else:  # o braço baixa ou sobe girando no ombro
                        mao = M["mao_" + o[6]].translation - M[o].translation
                        eixo = Vector((mao.y, -mao.x, 0)).normalized()  # positivo sobe a mão
                        esq.gira_mundo(po, M, o, Quaternion(eixo, max(-0.5, min(0.5, sobe / max(0.15, mao.xy.length)))))
        panos(esq, poses, [(["tira_d_a", "tira_d_b"], (0.5, -1, 0)), (["tira_e_a", "tira_e_b"], (-0.5, -1, 0)), (["capa_a", "capa_b"], (0, 1, 0))])

    molas = [Mola(["cauda_b", "cauda_c", "cauda_d"], 1.8, 0.32, 1.1), Mola(["capa_a", "capa_b"], 2.6, 0.35, 1.0), Mola(["cabeca"], 3.4, 0.5, 0.5),
             Mola(["tira_d_a", "tira_d_b"], 2.3, 0.28, 1.0), Mola(["tira_e_a", "tira_e_b"], 2.5, 0.28, 1.0)]
    amostrar_fluido(arm, "parado", 90, parado, True, pernas, pes_parado, molas, esq)
    amostrar_fluido(arm, "andar", ANDAR.quadros, anda, True, pernas, pes_de(ANDAR, 0.6), molas, esq)
    amostrar_fluido(arm, "correr", CORRER.quadros, corre, True, pernas, pes_de(CORRER, 0.9), molas, esq)
    amostrar_fluido(arm, "atacar", 32, ataca, False, pernas, pes_ataca, molas + [Mola(["mao_d", "dedos_d"], 3.6, 0.45, 0.8)], esq)
    amostrar_fluido(arm, "dano", 16, dano, False, pernas, pes_dano, molas, esq)
    amostrar_fluido(arm, "morrer", 48, morre, False, molas=molas + [Mola(["mao_d", "dedos_d", "mao_e", "dedos_e"], 3.0, 0.4, 0.9)], esq=esq, cai=False, fim=deitar)


NOITE["ini_enfumado"] = dict(rig=rig_enfumado, anim=anim_enfumado, fumaca=((0, -0.03, 0.66), 0.3, 112, lambda co: (co[:, 2] < 0.62) | (abs(co[:, 0]) > 0.24)))  # debaixo da capa ninguém vê tufo


# ================================================================ Vulto
# Um manto que flutua, com uma coluna de fumaça no lugar das pernas. Braços compridos que tateiam o ar; o golpe vem de
# cima, com as duas garras. Morto, o manto fica vazio no chão.
MANTO = {
    "manto_d": [(0.125, 0.03, 0.73), (0.165, 0.03, 0.52), (0.19, 0.03, 0.3), (0.185, 0.04, 0.06)],
    "manto_e": [(-0.125, 0.03, 0.73), (-0.155, 0.03, 0.52), (-0.175, 0.03, 0.3), (-0.14, 0.05, 0.06)],
    "costas": [(0, 0.075, 0.76), (0, 0.085, 0.58), (0, 0.095, 0.44), (0, 0.095, 0.32)],
}


def rig_vulto_novo(m, g):
    ossos = [
        RAIZ,
        osso("coluna", (0, 0, 0.56), (0, 0, 0.66), "raiz"),
        osso("peito", (0, 0, 0.66), (0, 0, 0.82), "coluna"),
        osso("cabeca", (0, 0, 0.83), (0, -0.04, 0.98), "peito"),
        osso("sino", (0.01, -0.075, 0.76), (0.01, -0.085, 0.66), "peito"),
    ]
    ossos += cadeia("fumo", [Vector(p) for p in ((0, -0.02, 0.56), (0, -0.03, 0.42), (0.02, -0.02, 0.27), (0.01, -0.01, 0.1))], "raiz")
    for n, pts in MANTO.items():
        ossos += cadeia(n, [Vector(p) for p in pts], "peito")
    for l, sg in LADOS:
        ossos += [osso(f"clavicula_{l}", (0.02 * sg, 0, 0.79), (0.095 * sg, 0, 0.78), "peito"),
                  osso(f"braco_{l}_a", (0.095 * sg, 0, 0.78), (0.165 * sg, 0, 0.655), f"clavicula_{l}"),
                  osso(f"braco_{l}_b", (0.165 * sg, 0, 0.655), (0.25 * sg, -0.01, 0.57), f"braco_{l}_a"),
                  osso(f"mao_{l}", (0.25 * sg, -0.01, 0.57), (0.267 * sg, -0.015, 0.505), f"braco_{l}_b"),
                  osso(f"dedos_{l}", (0.267 * sg, -0.015, 0.505), (0.28 * sg, -0.02, 0.41), f"mao_{l}")]
    return criar_armadura(ossos)


def pesos_vulto(m, arm):
    """A mão e o antebraço não puxam o manto, e o sininho é uma peça só."""
    co = pontos_da_malha(m)
    import numpy as np
    sino = np.nonzero((np.abs(co[:, 0] - 0.01) < 0.03) & (co[:, 1] < -0.062) & (co[:, 2] < 0.735) & (co[:, 2] > 0.63))[0]
    trocar_pesos(m, sino, lambda p: {"sino": 1.0})


def anim_vulto_novo(arm):
    esq = Esqueleto(arm)
    lado_do_manto = {"manto_d": 1, "manto_e": -1, "costas": 0}

    def manto(P, t, n=1, sopra=0.0, abre=0.0, amp=1.0):
        """Ondas que descem pelo pano; sopra: para trás; abre: para os lados."""
        for nome, sg in lado_do_manto.items():
            for i, s_ in enumerate("abc"):
                P.gira(f"{nome}_{s_}", X, sopra * (0.45, 0.4, 0.3)[i] + amp * (0.05 + 0.05 * i) * onda(t, n, -0.16 * i + 0.21 * sg))
                P.gira(f"{nome}_{s_}", Y, -sg * abre * (0.5, 0.35, 0.3)[i] + amp * (0.03 + 0.05 * i) * onda(t, n, 0.3 - 0.16 * i + 0.13 * sg))

    def fumo(P, t, n=1, atras=0.0, amp=1.0):
        for i, s_ in enumerate("abc"):
            P.gira(f"fumo_{s_}", X, atras * (0.4, 0.4, 0.35)[i] + amp * (0.06 + 0.07 * i) * onda(t, n, -0.2 * i))
            P.gira(f"fumo_{s_}", Y, amp * (0.08 + 0.09 * i) * onda(t, n, 0.25 - 0.2 * i))

    def garra(P, l, abre):
        P.gira(f"dedos_{l}", X, 0.55 * abre)
        P.gira(f"mao_{l}", X, 0.35 * abre)

    # parado: paira, a cabeça tomba de lado como quem escuta, os dedos se mexem um braço por vez
    def parado(t):
        P = Pose()
        P.move("raiz", (0.02 * onda(t), 0, 0.02 + 0.022 * onda(t, 2)))
        P.gira("coluna", Y, 0.05 * onda(t, 1, 0.2)).gira("coluna", X, 0.03 * onda(t, 2, 0.1))
        P.gira("peito", Z, 0.12 * onda(t, 1, 0.1)).gira("peito", X, 0.03 * onda(t, 2, 0.3))
        tomba = curva(t, [(0, 0), (0.15, 0.32), (0.42, 0.28), (0.55, -0.3), (0.85, -0.26), (1, 0)])
        P.gira("cabeca", Y, tomba).gira("cabeca", Z, 0.6 * tomba).gira("cabeca", X, 0.05 * onda(t, 2, 0.4))
        for l, sg in LADOS:
            f = onda(t, 2, 0.25 * sg)
            braco(P, l, sg, frente=0.3 + 0.1 * f, abre=0.05 + 0.06 * onda(t, 1, 0.3 * sg), cotovelo=0.4 + 0.12 * onda(t, 2, 0.25 * sg - 0.12))
            garra(P, l, -0.3 + 0.5 * onda(t, 3, 0.3 * sg))
        manto(P, t, 2)
        fumo(P, t, 2)
        return P

    # andar: desliza inclinado, um braço adiante do outro
    def desliza(inclina, frente, n):
        def f(t):
            P = Pose()
            P.move("raiz", (0.018 * onda(t), 0, 0.02 + 0.018 * onda(t, 2, 0.1)))
            P.gira("raiz", X, 0.45 * inclina)
            P.gira("coluna", X, 0.35 * inclina).gira("coluna", Y, 0.07 * onda(t, 1, 0.2)).gira("coluna", Z, 0.1 * onda(t, 1, 0.1))
            P.gira("peito", X, 0.2 * inclina).gira("peito", Z, 0.12 * onda(t, 1, 0.05))
            P.gira("cabeca", X, -0.75 * inclina + 0.04 * onda(t, 2)).gira("cabeca", Z, -0.18 * onda(t, 1, 0.05))
            for l, sg in LADOS:
                f_ = onda(t, 1, 0.25 * sg)
                braco(P, l, sg, frente=frente + 0.32 * f_, abre=0.12, cotovelo=0.55 - 0.25 * f_)
                garra(P, l, 0.35 * onda(t, 1, 0.25 * sg - 0.15))
            manto(P, t, n, sopra=0.8 * inclina, abre=0.12)
            fumo(P, t, n, atras=1.3 * inclina)
            return P
        return f

    # atacar: ergue-se com as duas garras no alto e o manto aberto, rasga para baixo e passa do ponto
    def ataca(t):
        P = Pose()
        prep = curva(t, [(0, 0), (0.34, 1), (0.47, 1.08), (GOLPE + 0.01, 0), (1, 0)])
        vai = curva(t, [(0.44, 0), (GOLPE + 0.02, 1), (0.7, 0.95), (1, 0)])
        P.move("raiz", (0, 0.07 * prep - 0.17 * vai, 0.02 + 0.09 * prep - 0.03 * vai))
        P.gira("raiz", X, -0.12 * prep + 0.22 * vai)
        P.gira("coluna", X, -0.22 * prep + 0.35 * vai).gira("coluna", Z, -0.12 * prep + 0.2 * vai)
        P.gira("peito", X, -0.25 * prep + 0.38 * vai).gira("peito", Z, -0.15 * prep + 0.22 * vai)
        P.gira("cabeca", X, 0.3 * prep - 0.45 * vai)
        for l, sg in LADOS:
            tarde = 1.0 if sg > 0 else 0.8  # a direita manda, a esquerda vem atrás
            braco(P, l, sg, frente=2.45 * prep * tarde + 0.9 * vai, abre=0.45 * prep - 0.25 * vai, cotovelo=0.75 * prep + 0.1 * vai, gira=0.3 * vai)
            garra(P, l, 0.9 * prep - 0.8 * vai)
        manto(P, t, 1, sopra=-0.25 * prep + 0.9 * vai, abre=0.75 * prep - 0.1 * vai)
        fumo(P, t, 1, atras=-0.4 * prep + 1.0 * vai)
        return P

    def dano(t):
        P = Pose()
        k = curva(t, [(0, 0), (0.18, 1), (0.5, 0.3), (1, 0)])
        P.move("raiz", (0, 0.09 * k, 0.02 + 0.02 * k))
        P.gira("coluna", X, -0.35 * k).gira("coluna", Z, 0.3 * k)
        P.gira("peito", X, -0.2 * k)
        P.gira("cabeca", X, -0.4 * k + 0.3 * pulso(t, 0.5, 0.25)).gira("cabeca", Y, 0.3 * k)
        for l, sg in LADOS:
            braco(P, l, sg, frente=0.3 + 0.7 * k, abre=0.05 + 0.4 * k, cotovelo=0.4 + 0.3 * k)
            garra(P, l, 0.6 * k)
        manto(P, t, 1, sopra=-0.6 * k, abre=0.2 * k)
        fumo(P, t, 1, atras=-0.7 * k)
        return P

    # morrer: arqueia de braços abertos, a fumaça some e o manto desaba em volta do capuz
    def morre(t):
        P = Pose()
        arco = curva(t, [(0, 0), (0.2, 1), (0.36, 0.95), (0.55, 0), (1, 0)])
        cai = curva(t, [(0.32, 0), (0.6, 0.94), (0.68, 1), (1, 1)])
        P.move("raiz", (0, 0.04 * arco - 0.04 * cai, 0.02 + 0.06 * arco - 0.52 * cai))
        P.gira("coluna", X, -0.3 * arco + 0.35 * cai).gira("coluna", Z, 0.2 * onda(t * 3) * arco)
        P.gira("peito", X, -0.25 * arco + 0.7 * cai).gira("peito", Y, 0.12 * cai)
        P.gira("cabeca", X, -0.5 * arco + 0.35 * cai).gira("cabeca", Y, 0.3 * onda(t * 4) * arco + 0.25 * cai)
        for l, sg in LADOS:
            tarde = curva(t, [(0.4, 0), (0.72, 1), (1, 1)])
            braco(P, l, sg, frente=0.3 + 0.3 * arco + 0.65 * tarde, abre=0.05 + 1.0 * arco + 0.55 * tarde, cotovelo=0.4 + 0.2 * arco - 0.1 * tarde)
            garra(P, l, 0.9 * arco - 0.4 * tarde)
        manto(P, t, 2, sopra=-0.2 * arco, abre=0.5 * arco + 0.7 * cai, amp=1 - cai)
        fumo(P, t, 3, atras=-0.3 * arco)
        return P

    def deitar(poses):
        panos(esq, poses, [([f"manto_d_{x}" for x in "abc"], (1, -0.15, 0)), ([f"manto_e_{x}" for x in "abc"], (-1, 0.1, 0)),
                           ([f"costas_{x}" for x in "abc"], (0, 1, 0)), (["fumo_a", "fumo_b", "fumo_c"], (0.2, 1, 0)), (["sino"], (0, -1, 0)),
                           (["braco_d_a", "braco_d_b", "mao_d", "dedos_d"], (0.7, -0.7, 0)), (["braco_e_a", "braco_e_b", "mao_e", "dedos_e"], (-0.7, -0.7, 0))], 0.02)

    molas = [Mola([f"{n}_{x}" for x in "abc"], 1.7 + 0.2 * i, 0.3, 1.1) for i, n in enumerate(MANTO)]
    molas += [Mola(["fumo_b", "fumo_c"], 1.6, 0.3, 1.1), Mola(["sino"], 2.4, 0.12, 1.3), Mola(["cabeca"], 3.2, 0.45, 0.5)]
    molas += [Mola([f"mao_{l}", f"dedos_{l}"], 3.2, 0.4, 0.8) for l in "de"]
    amostrar_fluido(arm, "parado", 120, parado, True, molas=molas, esq=esq)
    amostrar_fluido(arm, "andar", 44, desliza(0.45, 0.45, 2), True, molas=molas, esq=esq)
    amostrar_fluido(arm, "correr", 28, desliza(1.0, 0.75, 1), True, molas=molas, esq=esq)
    amostrar_fluido(arm, "atacar", 36, ataca, False, molas=molas, esq=esq)
    amostrar_fluido(arm, "dano", 16, dano, False, molas=molas, esq=esq)
    amostrar_fluido(arm, "morrer", 52, morre, False, molas=molas, esq=esq, cai=False, fim=deitar)


NOITE["ini_vulto"] = dict(rig=rig_vulto_novo, anim=anim_vulto_novo, pesos=pesos_vulto, voxel=0.007, fumaca=((0.0, -0.03, 0.56), 0.26, 64))


# ================================================================ Rastejante
# Pote rachado com seis patas de ferro e uma cara de fumaça na boca. O pote é duro: só a fumaça e as patas se mexem.
PATAS_NOITE = {  # do corpo para a ponta: encaixe, joelho, anel, ponta
    "pata1_d": [(0.17, -0.12, 0.23), (0.26, -0.16, 0.285), (0.355, -0.225, 0.185), (0.391, -0.262, 0.0)],
    "pata2_d": [(0.19, 0.0, 0.225), (0.29, 0.0, 0.33), (0.43, -0.035, 0.225), (0.499, -0.052, 0.064)],
    "pata3_d": [(0.15, 0.13, 0.215), (0.125, 0.2, 0.225), (0.09, 0.255, 0.17), (0.035, 0.31, 0.0)],
    "pata1_e": [(-0.2, -0.21, 0.25), (-0.25, -0.29, 0.29), (-0.26, -0.385, 0.205), (-0.254, -0.42, 0.0)],
    "pata2_e": [(-0.31, -0.13, 0.27), (-0.36, -0.2, 0.37), (-0.435, -0.32, 0.225), (-0.485, -0.359, 0.052)],
    "pata3_e": [(-0.25, 0.01, 0.2), (-0.37, 0.03, 0.29), (-0.47, 0.07, 0.175), (-0.49, 0.106, 0.0)],
}


def rig_rastejante_novo(m, g):
    ossos = [RAIZ, osso("corpo", (0, 0.05, 0.25), (0, 0.05, 0.5), "raiz"),
             osso("boca", (-0.01, -0.12, 0.28), (-0.01, -0.38, 0.27), "corpo")]
    for n, pts in PATAS_NOITE.items():
        ossos += cadeia(n, [Vector(p) for p in pts], "corpo")
    return criar_armadura(ossos)


def pesos_rastejante_novo(m, arm):
    """Ferro e barro são duros: cada gomo da pata segue um osso só (a junta tem uma faixa curta) e o pote inteiro, o corpo."""
    import numpy as np
    co = pontos_da_malha(m)
    fumo = np.array([v.select for v in m.data.vertices])
    ilha = ilhas(m)
    # olhos e dentes são peças soltas à frente da fumaça
    cara = np.zeros(len(co), bool)
    for i in np.unique(ilha[~fumo]):
        q = ilha == i
        if co[q, 1].max() < -0.27 and np.abs(co[q, 0]).max() < 0.24 and co[q, 2].min() > 0.05 and co[q, 1].min() > -0.5:
            cara |= q
    print("CARA", cara.sum(), "vértices")

    def regra(p):
        melhor = (9.0, None, 0.0)
        for n, pts in PATAS_NOITE.items():
            pts = [Vector(q) for q in pts]
            for i, (a, b) in enumerate(zip(pts, pts[1:])):
                k = max(0.0, min(1.0, (p - a).dot(b - a) / (b - a).length_squared))
                d = (p - a.lerp(b, k)).length
                if d < melhor[0]:
                    melhor = (d, n, i + k)
        d, n, s_ = melhor
        if d > 0.06 or s_ < 0.03:
            return {"corpo": 1.0}
        w, faixa = {}, 0.12
        for i, x in enumerate("abc"):
            sobe = 1.0 if i == 0 else max(0.0, min(1.0, (s_ - i) / (2 * faixa) + 0.5))
            desce = 0.0 if i == 2 else max(0.0, min(1.0, (s_ - i - 1) / (2 * faixa) + 0.5))
            w[f"{n}_{x}"] = max(0.0, sobe - desce)
        return w
    trocar_pesos(m, np.nonzero(~fumo & ~cara)[0], regra)
    # a fumaça sai de dentro do pote: o fundo dela fica com ele
    trocar_pesos(m, np.nonzero(fumo | cara)[0], lambda p: {"boca": max(0.05, min(1.0, (-0.14 - p.y) / 0.12)), "corpo": max(0.0, 1.0 - max(0.05, min(1.0, (-0.14 - p.y) / 0.12)))})


def extras_rastejante(P, t, prep, vai, acao):
    """A fumaça respira na boca do pote, encolhe antes do bote e salta para fora na mordida."""
    n = 3 if acao == "parado" else 1
    P.gira("boca", X, -0.14 - 0.09 * onda(t, n) - 0.35 * prep + 0.35 * vai)
    P.gira("boca", Z, 0.1 * onda(t, 1, 0.3))
    P.gira("boca", Y, 0.08 * onda(t, n, 0.3))
    P.move("boca", (0, 0.07 * prep - 0.14 * vai - 0.012 * onda(t, n, 0.2), 0.02 + 0.01 * vai))
    P.gira("corpo", Y, 0.03 * onda(t, 2, 0.1) if acao in ("andar", "correr") else 0.0)


def some_a_cara(esq, poses, acao):
    """Morto o Rastejante, os olhos e os dentes se vão com a fumaça para dentro do pote."""
    if acao == "morrer":
        for i, po in enumerate(poses):
            k = 1.0 - 0.98 * suave((i / (len(poses) - 1) - 0.4) / 0.35)
            po["boca"].append(Vector((k, k, k)))


NOITE["ini_rastejante"] = dict(
    junto=dict(fim=some_a_cara),
    rig=rig_rastejante_novo, pesos=pesos_rastejante_novo, fumaca=((-0.01, -0.22, 0.27), 0.2, 36, lambda co: (co[:, 1] > -0.3) | (co[:, 2] > 0.38)),  # sem tufo na frente da cara
    anim=anim_volta_fluida("ini_rastejante", (16, 0.58, 0.07, 0.05), (11, 0.5, 0.095, 0.07), extras_rastejante, False,
                           [Mola(["boca"], 2.6, 0.3, 1.1)], vira=2.6, n=3, juntas=3))


# ================================================================ Cuspidor
# Sapo de pé com um papo de enxofre: o papo respira, enche até quase estourar e a cabeça chicoteia para cuspir.
RABO = [(0, 0.1, 0.42), (0, 0.27, 0.46), (0, 0.4, 0.55), (0, 0.42, 0.7), (0, 0.4, 0.8)]


def golpe_cuspida(t):
    P = Pose()
    prep = curva(t, [(0, 0), (0.36, 1), (0.49, 1.08), (GOLPE + 0.02, 0), (1, 0)])
    vai = curva(t, [(0.46, 0), (GOLPE + 0.03, 1), (0.72, 0.85), (1, 0)])
    tronco(P, frente=-0.42 * prep + 0.62 * vai, giro=0.06 * prep, cabeca=-0.3 * prep + 0.12 * vai)
    P.move("quadril", (0, 0.04 * prep - 0.05 * vai, -0.05 * prep - 0.02 * vai))
    for l, sg in LADOS:
        braco(P, l, sg, frente=-0.35 * prep - 0.5 * vai, abre=0.45 * prep + 0.5 * vai, cotovelo=0.5 * prep - 0.25 * vai)
        P.gira(f"mao_{l}", X, 0.4 * prep - 0.5 * vai)
        perna(P, l, joelho=0.25 * prep + 0.1 * vai, sg=sg)
    return P


def junto_cuspidor(P, t, acao):
    n = {"parado": 2, "andar": 1, "correr": 1}.get(acao, 1)
    for i, x in enumerate("abcd"):
        P.gira(f"rabo_{x}", X, 0.05 * (1 + 0.5 * i) * onda(t, n, -0.14 * i))
        P.gira(f"rabo_{x}", Z, 0.09 * (1 + 0.4 * i) * onda(t, 1, 0.2 - 0.12 * i))
        if acao == "atacar":  # o rabo faz contrapeso
            prep = curva(t, [(0, 0), (0.36, 1), (0.49, 1.05), (GOLPE + 0.03, -0.9), (0.75, -0.7), (1, 0)])
            P.gira(f"rabo_{x}", X, -0.13 * prep)
    if acao == "morrer":  # tomba de lado: de bruços ficava escorado no papo, com o rabo em pé
        cai = curva(t, [(0, 0), (0.22, 0), (0.6, 1.03), (0.7, 0.97), (0.8, 1), (1, 1)])
        P.gira("raiz", X, -1.3 * cai).gira("raiz", Y, 1.6 * cai)
        P.gira("braco_d_a", Y, 2.1 * cai).gira("braco_d_a", X, -0.9 * cai)  # o de baixo se dobra à frente, o de cima cai
        P.gira("braco_e_a", Y, -1.0 * cai).gira("braco_e_a", X, -0.5 * cai)
        P.gira("perna_e_a", Y, -0.45 * cai).gira("perna_d_a", Y, 0.35 * cai)


def papo(esq, poses, acao):
    """Tamanho do papo em cada quadro."""
    for i, po in enumerate(poses):
        t = i / (len(poses) - 1)
        if acao == "atacar":
            k = curva(t, [(0, 1), (0.3, 1.32), (0.49, 1.5), (GOLPE + 0.03, 0.78), (0.72, 0.9), (1, 1)])
            k += 0.03 * onda(t, 9) * pulso(t, 0.42, 0.14)  # treme de cheio
        elif acao == "morrer":
            k = curva(t, [(0, 1), (0.2, 1.3), (0.4, 0.75), (1, 0.7)])
        elif acao == "dano":
            k = 1.0 - 0.15 * pulso(t, 0.25, 0.25)
        else:
            k = 1.06 + 0.06 * onda(t, {"parado": 3, "andar": 1}.get(acao, 1))
        po["papo"].append(Vector((k, 0.4 + 0.6 * k, k)))
    if acao == "morrer":  # de bruços, o rabo ficava em pé, balançando
        panos(esq, poses, [([f"rabo_{x}" for x in "abcd"], (0.6, 1, 0))], 0.05)


NOITE["ini_cuspidor"] = dict(
    rig=rig_dois([(0, 0.0, 0.36), (0, 0.0, 0.44), (0, -0.04, 0.6), (0, -0.17, 0.72), (0, -0.47, 0.72)],
                 [(0.12, -0.01, 0.38), (0.205, -0.06, 0.25), (0.225, 0.02, 0.1), (0.29, -0.18, 0.015)],
                 [(0.21, -0.02, 0.68), (0.34, -0.07, 0.53), (0.385, -0.125, 0.4), (0.375, -0.16, 0.23)],
                 cadeia("rabo", [Vector(p) for p in RABO], "quadril") + [osso("papo", (0, -0.2, 0.62), (0, -0.42, 0.57), "cabeca")]),
    anim=anim_dois_fluida("ini_cuspidor", (18, 0.6, 0.085, 0.05), (13, 0.42, 0.125, 0.075), golpe_cuspida, 0.45, 0.0, 0.3,
                          molas=[Mola([f"rabo_{x}" for x in "abcd"], 1.9, 0.5, 1.0), Mola(["cabeca"], 3.0, 0.45, 0.6), Mola(["mao_d"], 3.2, 0.4, 0.9), Mola(["mao_e"], 3.0, 0.4, 0.9)], tomba=1),
    junto=dict(pose=junto_cuspidor, fim=papo))


# ================================================================ Bruto e Bruto Brasa-Negra
def golpe_dois_punhos(t):
    """Ergue os dois punhos de pedra atrás da cabeça, crava no chão com o corpo todo e custa a levantar."""
    P = Pose()
    prep = curva(t, [(0, 0), (0.1, -0.12), (0.4, 1), (0.5, 1.06), (GOLPE + 0.03, 0), (1, 0)])
    vai = curva(t, [(0.48, 0), (GOLPE + 0.03, 1.06), (0.66, 1), (0.8, 0.95), (1, 0)])
    for l, sg in LADOS:
        braco(P, l, sg, frente=2.55 * prep + 1.0 * vai, abre=-0.12 * prep - 0.2 * vai, cotovelo=0.85 * prep + 0.05 * vai)
        perna(P, l, joelho=0.12 + 0.35 * vai, coxa=0.2 * vai, sg=sg)
    tronco(P, frente=-0.4 * prep + 0.8 * vai, cabeca=0.25 * prep - 0.25 * vai)
    P.move("quadril", (0, 0.02 * prep - 0.03 * vai, 0.01 * prep - 0.07 * vai))
    return P


def golpe_marretada(t):
    """Brasa-Negra: recolhe o punho direito atrás do ombro, torce o corpo e desce em arco; o sino do ombro vai à frente."""
    P = Pose()
    prep = curva(t, [(0, 0), (0.12, -0.1), (0.4, 1), (0.49, 1.07), (GOLPE + 0.03, 0), (1, 0)])
    vai = curva(t, [(0.46, 0), (GOLPE + 0.03, 1.05), (0.68, 1), (0.8, 0.9), (1, 0)])
    tronco(P, frente=-0.2 * prep + 0.62 * vai, giro=-0.75 * prep + 0.6 * vai, lado=0.1 * prep, cabeca=0.1 * prep - 0.2 * vai)
    P.gira("cabeca", Z, 0.45 * prep - 0.25 * vai)
    P.gira("quadril", Z, -0.2 * prep + 0.22 * vai)
    braco(P, "d", 1, frente=2.3 * prep + 1.15 * vai, abre=0.55 * prep - 0.25 * vai, cotovelo=1.15 * prep + 0.05 * vai)
    braco(P, "e", -1, frente=0.75 * prep - 0.35 * vai, abre=0.2 * prep + 0.35 * vai, cotovelo=0.7 * prep + 0.3 * vai)
    for l, sg in LADOS:
        perna(P, l, joelho=0.12 + 0.25 * vai, coxa=0.12 * vai, sg=sg)
    P.move("quadril", (0, 0, -0.04 * prep - 0.05 * vai))
    return P


def pesos_bruto(m, arm):
    """O muro nas costas é carga: um osso só, que balança atrasado."""
    import numpy as np
    co = pontos_da_malha(m)
    fundo = np.where(co[:, 2] > 0.86, -0.045, np.where(co[:, 2] > 0.8, 0.03, 0.085))
    quais = np.nonzero((co[:, 2] > 0.5) & (co[:, 1] > fundo - 0.02))[0]
    velho = {int(i): {m.vertex_groups[g.group].name: g.weight for g in m.data.vertices[int(i)].groups} for i in quais}
    ordem = iter(quais)

    def regra(p):
        i = int(next(ordem))
        f = -0.045 if p.z > 0.86 else 0.03 if p.z > 0.8 else 0.085
        k = max(0.0, min(1.0, (p.y - f + 0.02) / 0.04))
        return {**{o: w * (1 - k) for o, w in velho[i].items() if o != "carga"}, "carga": k + velho[i].get("carga", 0.0) * (1 - k)}
    trocar_pesos(m, quais, regra)


def solta_bracos(P, t, acao):
    """Caído de costas, os braços pesados terminam no chão, não erguidos."""
    if acao == "morrer":
        k = curva(t, [(0.5, 0), (0.74, 1), (1, 1)])
        for l, sg in LADOS:
            braco(P, l, sg, frente=-0.45 * k, abre=0.3 * k, cotovelo=-0.1 * k)


def junto_bruto(P, t, acao):
    if acao == "atacar":  # o peso da carga só chega depois do golpe
        P.gira("carga", X, 0.12 * pulso(t, GOLPE + 0.1, 0.1))


molas_brutas = [Mola([f"braco_{l}_b", f"mao_{l}"], 2.6, 0.45, 0.8) for l in "de"] + [Mola(["cabeca"], 3.0, 0.5, 0.6)]
NOITE["ini_bruto"] = dict(
    rig=rig_dois([(0, -0.06, 0.42), (0, -0.07, 0.5), (0, -0.06, 0.62), (0.015, -0.12, 0.7), (0.025, -0.19, 0.8)],
                 {"d": [(0.11, -0.05, 0.42), (0.17, -0.05, 0.25), (0.21, 0.01, 0.1), (0.26, -0.12, 0.015)],
                  "e": [(-0.11, -0.07, 0.42), (-0.165, -0.13, 0.25), (-0.18, -0.11, 0.1), (-0.23, -0.23, 0.015)]},
                 {"d": [(0.23, -0.05, 0.73), (0.35, -0.06, 0.52), (0.38, -0.11, 0.37), (0.385, -0.16, 0.14)],
                  "e": [(-0.23, -0.05, 0.73), (-0.33, -0.06, 0.52), (-0.375, -0.12, 0.37), (-0.385, -0.16, 0.14)]},
                 [osso("carga", (0, 0.05, 0.66), (0, 0.08, 0.95), "peito")]),
    pesos=pesos_bruto, junto=dict(pose=junto_bruto),
    anim=anim_dois_fluida("ini_bruto", (26, 0.62, 0.12, 0.055), (19, 0.46, 0.16, 0.085), golpe_dois_punhos, 0.95, 0.1, 0.28,
                          molas=molas_brutas + [Mola(["carga"], 2.2, 0.25, 0.8)], tomba=1))  # de costas ficaria escorado no muro
NOITE["ini_bruto_negro"] = dict(
    rig=rig_dois([(0, -0.02, 0.44), (0, -0.03, 0.52), (0, -0.01, 0.67), (0.0, -0.06, 0.8), (0, -0.09, 0.97)],
                 {"d": [(0.1, 0.01, 0.43), (0.15, 0.02, 0.25), (0.195, 0.05, 0.1), (0.22, -0.09, 0.015)],
                  "e": [(-0.1, -0.02, 0.43), (-0.15, -0.02, 0.25), (-0.175, -0.01, 0.1), (-0.225, -0.15, 0.015)]},
                 [(0.24, 0.03, 0.74), (0.335, 0.03, 0.57), (0.385, -0.01, 0.4), (0.37, -0.04, 0.2)]),
    anim=anim_dois_fluida("ini_bruto_negro", (24, 0.62, 0.115, 0.055), (18, 0.46, 0.155, 0.085), golpe_marretada, 0.85, 0.08, 0.28, molas=molas_brutas),
    junto=dict(pose=solta_bracos))


# ================================================================ Pavio
def golpe_apagar(t):
    """Avança de lado e junta as duas palmas à frente, como quem abafa uma chama."""
    P = Pose()
    prep = curva(t, [(0, 0), (0.36, 1), (0.48, 1.06), (GOLPE + 0.02, 0), (1, 0)])
    vai = curva(t, [(0.45, 0), (GOLPE + 0.02, 1), (0.72, 0.95), (1, 0)])
    tronco(P, frente=-0.22 * prep + 0.42 * vai, giro=-0.12 * prep + 0.08 * vai, cabeca=-0.1 * prep + 0.18 * vai)
    P.gira("cabeca", Y, 0.15 * prep)
    for l, sg in LADOS:
        braco(P, l, sg, frente=0.95 * prep + 1.35 * vai, abre=0.85 * prep - 0.42 * vai, cotovelo=0.35 * prep + 0.2 * vai)
        P.gira(f"mao_{l}", Z, sg * (-0.5 * prep + 0.35 * vai))
        perna(P, l, joelho=0.12 + 0.1 * vai, sg=sg)
    P.move("quadril", (0, 0.02 * prep - 0.05 * vai, -0.03 * prep - 0.02 * vai))
    return P


def junto_pavio(P, t, acao):
    solta_bracos(P, t, acao)
    n = 2 if acao == "parado" else 1
    if acao in ("parado", "andar", "correr", "dano"):
        for l, sg in LADOS:  # de repouso os braços ficam mais juntos do corpo
            P.gira(f"braco_{l}_a", Y, 0.22 * sg)
    for l, sg in LADOS:
        P.gira(f"manga_{l}", X, 0.06 * onda(t, n, 0.2 * sg))


NOITE["ini_pavio"] = dict(
    rig=rig_dois([(0, 0, 0.46), (0, 0, 0.53), (0, 0, 0.62), (0, 0, 0.735), (0, 0, 0.97)],
                 [(0.045, 0, 0.46), (0.07, -0.01, 0.27), (0.09, 0.03, 0.06), (0.11, -0.03, 0.01)],
                 [(0.09, 0.01, 0.675), (0.165, 0.01, 0.56), (0.21, -0.03, 0.475), (0.255, -0.07, 0.43)],
                 [osso("manga_d", (0.2, -0.01, 0.48), (0.2, 0.0, 0.34), "braco_d_b"), osso("manga_e", (-0.2, -0.01, 0.48), (-0.2, 0.0, 0.34), "braco_e_b")]),
    junto=dict(pose=junto_pavio), voxel=0.007,
    anim=anim_dois_fluida("ini_pavio", (22, 0.6, 0.09, 0.045), (15, 0.42, 0.13, 0.075), golpe_apagar, 0.25, 0.08, 0.22,
                          molas=[Mola(["cabeca"], 2.8, 0.4, 0.7), Mola(["mao_d"], 3.2, 0.42, 0.8), Mola(["mao_e"], 3.0, 0.42, 0.8), Mola(["manga_d"], 2.0, 0.25, 1.1), Mola(["manga_e"], 2.1, 0.25, 1.1)]))


# ================================================================ Asa-Fuligem
# Morcego: o corpo se inclina e a asa rema para baixo aberta e sobe dobrada. Paira quase em pé, voa deitado, mergulha
# de garras à frente.
def rig_asa_nova(m, g):
    ossos = [
        RAIZ,
        osso("corpo", (0, 0.06, 0.13), (0, -0.05, 0.22), "raiz"),
        osso("cabeca", (0, -0.07, 0.24), (0, -0.19, 0.26), "corpo"),
        osso("rabo", (0, 0.08, 0.12), (-0.07, 0.19, 0.1), "corpo"),
    ]
    for l, sg in LADOS:
        ossos += cadeia(f"asa_{l}", [Vector((sg * x, y, z)) for x, y, z in ((0.065, -0.03, 0.25), (0.21, -0.055, 0.325), (0.35, -0.025, 0.36), (0.49, -0.005, 0.335))], "corpo")
        ossos += cadeia(f"perna_{l}", [Vector((sg * x, y, z)) for x, y, z in ((0.035, 0.05, 0.13), (0.05, 0.075, 0.07), (0.055, 0.07, 0.01))], "corpo")
        ossos += [osso(f"orelha_{l}", (sg * 0.05, -0.12, 0.31), (sg * 0.08, -0.125, 0.4), "cabeca")]
    return criar_armadura(ossos)


def anim_asa_nova(arm):
    esq = Esqueleto(arm)

    def asas(P, t, n, amp, base=0.0, fecha=0.0, dobra=0.5, fase=0.0):
        """base: + ergue para trás; fecha: recolhe a ponta; dobra: quanto encolhe na subida."""
        for l, sg in LADOS:
            f = TAU * (n * t + fase)
            sobe = max(0.0, math.cos(f - 0.5))
            for x, k, atraso in (("a", 1.0, 0.0), ("b", 0.55, 0.9), ("c", 0.45, 1.6)):
                P.gira(f"asa_{l}_{x}", Z, sg * (amp * k * math.sin(f - atraso) + base * (1.0 if x == "a" else 0.35)))
            P.gira(f"asa_{l}_a", Y, sg * (-0.25 * dobra * sobe - 0.35 * fecha))
            P.gira(f"asa_{l}_b", Y, sg * (0.9 * dobra * sobe + 1.0 * fecha))
            P.gira(f"asa_{l}_c", Y, sg * (0.7 * dobra * sobe + 0.8 * fecha))

    def resto(P, t, n, deita=0.0, garras_=0.0):
        P.gira("raiz", X, deita)
        P.gira("cabeca", X, -0.75 * deita)
        P.gira("rabo", X, 0.15 * onda(t, n, 0.3)).gira("rabo", Z, 0.12 * onda(t, 1))
        for l, sg in LADOS:
            P.gira(f"perna_{l}_a", X, 0.5 * max(0.0, deita) + 0.1 * onda(t, n, 0.2 * sg) - 1.5 * garras_)
            P.gira(f"perna_{l}_b", X, 0.2 + 0.12 * onda(t, n, 0.2 * sg - 0.2) - 0.7 * garras_)
            P.gira(f"orelha_{l}", X, 0.1 * onda(t, n, 0.1 * sg))

    def parado(t):
        P = Pose()
        asas(P, t, 6, 0.75, 0.05)
        resto(P, t, 6, 0.5 + 0.06 * onda(t, 1))
        P.gira("cabeca", Z, 0.3 * onda(t, 1, 0.2)).gira("raiz", Y, 0.06 * onda(t, 1, 0.1))
        P.move("raiz", (0.03 * onda(t, 1), 0, 0.02 * onda(t, 2) - 0.028 * math.cos(TAU * 6 * t + 0.6)))
        for l, sg in LADOS:  # uma orelha de cada vez se vira para o som
            P.gira(f"orelha_{l}", Z, 0.5 * pulso(t, 0.3 if sg > 0 else 0.7, 0.05))
        return P

    def voa(n, deita, amp):
        def f(t):
            P = Pose()
            asas(P, t, n, amp, 0.1)
            resto(P, t, n, deita + 0.05 * onda(t, n, 0.3))
            P.move("raiz", (0, 0, -0.035 * math.cos(TAU * n * t + 0.6)))
            P.gira("raiz", Y, 0.07 * onda(t, 1))
            return P
        return f

    def ataca(t):
        P = Pose()
        prep = curva(t, [(0, 0), (0.36, 1), (0.48, 1.05), (GOLPE + 0.03, 0), (1, 0)])
        vai = curva(t, [(0.45, 0), (GOLPE + 0.03, 1), (0.72, 0.85), (1, 0)])
        livre = 1 - max(prep, vai)
        asas(P, t, 3, 0.7 * livre, 0.95 * prep - 0.55 * vai, 0.45 * vai, dobra=0.5 * livre)
        resto(P, t, 3, 0.5 - 0.65 * prep + 0.15 * vai, 0.5 * prep + 1.0 * vai)
        P.gira("cabeca", X, 0.2 * prep + 0.35 * vai)
        P.move("raiz", (0, 0.12 * prep - 0.22 * vai, 0.1 * prep - 0.1 * vai))
        return P

    def dano(t):
        P = Pose()
        k = curva(t, [(0, 0), (0.2, 1), (0.6, -0.12), (1, 0)])
        asas(P, t, 1, 0.5, 0.7 * k, 0.5 * max(0, k))
        resto(P, t, 1, 0.5 - 0.7 * k)
        P.gira("raiz", Y, 0.4 * k)
        P.move("raiz", (0, 0.09 * k, 0.03 * k))
        return P

    # morrer: as asas perdem o ar, gira em parafuso e cai de bruços com elas estendidas
    def morre(t):
        P = Pose()
        k = curva(t, [(0, 0), (0.5, 1), (1, 1)])
        asas(P, t, 4, 0.6 * (1 - k), 0.8 * pulso(t, 0.25, 0.25), 0.7 * pulso(t, 0.3, 0.25) + 0.12 * k, dobra=0.4 * (1 - k))
        resto(P, t, 2 * (1 - k), 0.5 + 0.95 * k)
        P.gira("cabeca", X, 0.4 * k).gira("cabeca", Z, 0.5 * k)
        P.gira("raiz", Z, 2.2 * k)
        P.gira("raiz", Y, 0.5 * pulso(t, 0.25, 0.25))
        P.move("raiz", (0, 0, 0.05 * pulso(t, 0.1, 0.1)))
        return P

    molas = [Mola(["rabo"], 2.4, 0.3), Mola(["orelha_d"], 4.0, 0.3, 0.8), Mola(["orelha_e"], 4.0, 0.3, 0.8)] + [Mola([f"perna_{l}_a", f"perna_{l}_b"], 2.8, 0.35, 0.8) for l in "de"]
    amostrar_fluido(arm, "parado", 72, parado, True, molas=molas, esq=esq)
    amostrar_fluido(arm, "andar", 24, voa(2, 0.85, 0.8), True, molas=molas, esq=esq)
    amostrar_fluido(arm, "correr", 16, voa(2, 1.05, 0.9), True, molas=molas, esq=esq)
    amostrar_fluido(arm, "atacar", 34, ataca, False, molas=molas, esq=esq)
    amostrar_fluido(arm, "dano", 16, dano, False, molas=molas, esq=esq)
    amostrar_fluido(arm, "morrer", 40, morre, False, molas=molas, esq=esq)


NOITE["ini_asa"] = dict(rig=rig_asa_nova, anim=anim_asa_nova, voxel=0.006)


# ================================================================ Brumeiro
# Redemoinho de bruma com uma careta de madeira: a rede de pesca e os galhos são duros, o corpo gira como um funil. Ri
# sacudindo a máscara; o golpe abre bem os braços e fecha os dois num abraço gelado.
def rig_brumeiro(m, g):
    ossos = [
        RAIZ,
        osso("coluna", (0, 0.07, 0.42), (0, 0.06, 0.52), "raiz"),
        osso("peito", (0, 0.06, 0.52), (0, 0.04, 0.66), "coluna"),
        osso("cabeca", (0, -0.05, 0.63), (0, -0.17, 0.66), "peito"),
    ]
    ossos += cadeia("fumo", [Vector(p) for p in ((0, 0.07, 0.46), (0, 0.07, 0.35), (0.03, 0.06, 0.24), (0.04, 0.05, 0.14), (0, 0.09, 0.03))], "raiz")
    for l, sg in LADOS:
        ossos += cadeia(f"franja_{l}", [Vector(p) for p in ((0.21 * sg, -0.01, 0.56), (0.205 * sg, -0.02, 0.43), (0.2 * sg, -0.015, 0.27))], "peito")
        ossos += [osso(f"clavicula_{l}", (0.06 * sg, 0.06, 0.62), (0.24 * sg, 0.07, 0.54), "peito"),
                  osso(f"braco_{l}_a", (0.24 * sg, 0.07, 0.54), (0.35 * sg, 0.07, 0.41), f"clavicula_{l}"),
                  osso(f"braco_{l}_b", (0.35 * sg, 0.07, 0.41), (0.385 * sg, -0.06, 0.27), f"braco_{l}_a"),
                  osso(f"mao_{l}", (0.385 * sg, -0.06, 0.27), (0.4 * sg, -0.105, 0.22), f"braco_{l}_b"),
                  osso(f"dedos_{l}", (0.4 * sg, -0.105, 0.22), (0.4 * sg, -0.17, 0.12), f"mao_{l}")]
    return criar_armadura(ossos)


def pesos_brumeiro(m, arm):
    """A máscara e os juncos são uma peça só; a rede e as cordas vão com o peito, não com o braço."""
    import numpy as np
    co = pontos_da_malha(m)
    x, y, z = np.abs(co[:, 0]), co[:, 1], co[:, 2]
    fumo = np.zeros(len(co), bool)
    m.data.vertices.foreach_get("select", fumo)
    cara = ((y < -0.085) & (z > 0.45) & (x < 0.12)) | ((z > 0.69) & (y < 0.0)) | ((z > 0.62) & (x < 0.13) & (y < -0.06))
    trocar_pesos(m, np.nonzero(cara & ~fumo)[0], lambda p: {"cabeca": 1.0})
    rede = ~cara & ~fumo & (z > 0.55)
    trocar_pesos(m, np.nonzero(rede)[0], lambda p: {"peito": 1.0 - min(0.45, max(0.0, (abs(p.x) - 0.14) * 4)), f"clavicula_{'d' if p.x > 0 else 'e'}": min(0.45, max(0.0, (abs(p.x) - 0.14) * 4))})


def anim_brumeiro(arm):
    esq = Esqueleto(arm)

    def funil(P, t, n=2, atras=0.0, amp=1.0):
        """A bruma gira: cada osso da coluna aponta para um lado, um quarto de volta atrás do de cima."""
        for i, x in enumerate("abcd"):
            f = t * n - 0.2 * i
            P.gira(f"fumo_{x}", X, atras * (0.35, 0.35, 0.3, 0.3)[i] + amp * (0.07 + 0.075 * i) * math.cos(TAU * f))
            P.gira(f"fumo_{x}", Y, amp * (0.07 + 0.075 * i) * math.sin(TAU * f))

    def franja(P, t, n=1, sopra=0.0, amp=1.0):
        for l, sg in LADOS:
            for i, x in enumerate("ab"):
                P.gira(f"franja_{l}_{x}", X, sopra * (0.5, 0.4)[i] + amp * (0.05 + 0.05 * i) * onda(t, n, -0.17 * i + 0.2 * sg))
                P.gira(f"franja_{l}_{x}", Y, amp * (0.04 + 0.05 * i) * onda(t, n, 0.25 - 0.17 * i))

    def garra(P, l, abre):
        P.gira(f"dedos_{l}", X, 0.5 * abre).gira(f"mao_{l}", X, 0.3 * abre)

    # parado: boia, espia de lado com a máscara torta e ri sacudindo os ombros
    def parado(t):
        P = Pose()
        ri = pulso(t, 0.3, 0.13) + 0.8 * pulso(t, 0.82, 0.1)
        treme = onda(t, 20) * ri
        P.move("raiz", (0.03 * onda(t), 0.012 * onda(t, 2, 0.2), 0.025 + 0.028 * onda(t, 2)))
        P.gira("coluna", Y, 0.08 * onda(t, 1, 0.15)).gira("coluna", Z, 0.1 * onda(t, 1, 0.3)).gira("coluna", X, -0.1 * ri)
        P.gira("peito", X, 0.05 * onda(t, 2, 0.3) + 0.05 * treme)
        tomba = curva(t, [(0, 0), (0.12, 0.42), (0.45, 0.36), (0.58, -0.4), (0.92, -0.34), (1, 0)])
        P.gira("cabeca", Y, tomba + 0.07 * treme).gira("cabeca", Z, 0.45 * tomba).gira("cabeca", X, -0.14 * ri + 0.06 * treme)
        for l, sg in LADOS:
            f = onda(t, 2, 0.25 * sg)
            braco(P, l, sg, frente=0.12 + 0.12 * f, abre=0.05 + 0.08 * onda(t, 1, 0.25 * sg) + 0.12 * ri, cotovelo=0.15 + 0.15 * onda(t, 2, 0.25 * sg - 0.12) + 0.35 * ri)
            P.gira(f"clavicula_{l}", Y, -sg * 0.06 * treme)
            garra(P, l, 0.25 + 0.55 * onda(t, 4, 0.3 * sg) * (0.4 + 0.6 * ri))
        franja(P, t, 2)
        funil(P, t, 4)
        return P

    def desliza(inclina, n):
        def f(t):
            P = Pose()
            P.move("raiz", (0.035 * onda(t), 0, 0.03 + 0.025 * onda(t, 2, 0.1)))
            P.gira("raiz", X, 0.35 * inclina)
            P.gira("coluna", X, 0.3 * inclina).gira("coluna", Y, 0.12 * onda(t, 1, 0.2)).gira("coluna", Z, 0.16 * onda(t, 1, 0.1))
            P.gira("peito", X, 0.12 * inclina).gira("peito", Z, 0.14 * onda(t, 1, 0.02))
            P.gira("cabeca", X, -0.85 * inclina + 0.05 * onda(t, 2)).gira("cabeca", Y, 0.2 * onda(t, 1, 0.3)).gira("cabeca", Z, -0.22 * onda(t, 1, 0.05))
            for l, sg in LADOS:
                f_ = onda(t, 1, 0.25 * sg)
                braco(P, l, sg, frente=0.35 + 0.35 * inclina + 0.3 * f_, abre=0.1 - 0.06 * f_, cotovelo=0.25 - 0.25 * f_, gira=-0.35 * inclina)
                garra(P, l, 0.5 * onda(t, 1, 0.25 * sg - 0.15))
            franja(P, t, n, sopra=0.8 * inclina)
            funil(P, t, n, atras=1.2 * inclina, amp=1.1)
            return P
        return f

    def ataca(t):
        P = Pose()
        prep = curva(t, [(0, 0), (0.34, 1), (0.47, 1.1), (GOLPE + 0.01, 0), (1, 0)])
        vai = curva(t, [(0.44, 0), (GOLPE + 0.02, 1), (0.7, 0.92), (1, 0)])
        P.move("raiz", (0, 0.09 * prep - 0.2 * vai, 0.025 + 0.1 * prep - 0.02 * vai))
        P.gira("raiz", X, -0.14 * prep + 0.2 * vai)
        P.gira("coluna", X, -0.28 * prep + 0.3 * vai)
        P.gira("peito", X, -0.25 * prep + 0.25 * vai).gira("peito", Z, 0.12 * onda(t, 12) * pulso(t, 0.4, 0.1))
        P.gira("cabeca", X, 0.2 * prep - 0.35 * vai).gira("cabeca", Y, 0.35 * prep - 0.2 * vai)
        for l, sg in LADOS:
            tarde = 1.0 if sg > 0 else 0.88
            braco(P, l, sg, frente=(0.55 * prep + 1.0 * vai) * tarde, abre=0.95 * prep - 0.1 * vai, cotovelo=0.35 * prep + 0.35 * vai, gira=0.35 * prep - 1.0 * vai)
            garra(P, l, -0.7 * prep + 0.9 * vai)
        franja(P, t, 1, sopra=-0.3 * prep + 0.9 * vai)
        funil(P, t, 3, atras=-0.4 * prep + 0.9 * vai, amp=1.0 + 0.6 * prep)
        return P

    def dano(t):
        P = Pose()
        k = curva(t, [(0, 0), (0.18, 1), (0.5, 0.3), (1, 0)])
        P.move("raiz", (0, 0.1 * k, 0.025 + 0.02 * k))
        P.gira("coluna", X, -0.35 * k).gira("coluna", Z, 0.5 * k)
        P.gira("cabeca", X, -0.35 * k).gira("cabeca", Y, 0.55 * k).gira("cabeca", Z, 0.3 * pulso(t, 0.45, 0.25))
        for l, sg in LADOS:
            braco(P, l, sg, frente=0.12 + 0.5 * k, abre=0.05 + 0.5 * k, cotovelo=0.15 + 0.5 * k)
            garra(P, l, -0.6 * k)
        franja(P, t, 1, sopra=-0.6 * k)
        funil(P, t, 1, atras=-0.6 * k)
        return P

    def morre(t):
        # o funil perde o eixo, dá uma volta em si mesmo e se desmancha: a rede, os galhos e a máscara caem
        P = Pose()
        arco = curva(t, [(0, 0), (0.2, 1), (0.36, 0.95), (0.55, 0), (1, 0)])
        cai = curva(t, [(0.32, 0), (0.6, 0.95), (0.68, 1), (1, 1)])
        P.move("raiz", (0, 0, 0.025 + 0.05 * arco - 0.4 * cai))
        P.gira("raiz", Z, 2.2 * curva(t, [(0, 0), (0.6, 1), (1, 1)]))
        P.gira("coluna", X, -0.3 * arco + 0.3 * cai).gira("coluna", Y, 0.25 * onda(t, 4) * arco)
        P.gira("peito", X, -0.2 * arco + 0.35 * cai).gira("peito", Y, 0.12 * cai)
        P.gira("cabeca", X, -0.3 * arco + 0.25 * cai).gira("cabeca", Y, 0.4 * onda(t, 5) * arco + 0.35 * cai)
        for l, sg in LADOS:
            tarde = curva(t, [(0.4, 0), (0.72, 1), (1, 1)])
            braco(P, l, sg, frente=0.12 + 0.2 * arco + 0.5 * tarde, abre=0.05 + 0.9 * arco + 0.4 * tarde, cotovelo=0.15 + 0.2 * arco)
            garra(P, l, -0.8 * arco + 0.3 * tarde)
        franja(P, t, 2, amp=1 - cai)
        funil(P, t, 4, amp=1.0 + 1.2 * arco - 0.8 * cai)
        return P

    def deitar(poses):
        panos(esq, poses, [([f"franja_{l}_{x}" for x in "ab"], (sg, -0.4, 0)) for l, sg in LADOS] + [([f"fumo_{x}" for x in "abcd"], (0.2, 1, 0))]
              + [([f"braco_{l}_a", f"braco_{l}_b", f"mao_{l}", f"dedos_{l}"], (0.8 * sg, -0.6, 0)) for l, sg in LADOS], 0.03)

    molas = [Mola([f"franja_{l}_{x}" for x in "ab"], 1.8 + 0.15 * i, 0.28, 1.1) for i, l in enumerate("de")]
    molas += [Mola(["fumo_c", "fumo_d"], 1.7, 0.35, 0.9), Mola(["cabeca"], 3.4, 0.4, 0.6)] + [Mola([f"mao_{l}", f"dedos_{l}"], 3.2, 0.4, 0.8) for l in "de"]
    amostrar_fluido(arm, "parado", 120, parado, True, molas=molas, esq=esq)
    amostrar_fluido(arm, "andar", 40, desliza(0.45, 2), True, molas=molas, esq=esq)
    amostrar_fluido(arm, "correr", 28, desliza(0.75, 2), True, molas=molas, esq=esq)
    amostrar_fluido(arm, "atacar", 34, ataca, False, molas=molas, esq=esq)
    amostrar_fluido(arm, "dano", 16, dano, False, molas=molas, esq=esq)
    amostrar_fluido(arm, "morrer", 48, morre, False, molas=molas, esq=esq, cai=False, fim=deitar)


NOITE["ini_brumeiro"] = dict(rig=rig_brumeiro, anim=anim_brumeiro, pesos=pesos_brumeiro, voxel=0.007,
                             fumaca=((0.0, 0.0, 0.42), 0.24, 84, lambda co: co[:, 2] < 0.52))


# ================================================================ Os que andam aos pulos: Sapinho-Badalo e Lodinho
# Quatro pés no chão e o corpo no meio. O pulo é um ciclo: cai nas patas da frente, as de trás chegam logo, o corpo amassa,
# as de trás esticam e o corpo voa. Cada pé que está no chão fica no chão (Pernas), então o pulo empurra de verdade.
def rig_pulador(tronco_, papo_, frente_, tras_, extras=()):
    """tronco_: anca, meio, nuca, focinho; papo_: raiz e ponta; frente_: ombro, cotovelo, pulso, ponta; tras_: quadril, joelho,
    tornozelo, ponta."""
    def rig(m, g):
        ossos = [RAIZ, osso("quadril", tronco_[0], tronco_[1], "raiz"), osso("peito", tronco_[1], tronco_[2], "quadril", liga=True),
                 osso("cabeca", tronco_[2], tronco_[3], "peito", liga=True), osso("papo", papo_[0], papo_[1], "peito")]
        for n, j, pai in (("1", frente_, "peito"), ("2", tras_, "quadril")):
            for l, p in lados(j).items():
                ossos += [osso(f"pata{n}_{l}_a", p[0], p[1], pai), osso(f"pata{n}_{l}_b", p[1], p[2], f"pata{n}_{l}_a", liga=True),
                          osso(f"pe{n}_{l}", p[2], p[3], f"pata{n}_{l}_b", liga=True)]
        return criar_armadura(ossos + list(extras))
    return rig


def anim_pulador(nome, andar, correr, ataque, molas=(), extra=None, morte="costas", agacha=1.0):
    """andar e correr: (quadros, fração com o pé no chão, meio passo, altura do voo). ataque: "cuspe" (enche o papo e chicoteia) ou "patada" (salta e
    cai com as duas patas da frente). morte: "costas" (sapo de barriga para cima) ou "derrete" (o corpo se espalha). agacha: quanto
    amassa ao cair (o Lodinho já anda com a barriga no chão)."""
    fases = {"1_d": 0.0, "1_e": 0.985, "2_d": 0.86, "2_e": 0.845}

    def fn(arm):
        esq = Esqueleto(arm)
        pele = Pele(arm, esq)
        pn = Pernas(esq)
        for fl in fases:
            o = [f"pata{fl}_a", f"pata{fl}_b"]
            pn.por(fl, o, {n: (X, Y, Z) for n in o}, sola=f"pe{fl}")
        pn.calcar(pele)

        def pulo(acao, quadros, apoio, meio, alto):
            m = Marcha(quadros, apoio, meio, 0.6 * alto, fases)
            solta = 0.14 + apoio  # quando as patas de trás, que caem em 0.14, largam o chão

            def voo(t):
                """0 no chão, 1 no alto do pulo (parábola entre largar e cair)."""
                u = (t - solta + 0.02) / (1 - solta + 0.02)
                return 4 * u * (1 - u) if 0 < u < 1 else 0.0
            forca = 1.0 if acao == "correr" else 0.65

            def pose(t):
                P = Pose()
                v = voo(t)
                amassa = curva(t, [(0, 0.25), (0.3 * solta, 1), (0.54 * solta, 0.92), (0.9 * solta, -0.35), (solta + 0.04, -0.2), (0.8, 0), (1, 0.25)])
                empina = curva(t, [(0, 0.75), (0.23 * solta, 0.5), (0.54 * solta, -0.1), (0.86 * solta, -1), (solta + 0.06, -0.95), (0.86, 0.55), (1, 0.75)])
                P.move("quadril", (0, 0, alto * v - 0.085 * forca * agacha * amassa))
                P.gira("quadril", X, 0.3 * forca * empina)
                P.gira("peito", X, 0.1 * forca * amassa - 0.05 * empina)
                P.gira("cabeca", X, -0.26 * forca * empina - 0.08 * amassa)  # a cabeça fica olhando para a frente
                P.gira("quadril", Z, 0.03 * onda(t))
                return P if not extra else (extra(P, t, acao) or P)

            def pes(t):
                r, so = {}, {}
                for fl in fases:
                    d, ar, u, k = m.pe(fl, t)
                    if fl[0] == "2":
                        if u is None:  # no fim do apoio o calcanhar sobe e o dedo empurra
                            so[fl] = 0.75 * suave((k - 0.55) / 0.45)
                        else:  # sai esticada para trás e se recolhe antes de cair
                            d = d + Vector((0, 0.2 * forca * pulso(u, 0.25, 0.35), 0))
                            so[fl] = 0.75 * (1 - suave(u / 0.9)) + 0.5 * pulso(u, 0.3, 0.35)
                        d = d + Vector((0, 0, alto * v_ * 0.85)) if (v_ := voo(t)) and u is not None else d
                    else:
                        d = d + Vector((0, -0.03 * forca, 0))
                        if u is not None:
                            d = d + Vector((0, -0.05 * forca * pulso(u, 0.75, 0.3), alto * voo(t) * 0.95))
                            so[fl] = 0.5 * pulso(u, 0.35, 0.4) - 0.3 * pulso(u, 0.9, 0.14)
                        else:
                            so[fl] = 0.3 * suave((k - 0.75) / 0.25)
                    r[fl] = d
                return r, so
            amostrar_fluido(arm, acao, quadros, pose, True, pn, pes, molas, esq)
            return m

        # parado: respira fundo, olha para um lado e para o outro aos arrancos (como sapo) e ajeita uma pata por vez
        def parado(t):
            P = Pose()
            olha = curva(t, [(0, 0), (0.12, 0), (0.17, 1), (0.4, 1), (0.45, 0.2), (0.6, 0.2), (0.65, -0.9), (0.88, -0.9), (0.94, 0), (1, 0)])
            lado = curva(t, [(0, 0), (0.24, 1), (0.5, 0.2), (0.76, -1), (1, 0)])
            r = onda(t, 4)
            P.move("quadril", (0.02 * lado, 0, -0.012 + 0.009 * r))
            P.gira("quadril", Y, 0.05 * lado).gira("quadril", X, 0.02 * r)
            P.gira("peito", X, -0.03 * r).gira("peito", Z, 0.1 * olha)
            P.gira("cabeca", Z, 0.24 * olha).gira("cabeca", Y, -0.1 * olha).gira("cabeca", X, 0.03 * onda(t, 4, -0.2))
            return P if not extra else (extra(P, t, "parado") or P)

        def pes_parado(t):
            r = {fl: Vector() for fl in fases}
            r["1_d"] = Vector((0, 0, 0.05 * pulso(t, 0.79, 0.05)))
            r["1_e"] = Vector((0, 0, 0.05 * pulso(t, 0.27, 0.05)))
            return r, {"1_d": 0.4 * pulso(t, 0.79, 0.05), "1_e": 0.4 * pulso(t, 0.27, 0.05)}

        BATE = GOLPE + 0.03

        def cospe(t):
            P = Pose()
            prep = curva(t, [(0, 0), (0.36, 1), (0.49, 1.08), (BATE, 0), (1, 0)])
            vai = curva(t, [(0.45, 0), (BATE, 1), (0.7, 0.8), (1, 0)])
            P.move("quadril", (0, 0.1 * prep - 0.1 * vai, -0.06 * prep + 0.03 * vai))
            P.gira("quadril", X, -0.26 * prep + 0.2 * vai)
            P.gira("peito", X, -0.1 * prep + 0.14 * vai)
            P.gira("cabeca", X, -0.26 * prep + 0.22 * vai)
            return P if not extra else (extra(P, t, "atacar") or P)

        def patada(t):
            # senta na anca com as patas no alto e despenca com o corpo todo em cima delas
            P = Pose()
            prep = curva(t, [(0, 0), (0.2, 0.5), (0.4, 1), (0.48, 1.05), (BATE, 0), (1, 0)])
            vai = curva(t, [(0.44, 0), (BATE, 1), (0.7, 0.9), (1, 0)])
            P.move("quadril", (0, 0.08 * prep - 0.16 * vai, -0.03 * prep + 0.11 * pulso(t, 0.49, 0.1) - 0.09 * vai))
            P.gira("quadril", X, -0.62 * prep + 0.2 * vai)
            P.gira("peito", X, -0.12 * prep + 0.12 * vai)
            P.gira("cabeca", X, 0.42 * prep - 0.22 * vai)
            return P if not extra else (extra(P, t, "atacar") or P)

        def pes_patada(t):
            r, so = {}, {}
            for i, fl in enumerate(("1_d", "1_e")):
                sg = 1 if fl[-1] == "d" else -1
                sobe = curva(t, [(0, 0), (0.1, 0), (0.38 + 0.02 * i, 1), (0.48, 1.05), (BATE + 0.008 * i, 0), (1, 0)])
                vai = curva(t, [(0.44, 0), (BATE, 1), (0.8 + 0.05 * i, 1), (0.93 + 0.05 * i, 0), (1, 0)])
                r[fl] = Vector((0.03 * sg * sobe, -0.05 * sobe - 0.15 * vai, 0.42 * sobe + 0.04 * pulso(t, 0.86 + 0.05 * i, 0.07)))
                so[fl] = -0.7 * sobe
                r[f"2_{fl[-1]}"] = Vector()
            return r, so

        def dano(t):
            P = Pose()
            k = curva(t, [(0, 0), (0.18, 1), (0.45, -0.2), (0.7, 0.05), (1, 0)])
            P.move("quadril", (0.02 * k, 0.07 * k, -0.05 * abs(k)))
            P.gira("quadril", X, -0.12 * k).gira("quadril", Y, 0.12 * k)
            P.gira("peito", Z, 0.12 * k)
            P.gira("cabeca", X, -0.25 * k).gira("cabeca", Z, 0.25 * k)
            return P if not extra else (extra(P, t, "dano") or P)

        def pata(P, fl, abre, frente, dobra):
            sg = 1 if fl[-1] == "d" else -1
            P.gira(f"pata{fl}_a", Y, -sg * abre).gira(f"pata{fl}_a", X, -frente)
            P.gira(f"pata{fl}_b", X, dobra)

        def morre_costas(t):
            # um salto torto para trás, cai de barriga para cima e as patas esperneiam até parar
            P = Pose()
            sobe = pulso(t, 0.24, 0.22)
            vira = curva(t, [(0, 0), (0.08, 0.02), (0.42, 1.04), (0.52, 0.97), (0.62, 1), (1, 1)])
            P.move("raiz", (0, -0.25 * vira, 0.16 * sobe + 0.4 * vira))
            P.gira("raiz", Y, 0.2 * vira).gira("raiz", X, -1.75 * vira)
            P.gira("peito", X, -0.1 * vira)
            P.gira("cabeca", X, -0.3 * vira + 0.1 * pulso(t, 0.6, 0.15))
            fica = 1 - curva(t, [(0, 0), (0.45, 0), (0.95, 1), (1, 1)])
            for i, fl in enumerate(fases):
                chuta = 0.5 * onda(t, 6, 0.27 * i) * fica * vira
                solta = curva(t, [(0.05, 0), (0.4, 0.4), (0.75 + 0.04 * i, 1), (1, 1)])
                pata(P, fl, 0.6 * solta + 0.15 * chuta, (0.5 if fl[0] == "1" else -0.3) * vira + chuta, (-0.5 if fl[0] == "1" else 0.4) * solta + 0.4 * chuta)
            return P if not extra else (extra(P, t, "morrer") or P)

        def derrete(t):
            # as patas escorregam para os lados, o corpo desaba, a cabeça afunda por último e o que era bicho vira um monte
            P = Pose()
            cede = curva(t, [(0, 0), (0.12, -0.15), (0.42, 1.05), (0.5, 0.94), (0.6, 1), (1, 1)])
            tarde = curva(t, [(0, 0), (0.2, -0.2), (0.62, 1.05), (0.72, 0.97), (0.8, 1), (1, 1)])
            P.move("raiz", (0, 0, -0.115 * cede))
            P.gira("quadril", Y, 0.08 * cede).gira("quadril", X, 0.04 * cede)
            P.gira("peito", X, 0.12 * tarde)
            P.gira("cabeca", X, 0.16 * tarde - 0.3 * pulso(t, 0.14, 0.14)).gira("cabeca", Y, 0.2 * tarde)
            for i, fl in enumerate(fases):
                k = curva(t, [(0.04 * i, 0), (0.42 + 0.04 * i, 1.0), (1, 1)])
                pata(P, fl, 0.22 * k, (0.2 if fl[0] == "1" else -0.25) * k, 0.1 * k)
            return P if not extra else (extra(P, t, "morrer") or P)

        amostrar_fluido(arm, "parado", 120, parado, True, pn, pes_parado, molas, esq)
        ma, mc = pulo("andar", *andar), pulo("correr", *correr)
        if ataque == "cuspe":
            amostrar_fluido(arm, "atacar", 34, cospe, False, pn, None, molas, esq)
        else:
            amostrar_fluido(arm, "atacar", 34, patada, False, pn, pes_patada, molas, esq)
        amostrar_fluido(arm, "dano", 14, dano, False, pn, None, molas, esq)
        amostrar_fluido(arm, "morrer", 46, morre_costas if morte == "costas" else derrete, False, molas=molas, esq=esq, cai=morte == "costas")
        guardar_velocidade(nome, ma, mc)
    return fn


def papo_sapinho(esq, poses, acao):
    """O papo com o sininho: respira depressa parado, enche até quase estourar antes do cuspe."""
    for i, po in enumerate(poses):
        t = i / (len(poses) - 1)
        if acao == "atacar":
            k = curva(t, [(0, 1), (0.3, 1.22), (0.49, 1.34), (GOLPE + 0.03, 0.82), (0.72, 0.92), (1, 1)]) + 0.025 * onda(t, 9) * pulso(t, 0.42, 0.14)
        elif acao == "morrer":
            k = curva(t, [(0, 1), (0.15, 1.15), (0.4, 0.85), (1, 0.82)])
        elif acao == "parado":
            k = 1.03 + 0.04 * onda(t, 8) * (0.5 + 0.5 * onda(t, 1))
        else:
            k = 1.0 + 0.05 * onda(t, 1, 0.1)
        po["papo"].append(Vector((k, k, k)))


def descolar(m, partes, pares):
    """Corta a pele entre partes que o modelo trouxe coladas (o braço e a perna do sapo sentado), que esticava como borracha no
    pulo, e tampa os dois lados do corte. partes: {nome: (prefixos de osso)}; pares: [(parte, parte)] que não se tocam."""
    import numpy as np
    nomes = list(partes)
    de = {g.index: next((k for k, o in enumerate(nomes) if g.name.startswith(partes[o])), -1) for g in m.vertex_groups}
    peso = np.zeros((len(m.data.vertices), len(nomes) + 1))
    for v in m.data.vertices:
        for g in v.groups:
            peso[v.index, de[g.group]] += g.weight
    dono = peso.argmax(1)
    solta = {frozenset((nomes.index(a), nomes.index(b))) for a, b in pares}
    # cada lado do corte fica só com os ossos dele, senão a beirada ainda vai atrás do vizinho
    inimigos = {k: {j for par in solta if k in par for j in par if j != k} for k in range(len(nomes))}
    _, junto = np.unique(pontos_da_malha(m).round(4), axis=0, return_inverse=True)
    junto = junto.ravel()
    bm = bmesh.new()
    bm.from_mesh(m.data)
    bm.verts.ensure_lookup_table()
    chave = lambda e: frozenset((int(junto[e.verts[0].index]), int(junto[e.verts[1].index])))
    ruins = [f for f in bm.faces if any(frozenset((int(dono[a.index]), int(dono[b.index]))) in solta for a in f.verts for b in f.verts)]
    antes = {}
    for f in bm.faces:
        for e in f.edges:
            antes.setdefault(chave(e), set()).add(f)
    ruins_ = set(ruins)
    beira = {k for k, fs in antes.items() if fs & ruins_ and fs - ruins_}
    uv = bm.loops.layers.uv.active
    lado = {}  # de que canto de face sai cada aresta da beirada: ponto -> (ponto seguinte, vértices, uvs, material)
    for f in bm.faces:
        if f in ruins_:
            continue
        for l in f.loops:
            a, b = l.vert, l.link_loop_next.vert
            if frozenset((int(junto[a.index]), int(junto[b.index]))) in beira:
                lado[int(junto[b.index])] = (int(junto[a.index]), b, a, l.link_loop_next[uv].uv.copy(), l[uv].uv.copy(), f.material_index)
    lacos, vistos = [], set()
    for ini in lado:
        anel, k = [], ini
        while k in lado and k not in vistos:
            vistos.add(k)
            anel.append(lado[k])
            k = lado[k][0]
        if len(anel) > 2:
            lacos.append(anel)
    camada = bm.verts.layers.deform.active
    for v in bm.verts:
        w = v[camada]
        if dono[v.index] < len(nomes):
            for g in [g for g in w.keys() if de[g] in inimigos[int(dono[v.index])]]:
                del w[g]
        t = sum(w.values())
        for g in w.keys():
            w[g] /= max(t, 1e-6)
    for anel in lacos:
        c = bm.verts.new(sum((x[1].co for x in anel), Vector()) / len(anel))
        soma = {}
        for x in anel:
            for g, w in x[1][camada].items():
                soma[g] = soma.get(g, 0.0) + w / len(anel)
        for g, w in soma.items():
            c[camada][g] = w
        for _, a, b, ua, ub, mat in anel:
            f = bm.faces.new((a, b, c))
            f.smooth, f.material_index = True, mat
            for l, q in zip(f.loops, (ua, ub, (ua + ub) / 2)):
                l[uv].uv = q
    bmesh.ops.delete(bm, geom=ruins, context='FACES')
    bmesh.ops.delete(bm, geom=[v for v in bm.verts if not v.link_faces], context='VERTS')
    bm.to_mesh(m.data)
    bm.free()
    print("DESCOLADO", len(ruins), "faces, tampas", [len(a) for a in lacos])


def pesos_sapinho(m, arm):
    b, c = {}, []
    for l in "de":
        b |= {f"braco_{l}": (f"pata1_{l}_a",), f"mao_{l}": (f"pata1_{l}_b", f"pe1_{l}"), f"coxa_{l}": (f"pata2_{l}_a",), f"pe_{l}": (f"pata2_{l}_b", f"pe2_{l}")}
        c += [(f"braco_{l}", f"coxa_{l}"), (f"braco_{l}", f"pe_{l}"), (f"mao_{l}", f"coxa_{l}"), (f"mao_{l}", f"pe_{l}"), (f"mao_{l}", "corpo"), (f"pe_{l}", "corpo")]
    b["corpo"] = ("quadril", "peito", "cabeca", "papo", "raiz")
    descolar(m, b, c)


NOITE["ini_sapinho"] = dict(
    rig=rig_pulador([(0, 0.2, 0.42), (0, 0.05, 0.56), (0, -0.06, 0.74), (0, -0.28, 0.88)], [(0, -0.12, 0.6), (0, -0.33, 0.62)],
                    [(0.24, 0.02, 0.6), (0.36, 0.04, 0.41), (0.28, -0.02, 0.1), (0.33, -0.15, 0.015)],
                    [(0.15, 0.2, 0.36), (0.32, 0.12, 0.27), (0.2, 0.2, 0.12), (0.25, 0.05, 0.015)]),
    anim=anim_pulador("ini_sapinho", (24, 0.42, 0.13, 0.12), (17, 0.28, 0.24, 0.26), "cuspe", molas=[Mola(["cabeca"], 3.4, 0.45, 0.5)]),
    junto=dict(fim=papo_sapinho), pesos=pesos_sapinho, voxel=0.015)  # com 0.01 ele saía oco (tem furos na malha) e o braço puxava as costas


GALHOS = {"d": [(0.17, -0.25, 0.49), (0.2, -0.26, 0.58), (0.22, -0.25, 0.62)], "e": [(-0.17, -0.27, 0.5), (-0.22, -0.26, 0.58), (-0.23, -0.24, 0.64)]}


def treme_lodo(esq, poses, acao):
    """A barriga de lama treme depois de cada baque."""
    for i, po in enumerate(poses):
        t = i / (len(poses) - 1)
        if acao in ("andar", "correr"):
            k = 0.07 * pulso(t, 0.12, 0.16) - 0.05 * pulso(t, 0.6, 0.3)
        elif acao == "atacar":
            k = -0.05 * pulso(t, 0.42, 0.2) + 0.12 * pulso(t, GOLPE + 0.07, 0.06) - 0.05 * pulso(t, GOLPE + 0.17, 0.06)
        elif acao == "morrer":
            k = 0.1 * curva(t, [(0, 0), (0.4, 1), (0.5, 0.5), (0.62, 0.9), (1, 0.8)])
            c = curva(t, [(0, 0), (0.1, -0.12), (0.42, 1.08), (0.52, 0.9), (0.64, 1), (1, 1)])
            po["quadril"].append(Vector((1 + 0.3 * c, 1 + 0.1 * c, 1 - 0.42 * c)))  # vira um monte de lama
        else:
            k = 0.03 * onda(t, 4 if acao == "parado" else 1)
        po["papo"].append(Vector((1 + k, 1 + k, 1 - 0.6 * k)))


def pesos_lodinho(m, arm):
    """O lombo não vai com as patas, e o galho e a barba só levam o que é deles: a mola do galho erguia uma corcova."""
    import numpy as np
    co = pontos_da_malha(m)
    x, y, z = np.abs(co[:, 0]), co[:, 1], co[:, 2]
    galho = np.clip((z - 0.48) / 0.05, 0, 1) * ((y < -0.17) & (x > 0.12))
    barba = np.clip((0.31 - z) / 0.05, 0, 1) * (y < -0.36)
    perna = np.clip(1 - (z - 0.27) / 0.06, 0, 1)
    fica = {g.index: galho if g.name.startswith("galho") else barba if g.name == "barba" else perna if g.name.startswith(("pata", "pe1", "pe2", "papo")) else None
            for g in m.vertex_groups}
    for i, v in enumerate(m.data.vertices):
        for g in v.groups:
            if fica[g.group] is not None:
                g.weight *= float(fica[g.group][i])
        soma = sum(g.weight for g in v.groups)
        if soma < 1e-3:
            m.vertex_groups["quadril" if y[i] > 0.1 else "peito" if y[i] > -0.16 else "cabeca"].add([i], 1.0, 'REPLACE')
        else:
            for g in v.groups:
                g.weight /= soma


NOITE["ini_lodinho"] = dict(
    rig=rig_pulador([(0, 0.28, 0.2), (0, 0.05, 0.28), (0, -0.16, 0.33), (0, -0.47, 0.35)], [(0, 0.05, 0.12), (0, -0.25, 0.13)],
                    [(0.22, -0.12, 0.28), (0.34, -0.24, 0.21), (0.27, -0.33, 0.08), (0.25, -0.48, 0.015)],
                    [(0.22, 0.2, 0.2), (0.35, 0.06, 0.19), (0.33, 0.24, 0.07), (0.33, 0.1, 0.015)],
                    [o for l, pts in GALHOS.items() for o in cadeia(f"galho_{l}", [Vector(p) for p in pts], "cabeca")]
                    + [osso("barba", (0, -0.43, 0.29), (0, -0.45, 0.16), "cabeca")]),
    anim=anim_pulador("ini_lodinho", (22, 0.42, 0.1, 0.1), (15, 0.28, 0.16, 0.2), "patada", morte="derrete", agacha=0.5,
                      molas=[Mola([f"galho_{l}_a", f"galho_{l}_b"], 3.4, 0.2, 1.2) for l in "de"] + [Mola(["barba"], 2.2, 0.25, 1.2), Mola(["cabeca"], 3.6, 0.45, 0.4)]),
    junto=dict(fim=treme_lodo), pesos=pesos_lodinho, voxel=0.009)


# ================================================================ máscara da fumaça
def ilhas(m):
    """Pedaço ligado de cada vértice, juntando os que só a textura separou."""
    import numpy as np
    co = pontos_da_malha(m)
    _, de = np.unique(np.round(co, 5), axis=0, return_inverse=True)
    de = de.ravel()
    pai = list(range(de.max() + 1))

    def raiz_(a):
        while pai[a] != a:
            pai[a] = pai[pai[a]]
            a = pai[a]
        return a
    for e in m.data.edges:
        a, b = raiz_(de[e.vertices[0]]), raiz_(de[e.vertices[1]])
        pai[a] = b
    return np.array([raiz_(d) for d in de])


def separar_fumaca(m):
    """O material "fumaca" marca a fumaça: os vértices dela ficam selecionados e a malha volta a ter um material só."""
    import numpy as np
    qual = next((i for i, x in enumerate(m.data.materials) if x.name.startswith("fumaca")), None)
    fumo = np.zeros(len(m.data.vertices), bool)
    if qual is not None:
        for p in m.data.polygons:
            if p.material_index == qual:
                fumo[list(p.vertices)] = True
        m.data.polygons.foreach_set("material_index", [0] * len(m.data.polygons))
        while len(m.data.materials) > 1:
            m.data.materials.pop(index=1)
    return fumo


def mascarar(m, fumo, peito, raio, tufos, onde=None):
    import numpy as np
    co = pontos_da_malha(m)
    for a in list(m.data.color_attributes):
        m.data.color_attributes.remove(a)
    at = m.data.color_attributes.new("Fumaca", 'BYTE_COLOR', 'POINT')
    dados = np.ones((len(co), 4), np.float32)
    dados[:, 0] = ~fumo
    dados[:, 1] = np.clip(1.0 - np.linalg.norm(co - np.array(peito), axis=1) / raio, 0, 1)
    dados[:, 2] = semear(co, fumo & onde(co) if onde else fumo, tufos)
    at.data.foreach_set("color", dados.ravel())
    m.data.color_attributes.active_color = at
    m.data.color_attributes.render_color_index = 0


def semear(co, fumo, quantos, viz=0.1, folga=0.07):
    """Onde nascem os tufos: pontos bem espalhados pela fumaça. O azul do vértice guarda o raio (/0.25, ver nevoa_corpo.gd):
    a distância dele ao meio da carne em volta, que nos braços é fina e no tronco, grossa."""
    import numpy as np
    from scipy.spatial import cKDTree
    mole = np.nonzero(fumo)[0]
    pts = co[mole]
    meio = np.array([pts[v].mean(axis=0) for v in cKDTree(pts).query_ball_point(pts, viz)])
    grosso = np.linalg.norm(pts - meio, axis=1)
    longe = np.full(len(pts), 9.0)
    b = np.zeros(len(co), np.float32)
    quem = int(np.argmin(pts[:, 2]))
    for _ in range(quantos):
        perto = grosso[np.linalg.norm(pts - pts[quem], axis=1) < 0.05].mean()
        b[mole[quem]] = min(1.0, (perto * 1.25 + folga) / 0.25)
        longe = np.minimum(longe, np.linalg.norm(pts - pts[quem], axis=1))
        quem = int(longe.argmax())
    print("TUFOS", quantos, "raio %.3f a %.3f" % (0.25 * b[b > 0].min(), 0.25 * b.max()))
    return b


def exportar_cor(arm, m, caminho):
    soldar_pesos(m)
    bpy.ops.object.select_all(action='DESELECT')
    arm.select_set(True)
    m.select_set(True)
    bpy.context.view_layer.objects.active = arm
    bpy.ops.export_scene.gltf(
        filepath=caminho, export_format='GLB', use_selection=True, export_animations=True, export_animation_mode='NLA_TRACKS',
        export_force_sampling=True, export_frame_step=1, export_optimize_animation_size=True, export_skins=True, export_all_influences=False,
        export_def_bones=True, export_yup=True, export_apply=False, export_image_format='AUTO', export_vertex_color='ACTIVE')


def construir_noite(nome, origem, destino):
    d = NOITE[nome]
    m = importar(os.path.join(origem, nome + ".glb"))
    fumo = separar_fumaca(m)
    arm = d["rig"](m, None)
    info = pesar_volume(m, arm, d.get("voxel", 0.01), prende=d.get("prende"))
    pesar_soltos(m)
    if "pesos" in d:
        for v, f in zip(m.data.vertices, fumo):
            v.select = bool(f)
        d["pesos"](m, arm)
    soldar_pesos(m)
    if "fumaca" in d:
        mascarar(m, fumo, *d["fumaca"])
    _junto.clear()
    _junto.update(d.get("junto", {}))
    d["anim"](arm)
    (exportar_cor if "fumaca" in d else exportar)(arm, m, os.path.join(destino, nome + ".glb"))
    print("NOITE", nome, "ossos", len(arm.data.bones), "acoes", [t.name for t in arm.animation_data.nla_tracks], info)


if __name__ == "__main__":
    for _n in sys.argv[3:] or list(NOITE):
        construir_noite(_n if _n.startswith("ini_") else "ini_" + _n, sys.argv[1], sys.argv[2])
