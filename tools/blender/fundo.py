# Os inimigos das Fendas Profundas (tools/separar_fundo.py): esqueleto, pesos e clipes, com as ferramentas de noite.py e
# padrao.py.
#
#   python3 tools/blender/fundo.py <pasta com os fun_*.glb separados> assets/modelos/tripo [nomes...]
#
# As linhas PASSO vão para "marcha" em scripts/inimigo_tripo.gd. Lado "d" é x > 0, o bicho olha para -Y.
import os
import sys
import tempfile

_aqui = os.path.dirname(os.path.abspath(__file__))
_meu, __name__ = __name__, "fundo"
exec(open(os.path.join(_aqui, "padrao.py"), encoding="utf-8").read(), globals())
__name__ = _meu

# nome -> como em NOITE, mais "giro" (graus, para a frente ficar em -Y) e "centro": o meio do corpo no arquivo separado, que vem para a origem (a arma ou a corrente
# de um lado só deixava o corpo fora do eixo em que ele gira)
FUNDO = {}


def rigido(m, regra):
    """Metal e osso: os vértices que a regra escolhe são de um osso só."""
    for v in m.data.vertices:
        o = regra(v.co)
        if o:
            for g in list(v.groups):
                m.vertex_groups[g.group].remove([v.index])
            m.vertex_groups[o].add([v.index], 1.0, 'REPLACE')


def azular(m):
    """A carne cinza-arroxeada vira azul-tinta e o metal pardo vira bronze esverdeado: roxo é a cor da névoa lá de cima."""
    import numpy as np
    for n in m.data.materials[0].node_tree.nodes:
        if n.type != "TEX_IMAGE" or n.image.colorspace_settings.name == "Non-Color":
            continue
        p = np.empty(len(n.image.pixels), "f4")
        n.image.pixels.foreach_get(p)
        p = p.reshape(-1, 4)
        r, g, b = p[:, 0], p[:, 1], p[:, 2]
        luz = p[:, :3].mean(1) + 1e-4
        escuro = np.clip((0.5 - luz) / 0.12, 0, 1)  # o osso claro fica como está
        frio = np.clip((b - g) / luz / 0.05 + 0.5, 0, 1) * escuro
        verde = np.clip((g - b) / luz / 0.12 - 0.2, 0, 1) * escuro
        for i, (f, v) in enumerate(((0.91, 1.0), (1.03, 1.04), (1.06, 0.93))):
            p[:, i] *= (1 + (f - 1) * frio) * (1 + (v - 1) * verde)
        nova = bpy.data.images.new("cor_azulada", *n.image.size)
        nova.pixels.foreach_set(np.clip(p, 0, 1).ravel())
        nova.filepath_raw = os.path.join(tempfile.mkdtemp(), "cor.jpg")  # em JPEG, como veio: é o que suavizar_detalhe.py troca
        nova.file_format = "JPEG"
        nova.save(quality=94)
        n.image = bpy.data.images.load(nova.filepath_raw)


# ================================================================ Sineiro Afundado
def golpe_badalada(t):
    """Ergue o badalo por trás do ombro, com o corpo torcido, e desce em arco no chão, como quem toca um sino."""
    P = Pose()
    prep = curva(t, [(0, 0), (0.1, -0.12), (0.38, 1), (0.48, 1.07), (GOLPE + 0.03, 0), (1, 0)])
    vai = curva(t, [(0.46, 0), (GOLPE + 0.03, 1.05), (0.66, 1), (0.8, 0.92), (1, 0)])
    tronco(P, frente=-0.22 * prep + 0.5 * vai, giro=0.6 * prep - 0.45 * vai, lado=-0.08 * prep, cabeca=0.1 * prep - 0.2 * vai)
    P.gira("cabeca", Z, -0.4 * prep + 0.2 * vai)
    P.gira("quadril", Z, 0.18 * prep - 0.2 * vai)
    braco(P, "e", -1, frente=2.35 * prep + 0.95 * vai, abre=0.45 * prep - 0.2 * vai, cotovelo=1.0 * prep + 0.05 * vai)
    braco(P, "d", 1, frente=0.7 * prep - 0.4 * vai, abre=0.25 * prep + 0.35 * vai, cotovelo=0.6 * prep + 0.3 * vai)
    for l, sg in LADOS:
        perna(P, l, joelho=0.12 + 0.25 * vai, coxa=0.12 * vai, sg=sg)
    P.move("quadril", (0, 0, -0.03 * prep - 0.05 * vai))
    return P


