# Esqueletos e animações da Ordem do Pavio Apagado (tools/separar_ordem.py): Sabotador, Abafador, Portador de Cinza
# e a Irmã Calada. Todos vêm de braços abertos; `REPOUSO` baixa os braços (a mão do objeto fica com o cotovelo
# dobrado) e isso vira o descanso do esqueleto. O objeto da mão segue só o osso "mao_e" (a direita deles); o turíbulo
# tem dois ossos de corrente, que ficam sempre na vertical e balançam com uma mola.
#
# Rodar sem abrir o Blender (pip install bpy):
#   python3 tools/blender/ordem_pavio.py <pasta com os ord_*.glb sem esqueleto> assets/modelos/tripo [nomes...]
import os
import sys

_aqui = os.path.dirname(os.path.abspath(__file__))
_eh_principal, __name__ = __name__ == "__main__", "ordem_pavio"
for _f in ("rig_lib.py", "rig_criaturas.py", "anim_criaturas.py", "anim_fluida.py", "kit_criaturas.py"):
    exec(open(os.path.join(_aqui, _f), encoding="utf-8").read(), globals())
if _eh_principal:
    __name__ = "__main__"

MEDIDAS = {
    "ord_irma_calada": dict(quadril_z=0.41, peito_z=0.52, pescoco_z=0.67, topo_z=0.98, perna_x=0.045, joelho_x=0.05, joelho_z=0.22,
                            tornozelo_z=0.055, pe_x=0.055, ombro=(0.075, 0.645), cotovelo=(0.19, 0.645), pulso=(0.285, 0.643), mao=(0.35, 0.643)),
    "ord_sabotador": dict(quadril_z=0.5, peito_z=0.62, pescoco_z=0.81, topo_z=0.99, perna_x=0.07, joelho_x=0.155, joelho_z=0.26,
                          tornozelo_z=0.06, pe_x=0.22, ombro=(0.115, 0.785), cotovelo=(0.255, 0.79), pulso=(0.375, 0.76), mao=(0.475, 0.745)),
    "ord_abafador": dict(quadril_z=0.42, peito_z=0.57, pescoco_z=0.73, topo_z=0.93, perna_x=0.1, joelho_x=0.155, joelho_z=0.22,
                         tornozelo_z=0.06, pe_x=0.2, ombro=(0.17, 0.72), cotovelo=(0.29, 0.65), pulso=(0.375, 0.59), mao=(0.43, 0.52)),
    "ord_portador_cinza": dict(quadril_z=0.44, peito_z=0.6, pescoco_z=0.78, topo_z=0.98, perna_x=0.06, joelho_x=0.085, joelho_z=0.23,
                               tornozelo_z=0.055, pe_x=0.11, ombro=(0.11, 0.75), cotovelo=(0.24, 0.73), pulso=(0.37, 0.71), mao=(0.46, 0.7)),
}
# quanto baixar cada braço (rad; d, e), dobrar o cotovelo (d, e) e fechar as pernas
REPOUSO = {
    "ord_irma_calada": ((1.25, 1.2), (0.25, 1.35), 0.0),
    "ord_sabotador": ((1.2, 1.2), (0.25, 0.5), 0.2),
    "ord_abafador": ((0.45, 0.45), (0.3, 0.3), 0.05),
    "ord_portador_cinza": ((1.2, 1.0), (0.5, 1.2), 0.0),
}
VOXEL_ORDEM = {}  # quando o peso por calor falha com 0.007, outro tamanho costuma passar