def junto_sineiro(P, t, acao):
    solta_bracos(P, t, acao)
    if acao == "morrer":  # o badalo tomba deitado ao lado da perna, em vez de apontar para o alto
        k = curva(t, [(0.3, 0), (0.62, 1), (1, 1)])
        P.gira("mao_e", X, 0.6 * k)
        braco(P, "e", -1, frente=-0.35 * k, abre=0.1 * k, cotovelo=-0.25 * k)


FUNDO["fun_sineiro"] = dict(
    tinta=azular,
    centro=(0.075, 0.12),
    rig=rig_dois([(0, 0.02, 0.47), (0, 0.02, 0.55), (0, 0.01, 0.67), (0, -0.01, 0.84), (0, -0.08, 0.99)],
                 [(0.065, 0.02, 0.47), (0.14, -0.035, 0.3), (0.175, 0.05, 0.1), (0.195, -0.07, 0.015)],
                 {"d": [(0.15, 0, 0.78), (0.21, 0.015, 0.6), (0.225, -0.015, 0.48), (0.225, -0.03, 0.4)],
                  "e": [(-0.15, 0, 0.78), (-0.215, 0.02, 0.59), (-0.235, 0.01, 0.48), (-0.245, -0.03, 0.42)]},
                 [osso("badalo", (-0.25, -0.05, 0.4), (-0.325, -0.28, 0.17), "mao_e"),
                  osso("saia_t", (0, 0.08, 0.5), (-0.01, 0.11, 0.28), "quadril"), osso("saia_f", (0, -0.05, 0.5), (0, -0.06, 0.3), "quadril")]),
    junto=dict(pose=junto_sineiro),
    pesos=lambda m, arm: rigido(m, lambda c: "badalo" if c.x < -0.165 and c.y < -0.05 and 0.09 < c.z < 0.42 else None),
    anim=anim_dois_fluida("fun_sineiro", (24, 0.62, 0.1, 0.05), (17, 0.42, 0.15, 0.08), golpe_badalada, 0.5, 0.06, 0.24,
                          molas=[Mola(["cabeca"], 2.8, 0.42, 0.7), Mola(["mao_d"], 3.2, 0.42, 0.8), Mola(["badalo"], 3.0, 0.4, 0.35), Mola(["saia_t"], 2.0, 0.3, 0.9), Mola(["saia_f"], 2.2, 0.35, 0.7)]))


# ================================================================ Arrasta-Corrente
# Lacraia de placas de osso com uma corrente de sino por rabo e um gancho na ponta: é com ele que puxa.
MEMBROS["fun_arrasta"] = dict(z=0.2, patas=0.07, pes={
    "d": [((0.07, -0.27, 0.15), (0.265, -0.335)), ((0.085, -0.17, 0.15), (0.295, -0.205)), ((0.085, -0.05, 0.15), (0.3, -0.06)), ((0.08, 0.08, 0.15), (0.28, 0.1)), ((0.05, 0.2, 0.16), (0.24, 0.25))],
    "e": [((-0.07, -0.28, 0.15), (-0.26, -0.365)), ((-0.085, -0.18, 0.15), (-0.28, -0.22)), ((-0.085, -0.06, 0.15), (-0.3, -0.07)), ((-0.08, 0.08, 0.15), (-0.28, 0.09)), ((-0.05, 0.2, 0.16), (-0.23, 0.25))]},
    outros={"pinca_d": (0.06, [(0.09, -0.4, 0.17), (0.18, -0.41, 0.13), (0.15, -0.47, 0.03)]),
            "pinca_e": (0.06, [(-0.09, -0.4, 0.17), (-0.145, -0.44, 0.13), (-0.11, -0.49, 0.03)]),
            "cauda": (0.1, [(0, 0.24, 0.2), (0, 0.38, 0.235), (0, 0.46, 0.34), (-0.01, 0.475, 0.47), (-0.01, 0.4, 0.59), (-0.03, 0.27, 0.62), (-0.03, 0.21, 0.5), (0, 0.2, 0.38)])})


def extras_arrasta(P, t, prep, vai, acao):
    n = {"parado": 2}.get(acao, 1)
    for l, sg in LADOS:
        estala = pulso(t, 0.3 if sg > 0 else 0.36, 0.035) + pulso(t, 0.8, 0.035) if acao == "parado" else 0.0
        P.gira(f"pinca_{l}_a", X, -0.06 * onda(t, n, 0.25 * sg) - 0.35 * prep)
        P.gira(f"pinca_{l}_a", Z, sg * (0.25 * prep - 0.15 * vai + 0.2 * estala))
    # a corrente recua enrolada, se estica por cima do corpo e o gancho desce lá na frente
    recua = (-0.3, -0.2, -0.12, 0.1, 0.18, 0.12, 0.1)
    lanca = (0.98, 0.36, 0.09, -0.37, -0.69, -1.26, 0.1)
    for i, s_ in enumerate("abcdefg"):
        P.gira(f"cauda_{s_}", X, 0.05 * onda(t, n, -0.1 * i) + recua[i] * prep + lanca[i] * vai)
        P.gira(f"cauda_{s_}", Y, 0.05 * onda(t, 1, -0.09 * i))
    if acao == "morrer":  # a corrente perde a força e cai para o lado
        k = curva(t, [(0, 0), (0.15, 0), (0.7, 1.04), (1, 1)])
        P.gira("cauda_b", Y, 0.95 * k)


FUNDO["fun_arrasta"] = dict(
    giro=90, membros=MEMBROS["fun_arrasta"], rig=rig_membros("fun_arrasta"),
    pesos=lambda m, arm: rigido(m, lambda c: "cauda_g" if 0.05 < c.y < 0.3 and 0.33 < c.z < 0.475 and abs(c.x) < 0.09 else None),
    anim=anim_volta_fluida("fun_arrasta", (18, 0.6, 0.06, 0.04), (11, 0.5, 0.085, 0.045), extras_arrasta, False,
                           [Mola([f"cauda_{x}" for x in "bcdefg"], 5.0, 0.6, 0.12), Mola(["pinca_d_b", "pinca_e_b"], 4.0, 0.5, 0.8)],
                           n=5, vira=0.12, baixa=0.005, chao={"cauda_a": 0.0}))


# ================================================================ Isca-Pálida
# No escuro só se vê a luz, que parece um orbe: parada, ela balança a isca devagar e deixa a boca quase fechada.
def golpe_bote(t):
    """Recolhe-se com os braços abertos e a isca no alto; salta de boca escancarada e fecha as garras no que pegou."""
    P = Pose()
    prep = curva(t, [(0, 0), (0.36, 1), (0.48, 1.06), (GOLPE + 0.02, 0), (1, 0)])
    vai = curva(t, [(0.45, 0), (GOLPE + 0.02, 1.04), (0.7, 0.95), (1, 0)])
    tronco(P, frente=-0.35 * prep + 0.38 * vai, giro=-0.12 * prep + 0.1 * vai, cabeca=0.1 * prep - 0.3 * vai)
    for l, sg in LADOS:
        braco(P, l, sg, frente=0.9 * prep + 1.35 * vai, abre=0.75 * prep - 0.3 * vai, cotovelo=0.9 * prep + 0.35 * vai)
        P.gira(f"mao_{l}", X, 0.4 * prep - 0.5 * vai)
        perna(P, l, joelho=0.2 * prep, coxa=0.12 * prep, sg=sg)
    P.move("quadril", (0, 0.05 * prep - 0.09 * vai, -0.05 * prep))
    return P


def junto_isca(P, t, acao):
    boca, isca = {"parado": (-0.32 + 0.06 * onda(t, 3), 0.0), "andar": (-0.25, 0.0), "correr": (-0.05 + 0.08 * onda(t, 2), -0.12)}.get(acao, (-0.15, 0.0))
    if acao == "atacar":
        boca = -0.3 + curva(t, [(0, 0), (0.36, 0.55), (0.5, 0.75), (GOLPE + 0.04, -0.12), (0.7, -0.05), (1, 0)])
        isca = -0.6 * pulso(t, 0.46, 0.3)  # tira a isca da frente da boca
    elif acao == "dano":
        boca = -0.3 + 0.4 * pulso(t, 0.25, 0.3)
    elif acao == "morrer":
        boca = -0.3 + 0.3 * suave(t / 0.4)
        k = curva(t, [(0.25, 0), (0.6, 1), (1, 1)])  # de bruços: o queixo no chão, a isca caída adiante e as pernas estendidas
        isca = -0.9 * k
        P.gira("quadril", X, -0.5 * k).gira("cabeca", X, -0.75 * k)
        for l, sg in LADOS:
            perna(P, l, coxa=-0.85 * k, joelho=-0.1 * k, sg=sg)
            braco(P, l, sg, frente=-0.45 * k, abre=0.35 * k, cotovelo=-0.35 * k)
    P.gira("queixo", X, boca)
    n = 2 if acao == "parado" else 1
    for i, s_ in enumerate("abc"):
        P.gira(f"isca_{s_}", X, isca * (0.5, 0.35, 0.3)[i] + 0.05 * onda(t, n, -0.15 * i))
        P.gira(f"isca_{s_}", Y, 0.09 * onda(t, 1, -0.12 * i) * (acao != "morrer"))
    P.gira("barbatana", X, -0.12 * onda(t, n, 0.1) - (0.35 * pulso(t, 0.45, 0.25) if acao == "atacar" else 0.0))