# ---------------------------------------------------------------- golpes e gestos
def golpe_varrida(t):
    """Irmã Calada: o apagador deita e varre de um lado ao outro na altura da cintura."""
    P = Pose()
    prep = curva(t, [(0, 0), (0.36, 1), (GOLPE - 0.07, 1.08), (GOLPE + 0.02, 0), (1, 0)])
    vai = curva(t, [(0, 0), (GOLPE - 0.07, 0), (GOLPE + 0.06, 1), (0.8, 0.9), (1, 0)])
    tronco(P, frente=0.05 * prep + 0.22 * vai, giro=-0.95 * prep + 0.85 * vai, cabeca=0.05 * vai)
    P.gira("cabeca", Z, 0.55 * prep - 0.4 * vai)
    P.gira("quadril", Z, -0.25 * prep + 0.3 * vai)
    P.gira("braco_e_a", X, -0.25 * prep - 0.55 * vai)
    P.gira("braco_e_a", Y, 0.85 * prep + 0.35 * vai)
    P.gira("braco_e_b", X, 0.55 * prep + 0.85 * vai)
    P.gira("mao_e", X, 0.65 * prep + 0.75 * vai)
    braco(P, "d", 1, frente=0.5 * prep - 0.55 * vai, abre=0.25 * prep + 0.65 * vai, cotovelo=0.7 * prep + 0.2 * vai)
    for l, sg in LADOS:
        perna(P, l, joelho=0.12 + 0.16 * vai, coxa=0.12 * vai, sg=sg)
    return P


def cala(t):
    """Dedo nos lábios e o pé do apagador batido no chão: quem estiver nos círculos perde a voz."""
    P = Pose()
    k = curva(t, [(0, 0), (0.28, 1), (0.78, 1), (1, 0)])
    bate = curva(t, [(0, 0), (0.3, 1), (0.48, 1.05), (0.56, -0.25), (0.7, 0), (1, 0)])
    braco(P, "d", 1, frente=1.15 * k, cotovelo=1.85 * k, abre=-0.12 * k, gira=-0.45 * k)
    P.gira("braco_d_b", Y, -0.5 * k)
    P.gira("braco_e_a", X, -0.55 * bate)
    P.gira("braco_e_a", Y, 0.18 * k)
    P.gira("mao_e", X, 0.55 * bate)
    tronco(P, frente=-0.08 * k + 0.1 * pulso(t, 0.58, 0.12), cabeca=0.12 * k)
    P.move("quadril", (0, 0, -0.02 * pulso(t, 0.58, 0.14)))
    return P


def some(t):
    """Encolhe em volta do apagador antes de virar fumaça."""
    P = Pose()
    k = curva(t, [(0, 0), (0.45, 1), (0.6, 1), (1, 0)])
    tronco(P, frente=0.5 * k, giro=0.5 * k, cabeca=0.35 * k)
    braco(P, "d", 1, frente=0.9 * k, cotovelo=1.3 * k, gira=-0.6 * k)
    P.gira("braco_e_a", X, -0.35 * k)
    P.move("quadril", (0, 0, -0.09 * k))
    return P


def ajoelhada(t, chega=1.0):
    P = Pose()
    k = chega
    tronco(P, frente=0.14 * k + 0.02 * onda(t, 2), cabeca=0.06 * k)
    # os dois joelhos no chão, as canelas para trás; o apagador descansa no ombro com o pé dele à frente
    P.move("quadril", (0, 0.0, -0.19 * k))
    for l, sg in LADOS:
        perna(P, l, coxa=0.1 * k, joelho=1.55 * k, sg=sg)
    P.gira("mao_e", X, -0.85 * k)
    return P


def ajoelhar(t):
    k = curva(t, [(0, 0), (0.18, -0.06), (0.7, 1.05), (0.82, 0.98), (1, 1)])
    P = ajoelhada(0.0, k)
    P.gira("cabeca", X, 0.5 * pulso(t, 0.75, 0.25))
    return P


def sinais(t):
    """De joelhos, fala com a mão livre: aponta o sino, fecha o punho no peito, abre a palma para baixo."""
    P = ajoelhada(t)
    aponta = pulso(t, 0.16, 0.15)
    peito = pulso(t, 0.42, 0.16)
    palma = pulso(t, 0.72, 0.2)
    braco(P, "d", 1, frente=1.35 * aponta + 0.75 * peito + 1.05 * palma, cotovelo=0.15 * aponta + 1.75 * peito + 0.45 * palma,
          abre=0.35 * aponta + 0.2 * palma, gira=-0.6 * peito)
    P.gira("braco_d_b", Y, -0.5 * peito)
    P.gira("mao_d", X, 0.9 * palma)
    P.gira("cabeca", Z, 0.4 * aponta - 0.1 * peito)
    P.gira("cabeca", X, 0.22 * peito - 0.1 * palma)
    return P