FUNDO["fun_isca"] = dict(
    centro=(0, 0.14), voxel=0.008,
    rig=rig_dois([(0, 0.07, 0.52), (0, 0.065, 0.6), (0, 0.03, 0.71), (0, -0.13, 0.76), (0, -0.36, 0.79)],
                 [(0.07, 0.03, 0.51), (0.115, -0.12, 0.38), (0.135, 0.05, 0.14), (0.19, -0.07, 0.015)],
                 {"d": [(0.16, -0.01, 0.84), (0.265, 0.01, 0.57), (0.325, -0.035, 0.37), (0.31, -0.05, 0.19)],
                  "e": [(-0.16, -0.03, 0.84), (-0.255, -0.045, 0.57), (-0.325, -0.12, 0.37), (-0.305, -0.13, 0.19)]},
                 [osso("queixo", (0, -0.16, 0.71), (0, -0.33, 0.66), "cabeca"), osso("barbatana", (0, 0.04, 0.84), (0, 0.2, 0.84), "peito")]
                 + cadeia("isca", [Vector(p) for p in ((0, -0.27, 0.9), (-0.01, -0.4, 0.955), (-0.045, -0.475, 0.85), (-0.05, -0.49, 0.67))], "cabeca")),
    junto=dict(pose=junto_isca), pesos=lambda m, arm: rigido(m, lambda c: "isca_c" if c.y < -0.43 and c.z < 0.79 else None),
    anim=anim_dois_fluida("fun_isca", (24, 0.6, 0.11, 0.06), (16, 0.42, 0.16, 0.09), golpe_bote, 0.4, 0.04, 0.26, passo_golpe=0.1, tomba=1,
                          molas=[Mola(["isca_a", "isca_b", "isca_c"], 1.8, 0.3, 0.9), Mola(["mao_d"], 3.0, 0.42, 0.8), Mola(["mao_e"], 3.2, 0.42, 0.8), Mola(["barbatana"], 2.4, 0.35, 0.8)]))


# ================================================================ Porteiro de Bronze
# As duas folhas do portão são peças duras presas nas mãos. "fechar" junta as folhas na frente e fica assim no fim do clipe.
FOLHA = {"d": 0.8, "e": 0.28}  # quanto cada folha gira para ficar de frente


def fecha_portas(P, k, aberto=0.0):
    """k: 0 = braços ao lado, 1 = folhas juntas na frente; aberto: braços para fora, tomando impulso."""
    for l, sg in LADOS:
        braco(P, l, sg, frente=0.62 * k - 0.1 * aberto, abre=-0.42 * k + 0.45 * aberto, cotovelo=0.1 * k)
        P.gira(f"mao_{l}", Y, -sg * 0.42 * k + sg * 0.3 * aberto)
        P.gira(f"mao_{l}", X, 0.72 * k - 0.1 * aberto)
        P.gira(f"clavicula_{l}", Z, -sg * (0.25 * k - 0.3 * aberto))
        P.gira(f"mao_{l}", Z, -sg * ((FOLHA[l] - 0.25) * k - 0.35 * aberto))


def golpe_portao(t):
    """Abre os braços com as folhas para fora e fecha o portão em cima de quem está na frente."""
    P = Pose()
    prep = curva(t, [(0, 0), (0.38, 1), (0.5, 1.06), (GOLPE + 0.03, 0), (1, 0)])
    vai = curva(t, [(0.48, 0), (GOLPE + 0.03, 1.08), (0.64, 0.96), (0.8, 1), (1, 0)])
    fecha_portas(P, vai, prep)
    tronco(P, frente=-0.2 * prep + 0.25 * vai, cabeca=0.05 * prep)
    for l, sg in LADOS:
        perna(P, l, joelho=0.12 + 0.15 * vai, coxa=0.1 * vai, sg=sg)
    return P


def fechar_portao(t):
    P = Pose()
    k = curva(t, [(0, 0), (0.12, -0.08), (0.42, 1.05), (0.55, 1), (1, 1)])
    fecha_portas(P, k)
    tronco(P, frente=0.18 * k)
    P.move("quadril", (0, 0.01 * k, -0.045 * k))
    for l, sg in LADOS:
        perna(P, l, joelho=0.2 * k, coxa=0.12 * k, sg=sg)
    return P


def junto_porteiro(P, t, acao):
    if acao in ("parado", "andar", "correr", "dano"):  # as folhas não esbarram nas pernas
        for l, sg in LADOS:
            braco(P, l, sg, abre=0.06)
    if acao == "morrer":
        k = curva(t, [(0.4, 0), (0.7, 1), (1, 1)])
        for l, sg in LADOS:
            braco(P, l, sg, frente=-0.75 * k, abre=0.3 * k, cotovelo=-0.2 * k)
            P.gira(f"mao_{l}", X, 0.4 * k)  # a ponta das folhas desce até o chão


def folha_do_portao(c):
    if 0.07 < c.z < 0.87:
        if c.x < -0.235 and abs(c.y + 0.08 + 0.29 * (c.x + 0.49)) < 0.034:
            return "porta_e"
        if c.x > 0.285 and abs(c.y + 0.13 - 1.05 * (c.x - 0.29)) < 0.05:
            return "porta_d"


FUNDO["fun_porteiro"] = dict(
    rig=rig_dois([(0, 0.04, 0.42), (0, 0.05, 0.5), (0, 0.04, 0.62), (0, -0.09, 0.71), (0, -0.17, 0.84)],
                 {"d": [(0.1, 0.02, 0.42), (0.195, -0.01, 0.3), (0.235, 0.05, 0.1), (0.28, -0.09, 0.02)],
                  "e": [(-0.1, 0.02, 0.42), (-0.17, 0.0, 0.3), (-0.22, 0.05, 0.1), (-0.27, -0.1, 0.02)]},
                 {"d": [(0.2, 0.01, 0.78), (0.275, 0, 0.61), (0.29, -0.025, 0.46), (0.3, -0.06, 0.37)],
                  "e": [(-0.2, 0.01, 0.78), (-0.265, 0, 0.62), (-0.285, -0.025, 0.46), (-0.3, -0.06, 0.37)]},
                 [osso("costas", (0, 0.03, 0.68), (0, 0.03, 0.94), "peito"), osso("tanga", (0, 0.12, 0.45), (0, 0.17, 0.32), "quadril"),
                  osso("porta_d", (0.31, -0.1, 0.42), (0.31, -0.1, 0.75), "mao_d"), osso("porta_e", (-0.3, -0.13, 0.42), (-0.3, -0.13, 0.75), "mao_e")]),
    prende={"cabeca": 0.03, "porta_d": 0.2, "porta_e": 0.2}, pesos=lambda m, arm: rigido(m, folha_do_portao), junto=dict(pose=junto_porteiro),
    anim=anim_dois_fluida("fun_porteiro", (30, 0.64, 0.1, 0.05), (22, 0.5, 0.14, 0.075), golpe_portao, 1.0, 0.06, 0.12, passo_golpe=0.1,
                          molas=[Mola(["tanga"], 2.0, 0.3, 0.9), Mola(["cabeca"], 3.0, 0.5, 0.5)], especiais={"fechar": (30, fechar_portao)}))


# ================================================================ Cicatriz
# Cão pálido costurado de fora a fora: quando morre, abre na costura e viram dois menores (o jogo usa este mesmo arquivo).
QUATRO["fun_cicatriz"] = dict(corpo=(0.37, 0.37), nuca=(-0.35, 0.36), focinho=(-0.49, 0.2), lim=0.3,
                              rabo=[(0.12, 0.4), (0.22, 0.36), (0.33, 0.34), (0.42, 0.37), (0.49, 0.44)])
TORNOZELO["cicatriz"] = 0.06
MARCHA_QUATRO["cicatriz"] = ("bote", 0.15, 0.5, (18, 0.6, 0.13, 0.06), (12, 0.32, 0.19, 0.1), FASES_GALOPE)
FUNDO["fun_cicatriz"] = dict(rig=rig_kit_quatro("fun_cicatriz"), anim=anim_kit_quatro("fun_cicatriz"), pesos=amaciar(3, 0.25, ("rabo",)))