def trabalhar(t):
    """Sabotador na tranca do portão: agachado, a alavanca entra e força duas vezes por ciclo."""
    P = Pose()
    f = onda(t, 2)
    forca = max(0.0, f)
    tronco(P, frente=0.38 + 0.12 * f, giro=0.1 * onda(t, 1), cabeca=-0.12)
    P.gira("cabeca", Z, 0.5 * pulso(t, 0.88, 0.1))  # espia para trás
    P.move("quadril", (0, -0.02 * f, -0.085 - 0.015 * forca))
    braco(P, "e", -1, frente=0.72 + 0.2 * f, cotovelo=0.1 - 0.3 * f, abre=-0.12)
    braco(P, "d", 1, frente=0.75 + 0.12 * f, cotovelo=0.6 - 0.15 * f, abre=-0.1, gira=-0.3)
    P.gira("mao_e", X, 0.7 + 0.45 * f)
    return P


def escalar(t):
    """Muro acima: mão e pé contrários."""
    P = Pose()
    tronco(P, frente=0.05, lado=0.08 * onda(t), giro=0.14 * onda(t))
    for l, sg in LADOS:
        k = 0.5 + 0.5 * onda(t, 1, 0.25 * sg)
        braco(P, l, sg, frente=1.7 + 0.95 * k, cotovelo=0.9 * (1 - k) - (0.4 if l == "e" else 0.0), abre=0.15)
        perna(P, l, coxa=0.35 + 0.85 * (1 - k), joelho=0.6 + 0.9 * (1 - k), pe=-0.35, sg=sg, abre=0.2)
    return P


def abafar(t):
    """Abafador: abre os braços no alto e aperta o ar para baixo com as duas mãos, devagar."""
    P = Pose()
    sobe = curva(t, [(0, 0), (0.35, 1), (0.48, 1.04), (0.72, 0), (1, 0)])
    aperta = curva(t, [(0, 0), (0.48, 0), (0.72, 1), (0.86, 0.95), (1, 0)])
    for l, sg in LADOS:
        braco(P, l, sg, frente=1.5 * sobe + 0.95 * aperta, abre=1.0 * sobe + 0.12 * aperta, cotovelo=0.45 * sobe + 0.15 * aperta)
        P.gira(f"mao_{l}", X, 0.5 * aperta - 0.4 * sobe)
    tronco(P, frente=-0.2 * sobe + 0.3 * aperta, cabeca=-0.12 * sobe + 0.2 * aperta)
    P.move("quadril", (0, 0, -0.05 * aperta))
    return P


def lancar_cinza(t):
    """Portador: o turíbulo passa por cima do ombro e solta a cinza à frente."""
    P = Pose()
    prep = curva(t, [(0, 0), (0.4, 1), (GOLPE - 0.06, 1.05), (GOLPE + 0.03, 0), (1, 0)])
    vai = curva(t, [(0, 0), (GOLPE - 0.06, 0), (GOLPE + 0.05, 1), (0.8, 0.85), (1, 0)])
    braco(P, "e", -1, frente=1.75 * prep + 0.95 * vai, abre=0.45 * prep, cotovelo=0.2 * prep - 1.0 * vai)
    braco(P, "d", 1, frente=0.45 * prep - 0.2 * vai, abre=0.25 * vai, cotovelo=0.4 * prep)
    tronco(P, frente=-0.12 * prep + 0.32 * vai, giro=-0.35 * prep + 0.35 * vai)
    return P