# ================================================================ Coro do Fundo
# Três caras num manto só, que flutua. Canta para os outros: o clipe "cantar" ergue os braços e abre as caras, em volta.
MANTO_CORO = {"costas": [(0, 0.1, 0.56), (0, 0.105, 0.4), (0, 0.105, 0.24), (0, 0.105, 0.02)],
              "lado_d": [(0.13, 0.08, 0.58), (0.14, 0.085, 0.46), (0.12, 0.09, 0.33)], "lado_e": [(-0.13, 0.08, 0.58), (-0.14, 0.085, 0.46), (-0.12, 0.09, 0.33)],
              "frente": [(0, -0.02, 0.6), (0, 0.0, 0.45), (0, 0.01, 0.27)]}
CARAS = {"cara_m": 0.0, "cara_d": 0.105, "cara_e": -0.105}


def rig_coro(m, g):
    ossos = [RAIZ, osso("coluna", (0, 0.05, 0.52), (0, 0.05, 0.62), "raiz"), osso("peito", (0, 0.05, 0.62), (0, 0.04, 0.8), "coluna"),
             osso("cabeca", (0, 0.03, 0.84), (0, 0.02, 0.99), "peito")]  # o arco de espinhos
    for n, x in CARAS.items():
        ossos.append(osso(n, (x, 0.0, 0.72), (x, -0.06, 0.84), "peito"))
    for n, pts in MANTO_CORO.items():
        ossos += cadeia(n, [Vector(p) for p in pts], "peito" if n == "frente" else "coluna")
    for l, sg in LADOS:
        ossos += [osso(f"clavicula_{l}", (0.05 * sg, 0.05, 0.68), (0.17 * sg, 0.04, 0.65), "peito"),
                  osso(f"braco_{l}_a", (0.17 * sg, 0.04, 0.65), (0.27 * sg, 0.03, 0.595), f"clavicula_{l}"),
                  osso(f"braco_{l}_b", (0.27 * sg, 0.03, 0.595), (0.36 * sg, -0.0, 0.555), f"braco_{l}_a"),
                  osso(f"mao_{l}", (0.36 * sg, 0.0, 0.555), (0.44 * sg, -0.02, 0.56), f"braco_{l}_b"),
                  osso(f"sino_{l}", (0.13 * sg, 0.02, 0.57), (0.13 * sg, 0.02, 0.48), "peito")]
    return criar_armadura(ossos)


def pesos_coro(m, arm):
    """Cada cara é uma máscara dura, e os dois sinos pendurados também."""
    def regra(c):
        if c.y < -0.012 and 0.635 < c.z < 0.865 and abs(c.x) < 0.165:
            return "cara_m" if abs(c.x) < 0.052 else "cara_d" if c.x > 0 else "cara_e"
        if c.z < 0.565 and c.z > 0.47 and 0.105 < abs(c.x) < 0.165 and c.y < 0.055:
            return "sino_d" if c.x > 0 else "sino_e"
    rigido(m, regra)