def bencao(t):
    """Portador: ergue o turíbulo com o braço esticado e o corpo gira de leve; a mão livre espalha a cinza."""
    P = Pose()
    k = curva(t, [(0, 0), (0.3, 1), (0.75, 1), (1, 0)])
    braco(P, "e", -1, frente=1.5 * k, abre=0.35 * k, cotovelo=-0.75 * k, gira=0.4 * k * onda(t, 2))
    braco(P, "d", 1, frente=0.7 * k, abre=0.75 * k + 0.2 * k * onda(t, 2, 0.2), cotovelo=0.1 * k)
    tronco(P, frente=-0.12 * k, giro=0.18 * k * onda(t, 2), cabeca=-0.2 * k)
    return P


# ---------------------------------------------------------------- quem é quem
# golpe, peso, curvado, balanço dos braços, andar e correr (quadros, no chão, meio passo, altura do pé)
JEITO = {
    "ord_irma_calada": (golpe_varrida, 0.25, 0.03, 0.12, (30, 0.62, 0.085, 0.03), (19, 0.42, 0.13, 0.06)),
    "ord_sabotador": (golpe_soco("e"), 0.15, 0.24, 0.3, (20, 0.6, 0.125, 0.06), (15, 0.38, 0.19, 0.1)),
    "ord_abafador": (golpe_marreta, 0.9, 0.1, 0.22, (28, 0.62, 0.1, 0.045), None),
    "ord_portador_cinza": (lancar_cinza, 0.35, 0.16, 0.1, (28, 0.62, 0.085, 0.035), (20, 0.46, 0.12, 0.06)),
}
ESPECIAIS = {
    "ord_irma_calada": {"cala": (48, cala), "some": (24, some)},
    "ord_sabotador": {},
    "ord_abafador": {"abafar": (54, abafar)},
    "ord_portador_cinza": {"bencao": (54, bencao)},
}

_amostrar = amostrar_fluido


def amostrar_fluido(arm, nome, quadros, fn, laco=True, pernas=None, pes=None, molas=(), esq=None, **k):
    """Com turíbulo: a corrente aponta para o chão em qualquer pose do braço e a mola dá o balanço."""
    esq = esq or Esqueleto(arm)
    if "turib_a" in esq.pai:
        def reta(po, t):
            M = esq.fk(po)
            esq.gira_mundo(po, M, "turib_a", esq.rep["turib_a"].to_quaternion() @ M["turib_a"].to_quaternion().inverted())
        k["antes"] = reta
        molas = list(molas) + [Mola(["turib_a", "turib_b"], 1.25, 0.16)]
    return _amostrar(arm, nome, quadros, fn, laco, pernas, pes, molas, esq, **k)


def repousar(nome, m, arm):
    """Baixa os braços, fecha as pernas e leva os pés de volta ao chão."""
    desce, dobra, junta = REPOUSO[nome]
    esq = Esqueleto(arm)
    P = Pose()
    for (l, sg), a, c in zip((("d", 1), ("e", -1)), desce, dobra):
        P.gira(f"braco_{l}_a", Y, sg * a)
        P.gira(f"braco_{l}_b", Y, 0.0)
        P.gira(f"perna_{l}_a", Y, sg * junta)
        P.gira(f"pe_{l}", Y, -sg * junta)
    po = esq.pose(P)
    M = esq.fk(po)
    for l, c in zip("de", dobra):  # o cotovelo dobra para a frente do corpo, com o braço já baixo
        esq.gira_mundo(po, M, f"braco_{l}_b", Quaternion(X, -c))
    M = esq.fk(po)
    if "turib_a" in esq.pai:
        esq.gira_mundo(po, M, "turib_a", esq.rep["turib_a"].to_quaternion() @ M["turib_a"].to_quaternion().inverted())
        M = esq.fk(po)
    po["raiz"][1] = l_arm(arm.pose.bones["raiz"], Vector((0, 0, -float(Pele(arm, esq).alturas(M).min()))))
    gravar_repouso(m, arm, po)