def anim_coro(arm):
    esq = Esqueleto(arm)

    def erguer(P, l, sg, k, abre=0.0, dobra=0.0, vira=0.0):
        """Os braços vêm abertos em cruz no modelo. k: sobe (+) ou cai (-); abre: fecha para a frente (+)."""
        P.gira(f"braco_{l}_a", Y, -sg * k * 0.65).gira(f"braco_{l}_b", Y, -sg * k * 0.35)
        P.gira(f"braco_{l}_a", Z, -sg * abre).gira(f"braco_{l}_b", Z, -sg * dobra)
        P.gira(f"mao_{l}", Y, -sg * vira)

    def manto(P, t, n=1, sopra=0.0, amp=1.0):
        for nome, pts in MANTO_CORO.items():
            f = {"lado_d": 0.21, "lado_e": -0.21, "frente": 0.4}.get(nome, 0.0)
            for i, s_ in enumerate("abc"[:len(pts) - 1]):
                P.gira(f"{nome}_{s_}", X, sopra * (0.4, 0.4, 0.35)[i] + amp * (0.045 + 0.05 * i) * onda(t, n, -0.17 * i + f))
                P.gira(f"{nome}_{s_}", Y, amp * (0.03 + 0.04 * i) * onda(t, n, 0.3 - 0.17 * i + f))

    def caras(P, t, n, amp, ergue=0.0):
        """As três nunca olham para o mesmo lado ao mesmo tempo."""
        for i, (nome, x) in enumerate(CARAS.items()):
            P.gira(nome, X, 0.1 * amp * onda(t, n, i / 3) - ergue)
            P.gira(nome, Z, 0.16 * amp * onda(t, 1, i / 3 + 0.2) + (0.5 * ergue if x > 0 else -0.5 * ergue if x < 0 else 0.0))
            P.gira(nome, Y, 0.09 * amp * onda(t, 1, i / 3))

    def paira(P, t, n=2, alto=0.02):
        P.move("raiz", (0.016 * onda(t), 0, 0.03 + alto * onda(t, n)))

    def parado(t):
        P = Pose()
        paira(P, t)
        P.gira("coluna", Y, 0.04 * onda(t, 1, 0.2)).gira("peito", Z, 0.08 * onda(t, 1, 0.1)).gira("peito", X, 0.03 * onda(t, 2, 0.3))
        for l, sg in LADOS:
            erguer(P, l, sg, -0.35 + 0.12 * onda(t, 2, 0.2 * sg), abre=0.25 + 0.08 * onda(t, 1, 0.3 * sg), dobra=0.2, vira=0.2 * onda(t, 2, 0.1))
        manto(P, t, 2)
        caras(P, t, 2, 1.0)
        return P

    def desliza(inclina, n):
        def f(t):
            P = Pose()
            paira(P, t, 2, 0.016)
            P.gira("raiz", X, 0.4 * inclina).gira("coluna", Z, 0.08 * onda(t, 1, 0.1)).gira("coluna", Y, 0.05 * onda(t, 1, 0.3))
            P.gira("peito", X, -0.12 * inclina)
            for l, sg in LADOS:
                erguer(P, l, sg, -0.55 - 0.15 * onda(t, 1, 0.25 * sg), abre=-0.3 * inclina + 0.12 * onda(t, 1, 0.25 * sg), dobra=0.15)
            manto(P, t, n, sopra=0.85 * inclina)
            caras(P, t, 1, 0.7)
            return P
        return f

    def atacar(t):
        P = Pose()
        prep = curva(t, [(0, 0), (0.36, 1), (0.48, 1.06), (GOLPE + 0.02, 0), (1, 0)])
        vai = curva(t, [(0.45, 0), (GOLPE + 0.02, 1.05), (0.7, 0.95), (1, 0)])
        P.move("raiz", (0, 0.06 * prep - 0.16 * vai, 0.03 + 0.05 * prep))
        P.gira("coluna", X, -0.22 * prep + 0.3 * vai).gira("peito", X, -0.2 * prep + 0.25 * vai)
        for l, sg in LADOS:
            erguer(P, l, sg, -0.35 + 1.3 * prep + 0.1 * vai, abre=0.25 - 0.4 * prep + 1.05 * vai, dobra=0.2 + 0.35 * vai)
        manto(P, t, 1, sopra=-0.25 * prep + 0.8 * vai)
        caras(P, t, 1, 0.5, ergue=0.25 * prep - 0.2 * vai)
        return P

    def cantar(t):
        # sobe de braços abertos e as três caras se erguem; em volta (o jogo repete enquanto fortalece os outros)
        P = Pose()
        paira(P, t, 2, 0.025)
        P.move("raiz", (0, 0, 0.06))
        P.gira("coluna", X, -0.1).gira("peito", X, -0.12 + 0.05 * onda(t, 2, 0.1))
        for l, sg in LADOS:
            erguer(P, l, sg, 0.75 + 0.14 * onda(t, 2, 0.12 * sg), abre=0.15, dobra=0.1 + 0.1 * onda(t, 2, 0.3), vira=0.35)
        manto(P, t, 2, amp=1.4)
        caras(P, t, 2, 0.9, ergue=0.28)
        return P

    def dano(t):
        P = Pose()
        k = curva(t, [(0, 0), (0.18, 1), (0.5, 0.3), (1, 0)])
        P.move("raiz", (0, 0.08 * k, 0.03 + 0.02 * k))
        P.gira("coluna", X, -0.3 * k).gira("coluna", Z, 0.25 * k)
        for l, sg in LADOS:
            erguer(P, l, sg, -0.35 + 0.7 * k, abre=0.25 - 0.3 * k, dobra=0.2)
        manto(P, t, 1, sopra=-0.5 * k)
        caras(P, 0.0, 1, 1 - k, ergue=0.4 * k)
        return P

    def morrer(t):
        P = Pose()
        arco = curva(t, [(0, 0), (0.2, 1), (0.36, 0.95), (0.55, 0), (1, 0)])
        cai = curva(t, [(0.32, 0), (0.6, 0.94), (0.68, 1), (1, 1)])
        P.move("raiz", (0, 0.04 * arco, 0.03 + 0.07 * arco - 0.5 * cai))
        P.gira("coluna", X, -0.3 * arco + 0.5 * cai).gira("peito", X, -0.2 * arco + 0.55 * cai).gira("peito", Y, 0.1 * cai)
        for l, sg in LADOS:
            erguer(P, l, sg, -0.35 + 1.2 * arco - 0.1 * cai, abre=0.25 + 0.5 * cai, dobra=0.2 + 0.3 * cai)
        manto(P, t, 2, amp=1 - cai)
        caras(P, t, 3, 1 - cai, ergue=0.5 * arco - 0.25 * cai)
        return P

    def deitar(poses):
        panos(esq, poses, [(["costas_a", "costas_b", "costas_c"], (0, 1, 0)), (["lado_d_a", "lado_d_b"], (1, 0.5, 0)), (["lado_e_a", "lado_e_b"], (-1, 0.5, 0)),
                           (["frente_a", "frente_b"], (0, -1, 0)), (["sino_d"], (1, -0.3, 0)), (["sino_e"], (-1, -0.3, 0)),
                           (["braco_d_a", "braco_d_b", "mao_d"], (0.8, -0.6, 0)), (["braco_e_a", "braco_e_b", "mao_e"], (-0.8, -0.6, 0))], 0.02)

    molas = [Mola(["costas_a", "costas_b", "costas_c"], 1.7, 0.3, 1.0)] + [Mola([f"{n}_a", f"{n}_b"], 1.9 + 0.2 * i, 0.32, 0.9) for i, n in enumerate(("lado_d", "lado_e", "frente"))]
    molas += [Mola([f"sino_{l}"], 2.4, 0.15, 1.2) for l in "de"] + [Mola([f"mao_{l}"], 3.0, 0.4, 0.8) for l in "de"]
    for nome, quadros, fn in (("parado", 120, parado), ("andar", 44, desliza(0.45, 2)), ("correr", 28, desliza(0.9, 1)), ("cantar", 72, cantar)):
        amostrar_fluido(arm, nome, quadros, fn, True, molas=molas, esq=esq)
    amostrar_fluido(arm, "atacar", 36, atacar, False, molas=molas, esq=esq)
    amostrar_fluido(arm, "dano", 16, dano, False, molas=molas, esq=esq)
    amostrar_fluido(arm, "morrer", 52, morrer, False, molas=molas, esq=esq, cai=False, fim=deitar)


FUNDO["fun_coro"] = dict(rig=rig_coro, anim=anim_coro, pesos=pesos_coro, voxel=0.008, prende={"cabeca": 0.02})


def construir_fundo(nome, origem, destino):
    d = FUNDO[nome]
    m = importar(os.path.join(origem, nome + ".glb"))
    m.data.transform(Matrix.Rotation(math.radians(d.get("giro", 0)), 4, "Z"))
    cx, cy = d.get("centro", (0, 0))
    m.data.transform(Matrix.Translation((-cx, -cy, 0)))
    if "tinta" in d:
        d["tinta"](m)
    arm = d["rig"](m, None)
    info = pesar_membros(m, arm, d["membros"]) if "membros" in d else pesar_volume(m, arm, d.get("voxel", 0.01), prende=d.get("prende"))
    pesar_soltos(m)
    if "pesos" in d:
        d["pesos"](m, arm)
    soldar_pesos(m)
    if nome in QUATRO:
        apoiar_patas(m, arm)
    _junto.clear()
    _junto.update(d.get("junto", {}))
    d["anim"](arm)
    exportar(arm, m, os.path.join(destino, nome + ".glb"))
    print("FUNDO", nome, "ossos", len(arm.data.bones), "acoes", [t.name for t in arm.animation_data.nla_tracks], info, "limites", limites(m))


if __name__ == "__main__":
    for _n in sys.argv[3:] or list(FUNDO):
        construir_fundo(_n, sys.argv[1], sys.argv[2])