def construir_ordem(nome, origem, destino):
    m = importar(os.path.join(origem, nome + ".glb"))
    # o objeto da mão sai da malha enquanto o corpo ganha esqueleto e pesos
    obj = None
    if len(m.data.materials) > 1:
        bpy.ops.object.select_all(action='DESELECT')
        m.select_set(True)
        bpy.context.view_layer.objects.active = m
        bpy.ops.object.mode_set(mode='EDIT')
        bpy.ops.mesh.separate(type='MATERIAL')
        bpy.ops.object.mode_set(mode='OBJECT')
        obj = next(o for o in bpy.context.selected_objects if o is not m)
        if m.data.materials[0].name.startswith("objeto"):
            m, obj = obj, m
    extras = []
    if nome == "ord_portador_cinza":
        zs = [v.co.z for v in obj.data.vertices]
        c = sum((v.co for v in obj.data.vertices), Vector()) / len(obj.data.vertices)
        topo, fundo = max(zs), min(zs)
        extras += cadeia("turib", [Vector((c.x, c.y, topo)), Vector((c.x, c.y, (topo + fundo) / 2)), Vector((c.x, c.y, fundo))], "mao_e")
        for e in extras:
            e["deforma"] = False
    arm = rig_bipede(m, MEDIDAS[nome], extras)
    info = pesar(m, arm, Grafo(m, voxel=VOXEL_ORDEM.get(nome, 0.007)))
    pesar_soltos(m)
    if obj is not None:
        if extras:
            a, b = (obj.vertex_groups.new(name=n) for n in ("turib_a", "turib_b"))
            for v in obj.data.vertices:
                (a if v.co.z > (topo + fundo) / 2 else b).add([v.index], 1.0, 'REPLACE')
        else:
            obj.vertex_groups.new(name="mao_e").add([v.index for v in obj.data.vertices], 1.0, 'REPLACE')
        bpy.ops.object.select_all(action='DESELECT')
        obj.select_set(True)
        m.select_set(True)
        bpy.context.view_layer.objects.active = m
        bpy.ops.object.join()
        # as duas partes usam a mesma textura: uma superfície só
        m.data.polygons.foreach_set("material_index", [0] * len(m.data.polygons))
        while len(m.data.materials) > 1:
            m.data.materials.pop(index=1)
        for b in arm.data.bones:
            if b.name.startswith("turib"):
                b.use_deform = True
    soldar_pesos(m)
    repousar(nome, m, arm)
    golpe, peso, curvado, bal, andar, correr = JEITO[nome]
    molas = [Mola(["cabeca"], 3.2, 0.5, 0.4)]
    if nome != "ord_irma_calada":
        molas.append(Mola(["mao_d"], 3.0, 0.45, 0.8))
    anim_dois_fluida(nome, andar, correr, golpe, peso, curvado, bal, molas=molas, especiais=ESPECIAIS[nome], tomba=1 if nome == "ord_abafador" else -1)(arm)
    esq = Esqueleto(arm)
    pn = pernas_dois(esq, Pele(arm, esq))
    if nome == "ord_irma_calada":
        def joelho(k):
            return {l: Vector((0, 0.17 * k, 0.045 * k)) for l in "de"}, {l: 1.35 * k for l in "de"}
        amostrar_fluido(arm, "ajoelhar", 48, ajoelhar, False, pn, lambda t: joelho(curva(t, [(0, 0), (0.2, 0), (0.6, 1), (1, 1)])), molas, esq)
        amostrar_fluido(arm, "sinais", 150, sinais, True, pn, lambda t: joelho(1.0), molas, esq)
    elif nome == "ord_sabotador":
        amostrar_fluido(arm, "trabalhar", 60, trabalhar, True, pn, lambda t: ({"d": Vector((0, 0.06, 0)), "e": Vector((0, -0.05, 0))}, {}), molas, esq)
        amostrar_fluido(arm, "escalar", 28, escalar, True, None, None, molas, esq)
    exportar(arm, m, os.path.join(destino, nome + ".glb"))
    print("ORDEM", nome, "ossos", len(arm.data.bones), "acoes", [t.name for t in arm.animation_data.nla_tracks], info)


if _eh_principal:
    for _n in sys.argv[3:] or MEDIDAS:
        construir_ordem(_n if _n.startswith("ord_") else "ord_" + _n, sys.argv[1], sys.argv[2])
