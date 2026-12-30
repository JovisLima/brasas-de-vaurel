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


# ================================================================ Vaza-Bronze
# Leva um caldeirão de bronze derretido nas costas e uma concha de cabo comprido: é dela que saem as poças.
def golpe_concha(t):
    """Mergulha a concha para trás, no caldeirão, e joga o metal adiante num arco largo."""
    P = Pose()
    prep = curva(t, [(0, 0), (0.36, 1), (0.48, 1.06), (GOLPE + 0.03, 0), (1, 0)])
    vai = curva(t, [(0.46, 0), (GOLPE + 0.03, 1.05), (0.68, 1), (0.82, 0.9), (1, 0)])
    tronco(P, frente=-0.12 * prep + 0.4 * vai, giro=-0.45 * prep + 0.5 * vai, cabeca=0.1 * prep - 0.15 * vai)
    P.gira("quadril", Z, -0.12 * prep + 0.18 * vai)
    braco(P, "d", 1, frente=2.0 * prep + 1.05 * vai, abre=0.55 * prep + 0.1 * vai, cotovelo=1.1 * prep + 0.1 * vai)
    braco(P, "e", -1, frente=0.45 * prep - 0.3 * vai, abre=0.2 * prep + 0.3 * vai, cotovelo=0.4 * prep)
    P.gira("concha", X, -0.5 * prep + 0.35 * vai)
    for l, sg in LADOS:
        perna(P, l, joelho=0.12 + 0.2 * vai, coxa=0.12 * vai, sg=sg)
    P.move("quadril", (0, 0, -0.02 * prep - 0.045 * vai))
    return P


def junto_vaza(P, t, acao):
    solta_bracos(P, t, acao)
    if acao in ("andar", "correr"):  # o caldeirão pesa: o corpo vai curvado e balança com ele
        P.gira("coluna", X, 0.1)
    if acao == "morrer":
        P.gira("caldeira", X, -0.35 * curva(t, [(0.4, 0), (0.7, 1), (1, 1)]))


def peso_vaza(m, arm):
    def regra(c):
        if c.z > 0.42 and c.x < 0.34 and c.y > -0.05 + (0.84 - c.z) * 0.5:
            return "caldeira"
        if c.z > 0.8 and c.x < 0.1:
            return "caldeira"
        if c.x > 0.36 and c.z < 0.27:
            return "concha"
    rigido(m, regra)


FUNDO["fun_vaza"] = dict(
    tinta=azular, centro=(-0.1, -0.05),
    rig=rig_dois([(0, 0.0, 0.38), (0.0, 0.0, 0.47), (0.0, -0.01, 0.6), (0.08, -0.15, 0.7), (0.155, -0.29, 0.76)],
                 {"d": [(0.075, 0.0, 0.37), (0.15, 0.03, 0.2), (0.14, 0.08, 0.08), (0.18, -0.04, 0.015)],
                  "e": [(-0.075, 0.0, 0.37), (-0.13, -0.06, 0.2), (-0.15, -0.03, 0.08), (-0.18, -0.15, 0.015)]},
                 {"d": [(0.2, -0.01, 0.68), (0.245, 0.04, 0.5), (0.3, 0.0, 0.35), (0.345, -0.05, 0.27)],
                  "e": [(-0.18, -0.06, 0.68), (-0.215, -0.15, 0.5), (-0.225, -0.2, 0.37), (-0.21, -0.21, 0.25)]},
                 [osso("caldeira", (-0.05, 0.08, 0.6), (-0.06, 0.14, 0.95), "peito"), osso("concha", (0.33, -0.04, 0.28), (0.49, -0.23, 0.17), "mao_d"),
                  osso("saia_f", (0.02, -0.1, 0.36), (0.02, -0.12, 0.12), "quadril")]),
    junto=dict(pose=junto_vaza), pesos=peso_vaza, prende={"cabeca": 0.03, "caldeira": 0.04},
    anim=anim_dois_fluida("fun_vaza", (30, 0.64, 0.1, 0.05), (22, 0.5, 0.13, 0.075), golpe_concha, 0.9, 0.08, 0.16, passo_golpe=0.08, tomba=1,
                          molas=[Mola(["caldeira"], 2.2, 0.35, 0.25), Mola(["concha"], 2.6, 0.4, 0.4), Mola(["saia_f"], 2.0, 0.3, 0.9), Mola(["mao_e"], 3.0, 0.42, 0.8)]))


# ================================================================ Sineta
# Diabrete de orelhas grandes com um sino na mão: não luta, foge e toca. "alarme" é o clipe em que ele pula batendo o sino.
def golpe_sineta(t):
    P = Pose()
    prep = curva(t, [(0, 0), (0.36, 1), (0.48, 1.05), (GOLPE + 0.02, 0), (1, 0)])
    vai = curva(t, [(0.45, 0), (GOLPE + 0.02, 1.05), (0.68, 0.95), (1, 0)])
    tronco(P, frente=-0.2 * prep + 0.45 * vai, giro=0.35 * prep - 0.4 * vai, cabeca=-0.15 * vai)
    braco(P, "e", -1, frente=0.35 * prep - 1.5 * vai, abre=0.25 * prep, cotovelo=0.3 * prep - 0.2 * vai)
    braco(P, "d", 1, frente=0.4 * prep - 0.4 * vai, abre=0.4 * vai)
    P.move("quadril", (0, -0.06 * vai, -0.03 * prep))
    return P


def alarme_sineta(t):
    """Pula no lugar com o sino no alto, badalando de um lado para o outro. Em volta."""
    P = Pose()
    pulo = max(0.0, math.sin(TAU * 2 * t))
    P.move("quadril", (0, 0, 0.05 * pulo - 0.03 * (1 - pulo)))
    bate = math.sin(TAU * 4 * t)
    tronco(P, frente=-0.12, lado=0.12 * math.sin(TAU * 2 * t + 0.6), cabeca=-0.2)
    braco(P, "e", -1, frente=0.25, abre=0.2 + 0.4 * bate, cotovelo=0.15)
    braco(P, "d", 1, frente=0.7 + 0.3 * bate, abre=0.8, cotovelo=0.6)
    for l, sg in LADOS:
        P.gira(f"orelha_{l}", Y, sg * (0.2 * bate - 0.15))
        perna(P, l, joelho=0.35 * (1 - pulo), coxa=0.2 * (1 - pulo), sg=sg)
    return P


def junto_sineta(P, t, acao):
    solta_bracos(P, t, acao)
    if acao == "morrer":  # o braço do sino acaba estirado no chão, acima da cabeça
        braco(P, "e", -1, frente=1.0 * curva(t, [(0.45, 0), (0.7, 1), (1, 1)]))
    n = {"parado": 2}.get(acao, 1)
    for l, sg in LADOS:
        treme = pulso(t, 0.35 if sg > 0 else 0.7, 0.04) if acao == "parado" else 0.0
        P.gira(f"orelha_{l}", Y, sg * (0.06 * onda(t, n, 0.2 * sg) + 0.35 * treme + (0.45 if acao in ("correr", "dano") else 0.0) * (acao != "dano" or pulso(t, 0.25, 0.3))))


FUNDO["fun_sineta"] = dict(
    tinta=azular, centro=(-0.07, 0.06),
    rig=rig_dois([(0, 0.0, 0.34), (0.015, 0.0, 0.41), (0.03, 0.0, 0.49), (0.045, -0.015, 0.58), (0.04, -0.03, 0.73)],
                 {"d": [(0.045, 0.01, 0.32), (0.11, 0.0, 0.18), (0.11, 0.08, 0.07), (0.145, 0.03, 0.012)],
                  "e": [(-0.045, 0.0, 0.32), (-0.09, -0.07, 0.18), (-0.115, -0.02, 0.08), (-0.17, -0.09, 0.012)]},
                 {"d": [(0.1, -0.01, 0.53), (0.15, 0.03, 0.385), (0.2, 0.01, 0.33), (0.26, -0.01, 0.275)],
                  "e": [(-0.04, -0.01, 0.54), (-0.15, -0.055, 0.665), (-0.2, -0.08, 0.73), (-0.235, -0.12, 0.785)]},
                 [osso("sino", (-0.235, -0.14, 0.75), (-0.235, -0.16, 0.53), "mao_e"), osso("orelha_e", (-0.03, 0.0, 0.74), (-0.15, 0.01, 0.97), "cabeca"),
                  osso("orelha_d", (0.13, -0.02, 0.67), (0.43, -0.04, 0.74), "cabeca"), osso("saia_f", (0, -0.06, 0.34), (0, -0.07, 0.2), "quadril"),
                  osso("saia_t", (0, 0.05, 0.34), (-0.01, 0.06, 0.2), "quadril")]),
    junto=dict(pose=junto_sineta), prende={"sino": 0.05},
    pesos=lambda m, arm: rigido(m, lambda c: "sino" if c.x < -0.165 and 0.5 < c.z < 0.742 and c.y < -0.08 else None),
    anim=anim_dois_fluida("fun_sineta", (18, 0.55, 0.1, 0.06), (12, 0.36, 0.17, 0.1), golpe_sineta, 0.1, 0.05, 0.35, passo_golpe=0.06, especiais={"alarme": (24, alarme_sineta)},
                          molas=[Mola(["sino"], 3.4, 0.16, 1.1), Mola(["orelha_d"], 3.0, 0.28, 0.9), Mola(["orelha_e"], 2.8, 0.28, 0.9), Mola(["saia_f"], 2.4, 0.3, 0.9), Mola(["saia_t"], 2.2, 0.3, 0.9)]))


# ================================================================ Enguia
# Mora no abismo e aparece na beira da plataforma: "surgir" sobe de baixo, "mergulhar" some. O corpo inteiro é uma corrente só.
CORPO_ENGUIA = [(0, -0.05, 0.08), (-0.028, -0.212, 0.2), (-0.018, -0.18, 0.32), (-0.025, -0.075, 0.43), (-0.026, 0.02, 0.54), (-0.02, 0.03, 0.65), (-0.014, -0.02, 0.77)]


def rig_enguia(m, g):
    ossos = [RAIZ] + cadeia("corpo", [Vector(p) for p in CORPO_ENGUIA], "raiz")
    ossos += [osso("cabeca", (-0.012, -0.06, 0.85), (0.005, -0.34, 0.95), "corpo_f"), osso("queixo", (-0.01, -0.16, 0.84), (0.0, -0.31, 0.77), "cabeca"),
              osso("nad_e", (-0.16, 0.05, 0.56), (-0.32, 0.1, 0.38), "corpo_d"), osso("nad_t", (0.03, 0.12, 0.52), (0.15, 0.24, 0.4), "corpo_d")]
    ossos += cadeia("nad_d", [Vector(p) for p in ((-0.012, -0.2, 0.7), (0.035, -0.225, 0.56), (0.11, -0.28, 0.4))], "corpo_f")
    return criar_armadura(ossos)


def anim_enguia(arm):
    esq = Esqueleto(arm)
    S = "bcdef"

    def ondula(P, t, n, amp, lado=1.0):
        for i, s_ in enumerate(S):
            P.gira(f"corpo_{s_}", Y, lado * amp * (0.5 + 0.18 * i) * onda(t, n, -0.13 * i))
            P.gira(f"corpo_{s_}", X, 0.45 * amp * onda(t, 2 * n, -0.1 * i))
        P.gira("cabeca", Y, -1.4 * amp * onda(t, n, -0.6)).gira("cabeca", Z, 0.8 * amp * onda(t, n, -0.4))

    def boca(P, k):
        P.gira("queixo", X, 0.45 * (1 - k))  # no modelo ela vem escancarada

    def nada(P, t, n=1, abre=0.0):
        P.gira("nad_e", Y, 0.14 * onda(t, n) + 0.5 * abre).gira("nad_t", X, 0.12 * onda(t, n, 0.3) - 0.3 * abre)
        P.gira("nad_d_a", Y, -0.1 * onda(t, n, 0.2)).gira("nad_d_b", Y, -0.12 * onda(t, n, 0.05) - 0.4 * abre)

    def parado(t):
        P = Pose()
        ondula(P, t, 1, 0.075)
        boca(P, 0.25 + 0.12 * onda(t, 2))
        nada(P, t, 2)
        return P

    def anda(n, amp, inclina):
        def f(t):
            P = Pose()
            ondula(P, t, n, amp)
            P.gira("corpo_a", Z, 0.12 * onda(t, n, 0.2)).gira("corpo_b", X, inclina).gira("cabeca", X, -0.7 * inclina)
            boca(P, 0.4)
            nada(P, t, n, 0.3)
            return P
        return f

    def atacar(t):
        P = Pose()
        prep = curva(t, [(0, 0), (0.36, 1), (0.49, 1.08), (GOLPE + 0.02, 0), (1, 0)])
        vai = curva(t, [(0.46, 0), (GOLPE + 0.02, 1.06), (0.68, 0.95), (1, 0)])
        for s_, r, l in zip(S, (-0.05, -0.1, -0.16, -0.2, -0.1), (0.3, 0.5, 0.42, 0.22, 0.1)):
            P.gira(f"corpo_{s_}", X, r * prep + l * vai)
        P.gira("cabeca", X, 0.35 * prep - 0.75 * vai)
        boca(P, 0.25 + 0.75 * curva(t, [(0.2, 0), (0.44, 1), (GOLPE + 0.03, 1), (GOLPE + 0.1, -0.3), (1, 0)]))
        nada(P, t, 1, prep + 0.5 * vai)
        return P

    def dano(t):
        P = Pose()
        k = curva(t, [(0, 0), (0.18, 1), (0.5, 0.3), (1, 0)])
        for s_ in S:
            P.gira(f"corpo_{s_}", X, -0.12 * k).gira(f"corpo_{s_}", Y, 0.08 * k)
        P.gira("cabeca", X, -0.3 * k)
        boca(P, 0.25 + 0.7 * k)
        nada(P, 0.0, 1, k)
        return P

    def sobe(volta):
        def f(t):
            P = Pose()
            u = 1 - t if volta else t
            z = curva(u, [(0, -1.35), (0.5, 0.0), (0.62, 0.015), (1, 0)])
            P.move("raiz", (0, 0, z))
            estica = curva(u, [(0, 1), (0.45, 0.8), (0.75, 0), (1, 0)])
            for s_, r in zip(S, (0.3, 0.3, -0.25, -0.3, -0.2)):
                P.gira(f"corpo_{s_}", X, r * estica)
            P.gira("cabeca", X, -0.7 * estica)
            ondula(P, t, 1, 0.05)
            boca(P, 0.25 + 0.7 * pulso(u, 0.62, 0.3))
            nada(P, t, 2, 0.8 * estica)
            return P
        return f

    def morrer(t):
        P = Pose()
        arco = curva(t, [(0, 0), (0.18, 1), (0.34, 0.8), (0.6, 0), (1, 0)])
        cai = curva(t, [(0.3, 0), (0.62, 0.96), (0.7, 1.02), (1, 1)])
        for s_, a, c in zip(S, (-0.1, -0.14, -0.16, -0.14, -0.1), (0.75, 0.62, 0.3, 0.05, -0.12)):
            P.gira(f"corpo_{s_}", X, a * arco + c * cai).gira(f"corpo_{s_}", Y, 0.1 * cai)
        P.gira("cabeca", X, -0.3 * arco - 0.45 * cai)
        boca(P, 0.3 + 0.6 * arco)
        nada(P, t, 1, arco - 0.5 * cai)
        return P

    def deitar(poses):
        panos(esq, poses, [(["corpo_c", "corpo_d", "corpo_e", "corpo_f", "cabeca"], (0, -1, 0)), (["nad_e"], (-1, 0, 0)), (["nad_d_a", "nad_d_b"], (1, -0.3, 0))], 0.06)

    molas = [Mola(["nad_e"], 2.2, 0.3, 0.9), Mola(["nad_t"], 2.0, 0.3, 0.9), Mola(["nad_d_a", "nad_d_b"], 1.9, 0.25, 1.0)]
    for nome, quadros, fn, laco in (("parado", 96, parado, True), ("andar", 40, anda(1, 0.13, 0.08), True), ("correr", 26, anda(1, 0.17, 0.18), True), ("atacar", 34, atacar, False),
                                    ("dano", 16, dano, False), ("surgir", 30, sobe(False), False), ("mergulhar", 24, sobe(True), False)):
        amostrar_fluido(arm, nome, quadros, fn, laco, molas=molas, esq=esq, **({} if laco else {"cai": False}))
    amostrar_fluido(arm, "morrer", 46, morrer, False, molas=molas, esq=esq, cai=False, fim=deitar)


FUNDO["fun_enguia"] = dict(giro=-45, rig=rig_enguia, anim=anim_enguia, prende={"queixo": 0.02, "corpo_a": 0.0})


# ================================================================ Revoada
# Pássaros de sucata de sino, com brasa no peito. Voam em bando: o arquivo já vem na altura do voo (o jogo ergue o corpo).
def rig_revoada(m, g):
    ossos = [RAIZ, osso("corpo", (0, 0.05, 0.42), (0, -0.03, 0.54), "raiz"), osso("cabeca", (0, -0.06, 0.55), (0, -0.14, 0.62), "corpo")]
    ossos += cadeia("cauda", [Vector(p) for p in ((0, 0.05, 0.34), (0, 0.11, 0.24), (0, 0.17, 0.1))], "corpo")
    for l, sg in LADOS:
        ossos += cadeia(f"asa_{l}", [Vector((sg * x, y, z)) for x, y, z in ((0.07, -0.03, 0.47), (0.21, -0.03, 0.51), (0.34, -0.035, 0.61), (0.47, -0.04, 0.7))], "corpo")
    return criar_armadura(ossos)


def anim_revoada(arm):
    esq = Esqueleto(arm)

    def bate(P, t, n, amp, fecha=0.0, base=0.0):
        """A ponta da asa chega depois: é o que faz parecer que ela empurra o ar."""
        for l, sg in LADOS:
            for i, (s_, a) in enumerate(zip("abc", (0.75, 0.5, 0.45))):
                P.gira(f"asa_{l}_{s_}", Y, sg * (amp * a * onda(t, n, -0.11 * i) + base * (0.5, 0.2, 0.1)[i]))
            P.gira(f"asa_{l}_a", Z, sg * 1.0 * fecha).gira(f"asa_{l}_b", Z, sg * 0.25 * fecha)
        P.move("raiz", (0, 0, -0.045 * amp * onda(t, n, -0.02)))

    def voa(n, amp, inclina):
        def f(t):
            P = Pose()
            bate(P, t, n, amp)
            P.gira("corpo", X, inclina + 0.05 * onda(t, n, 0.2)).gira("corpo", Y, 0.06 * onda(t, 1)).gira("cabeca", X, -0.7 * inclina)
            P.gira("cauda_a", X, -0.25 * inclina + 0.1 * onda(t, n, 0.1)).gira("cauda_b", X, 0.12 * onda(t, n, -0.05))
            return P
        return f

    def atacar(t):
        P = Pose()
        prep = curva(t, [(0, 0), (0.36, 1), (0.49, 1.05), (GOLPE + 0.02, 0), (1, 0)])
        vai = curva(t, [(0.45, 0), (GOLPE + 0.02, 1.05), (0.66, 0.9), (1, 0)])
        bate(P, t, 2, 0.5 * (1 - max(prep, vai)), fecha=-0.35 * prep + 0.75 * vai, base=-0.8 * prep + 0.5 * vai)
        P.move("raiz", (0, 0.1 * prep - 0.32 * vai, 0.14 * prep - 0.18 * vai))
        P.gira("corpo", X, -0.45 * prep + 0.85 * vai).gira("cabeca", X, 0.2 * prep - 0.4 * vai).gira("cauda_a", X, 0.35 * prep - 0.3 * vai)
        return P

    def dano(t):
        P = Pose()
        k = curva(t, [(0, 0), (0.18, 1), (0.5, 0.3), (1, 0)])
        bate(P, t, 2, 0.4, fecha=-0.3 * k, base=-0.5 * k)
        P.move("raiz", (0.05 * k, 0.12 * k, 0.03 * k))
        P.gira("corpo", X, -0.6 * k).gira("corpo", Y, 0.5 * k)
        return P

    def morrer(t):
        P = Pose()
        cai = curva(t, [(0.12, 0), (0.5, 0.9), (0.6, 1), (1, 1)])
        bate(P, t, 3, 0.4 * (1 - cai), fecha=0.35 * cai, base=-0.5 * pulso(t, 0.3, 0.3))
        P.move("raiz", (0, 0, -0.34 * cai))
        P.gira("raiz", Z, 2.4 * suave(t / 0.55)).gira("corpo", X, 0.4 * pulso(t, 0.3, 0.3) + 1.1 * cai).gira("cauda_a", X, -0.3 * cai)
        return P

    def deitar(poses):
        panos(esq, poses, [([f"asa_{l}_{s_}" for s_ in "abc"], (sg, 0.3, 0)) for l, sg in LADOS] + [(["cauda_a", "cauda_b"], (0, 1, 0))], 0.02)

    molas = [Mola(["cauda_a", "cauda_b"], 2.4, 0.35, 0.8)]
    for nome, quadros, fn in (("parado", 48, voa(3, 0.75, 0.05)), ("andar", 32, voa(2, 0.85, 0.3)), ("correr", 24, voa(2, 1.0, 0.55))):
        amostrar_fluido(arm, nome, quadros, fn, True, molas=molas, esq=esq)
    amostrar_fluido(arm, "atacar", 30, atacar, False, molas=molas, esq=esq, cai=False)
    amostrar_fluido(arm, "dano", 14, dano, False, molas=molas, esq=esq, cai=False)
    amostrar_fluido(arm, "morrer", 36, morrer, False, molas=molas, esq=esq, cai=False, fim=deitar)


FUNDO["fun_revoada"] = dict(reduz=6000, rig=rig_revoada, anim=anim_revoada)


# ================================================================ Carcereiro
# Gaiola no lugar das costelas, com uma brasa presa dentro. Lança a algema: "prender" é o arremesso da corrente.
def desroxear(m):
    """O crânio veio cor de vinho: volta a ser osso, como o dos outros."""
    import numpy as np
    azular(m)
    for n in m.data.materials[0].node_tree.nodes:
        if n.type != "TEX_IMAGE" or n.image.colorspace_settings.name == "Non-Color":
            continue
        p = np.empty(len(n.image.pixels), "f4")
        n.image.pixels.foreach_get(p)
        p = p.reshape(-1, 4)
        luz = p[:, :3].mean(1)
        roxo = np.clip((np.minimum(p[:, 0], p[:, 2]) - p[:, 1]) / (luz + 1e-4) / 0.16 - 0.25, 0, 1)
        claro = np.clip(luz * 1.55, 0, 0.86)
        for i, f in enumerate((1.04, 0.99, 0.88)):
            p[:, i] = p[:, i] * (1 - roxo) + claro * f * roxo
        nova = bpy.data.images.new("cor_osso", *n.image.size)
        nova.pixels.foreach_set(np.clip(p, 0, 1).ravel())
        nova.filepath_raw = os.path.join(tempfile.mkdtemp(), "cor.jpg")
        nova.file_format = "JPEG"
        nova.save(quality=94)
        n.image = bpy.data.images.load(nova.filepath_raw)


def golpe_algema(t):
    """Gira a corrente por cima do ombro e chicoteia com a algema."""
    P = Pose()
    prep = curva(t, [(0, 0), (0.1, -0.1), (0.38, 1), (0.48, 1.06), (GOLPE + 0.03, 0), (1, 0)])
    vai = curva(t, [(0.46, 0), (GOLPE + 0.03, 1.05), (0.66, 1), (0.8, 0.92), (1, 0)])
    tronco(P, frente=-0.18 * prep + 0.4 * vai, giro=-0.5 * prep + 0.45 * vai, cabeca=0.05 * prep - 0.15 * vai)
    P.gira("quadril", Z, -0.15 * prep + 0.18 * vai)
    braco(P, "d", 1, frente=2.3 * prep + 1.15 * vai, abre=0.4 * prep - 0.1 * vai, cotovelo=0.95 * prep + 0.1 * vai)
    braco(P, "e", -1, frente=0.6 * prep - 0.35 * vai, abre=0.2 * prep + 0.3 * vai, cotovelo=0.5 * prep + 0.3 * vai)
    for i, s_ in enumerate("abc"):
        P.gira(f"corrente_{s_}", X, 0.3 * prep - (0.55, 0.4, 0.3)[i] * vai)
    for l, sg in LADOS:
        perna(P, l, joelho=0.12 + 0.2 * vai, coxa=0.12 * vai, sg=sg)
    P.move("quadril", (0, 0, -0.03 * prep - 0.05 * vai))
    return P


def prender_carcereiro(t):
    """Rodopia a algema ao lado do corpo e arremessa com o braço esticado; segura e puxa de volta."""
    P = Pose()
    prep = curva(t, [(0, 0), (0.2, 1), (0.44, 1), (0.54, 0), (1, 0)])
    vai = curva(t, [(0.44, 0), (0.55, 1.05), (0.72, 0.95), (0.86, 0.35), (1, 0)])
    roda = suave(t / 0.45) * TAU * 2 * (t < 0.46)
    tronco(P, frente=-0.1 * prep + 0.3 * vai, giro=-0.4 * prep + 0.5 * vai)
    braco(P, "d", 1, frente=0.9 * prep + 1.5 * vai, abre=0.6 * prep, cotovelo=0.7 * prep)
    braco(P, "e", -1, frente=0.5 * prep, abre=0.25, cotovelo=0.5)
    P.gira("corrente_a", X, 0.7 * prep * math.sin(roda)).gira("corrente_a", Y, 0.7 * prep * math.cos(roda))
    for s_ in "abc":
        P.gira(f"corrente_{s_}", X, -0.5 * vai)
    for l, sg in LADOS:
        perna(P, l, joelho=0.12, sg=sg)
    return P


def peso_carcereiro(m, arm):
    def regra(c):
        if c.x > 0.24 and c.y > -0.12:
            return "corrente_c" if c.z < 0.17 else "corrente_b" if c.z < 0.24 else "corrente_a" if c.z < 0.31 else None
        if abs(c.x - 0.01) < 0.15 and 0.57 < c.z < 0.87:
            return "peito"
    rigido(m, regra)


FUNDO["fun_carcereiro"] = dict(
    tinta=desroxear, centro=(-0.03, 0.0),
    rig=rig_dois([(0, 0.01, 0.44), (0, 0.01, 0.53), (0.01, 0.01, 0.65), (0.015, -0.01, 0.86), (0.02, -0.05, 0.99)],
                 {"d": [(0.075, 0.01, 0.43), (0.12, -0.005, 0.26), (0.12, 0.06, 0.08), (0.16, -0.06, 0.015)],
                  "e": [(-0.075, 0.01, 0.43), (-0.115, -0.03, 0.26), (-0.15, 0.03, 0.08), (-0.18, -0.09, 0.015)]},
                 {"d": [(0.2, 0.02, 0.78), (0.255, 0.01, 0.6), (0.275, -0.05, 0.46), (0.27, -0.08, 0.35)],
                  "e": [(-0.205, 0.03, 0.78), (-0.235, 0.04, 0.6), (-0.24, 0.0, 0.46), (-0.22, -0.04, 0.33)]},
                 [osso("saia_f", (0.01, -0.09, 0.52), (0.0, -0.08, 0.25), "quadril"), osso("saia_t", (0.02, 0.1, 0.52), (0.03, 0.11, 0.24), "quadril")]
                 + cadeia("corrente", [Vector(p) for p in ((0.29, -0.055, 0.32), (0.3, -0.05, 0.245), (0.3, -0.05, 0.18), (0.29, -0.05, 0.11))], "mao_d")),
    junto=dict(pose=solta_bracos), pesos=peso_carcereiro, prende={"cabeca": 0.03},
    anim=anim_dois_fluida("fun_carcereiro", (28, 0.62, 0.11, 0.05), (19, 0.46, 0.15, 0.08), golpe_algema, 0.8, 0.05, 0.22, passo_golpe=0.1,
                          molas=[Mola(["corrente_a", "corrente_b", "corrente_c"], 2.2, 0.2, 1.0), Mola(["saia_f"], 2.0, 0.3, 0.9), Mola(["saia_t"], 1.9, 0.3, 0.9), Mola(["mao_e"], 3.0, 0.42, 0.8)],
                          especiais={"prender": (34, prender_carcereiro)}))


# ================================================================ Vidreiro Afundado
# Os afogados do vidro: anda curvado, com as duas mãos no cano de soprar e a bola de vidro derretido na ponta. "soprar" leva
# o cano à boca e incha a bola (a bolha que protege os outros); o golpe gira o cano por cima do ombro e arremessa o vidro.
CANO = [(-0.125, -0.11, 0.53), (-0.01, -0.135, 0.467), (0.09, -0.17, 0.405), (0.15, -0.2, 0.362), (0.203, -0.25, 0.317), (0.277, -0.315, 0.25), (0.356, -0.378, 0.181)]
BRACOS_VIDREIRO = {"d": [(0.15, -0.01, 0.8), (0.16, -0.03, 0.62), (0.16, -0.12, 0.47), (0.15, -0.18, 0.375)], "e": [(-0.16, -0.02, 0.8), (-0.22, 0.0, 0.69), (-0.185, -0.06, 0.58), (-0.12, -0.12, 0.505)]}
BOCA_VIDREIRO = (0.075, -0.275, 0.785)
_parte = {}  # lugar do vértice -> "corpo", "cano", "d" ou "e" (os braços)


def lugar(c):
    return tuple(round(x, 4) for x in c)


def longe_da_linha(c, pts):
    """Distância até cada trecho da linha."""
    r = []
    for a, b in zip(pts, pts[1:]):
        a, b = Vector(a), Vector(b)
        r.append((c - a - (b - a) * max(0.0, min(1.0, (c - a).dot(b - a) / (b - a).length_squared))).length)
    return r


def partes_do_vidreiro(bm):
    """Separa cano, braços e corpo: o miolo de cada um pela distância ao eixo, o resto andando pela superfície até o mais perto."""
    import heapq
    _parte.clear()
    certo, viz = {}, {}
    for v in bm.verts:
        c, k = v.co, lugar(v.co)
        cano = min(longe_da_linha(c, CANO))
        br = {l: min(d / r for d, r in zip(longe_da_linha(c, BRACOS_VIDREIRO[l]), (0.05, 0.058, 0.062))) for l in "de"}
        l = min(br, key=br.get)
        if cano < 0.017 or (c - Vector(CANO[-1])).length < 0.095 or (c.x > 0.187 and c.y < -0.215 and c.z < 0.36):
            certo[k] = "cano"
        elif br[l] < 0.92 and cano > 0.03:
            certo[k] = l
        elif br[l] > 1.45 and cano > 0.03:
            certo[k] = "corpo"
        viz.setdefault(k, set())
    for e in bm.edges:
        a, b = (lugar(v.co) for v in e.verts)
        if a != b:
            d = e.calc_length()
            viz[a].add((b, d))
            viz[b].add((a, d))
    fila = [(0.0, k, q) for k, q in certo.items()]
    heapq.heapify(fila)
    while fila:
        d, k, q = heapq.heappop(fila)
        if k in _parte:
            continue
        _parte[k] = q
        for o, e in viz[k]:
            if o not in _parte:
                heapq.heappush(fila, (d + e, o, q))


def soltar_cano(m):
    """O cano e as luvas vieram colados na garrafa e no avental: descola e tampa os furos com a cor em volta."""
    import bmesh
    bm = bmesh.new()
    bm.from_mesh(m.data)
    partes_do_vidreiro(bm)
    uv = bm.loops.layers.uv.active
    pontes = []
    for f in bm.faces:
        q = {_parte.get(lugar(v.co), "corpo") for v in f.verts}
        if len(q) > 1 and ("cano" in q or f.calc_center_median().z < 0.62):
            pontes.append(f)
    lugares = {lugar(v.co) for f in pontes for v in f.verts}
    bmesh.ops.delete(bm, geom=pontes, context="FACES_ONLY")
    # as emendas da textura partem os vértices: solda ali, senão o furo não fecha em volta
    bmesh.ops.remove_doubles(bm, verts=[v for v in bm.verts if lugar(v.co) in lugares], dist=1e-5)
    viz = {v for v in bm.verts if lugar(v.co) in lugares and v.link_loops}
    cor = {v: v.link_loops[0][uv].uv.copy() for v in viz}
    beira = [e for e in bm.edges if e.is_boundary and all(v in viz for v in e.verts) and len({_parte.get(lugar(v.co)) for v in e.verts}) == 1]
    novas = bmesh.ops.holes_fill(bm, edges=beira, sides=0)["faces"]
    tampas = len(novas)
    for f in bmesh.ops.triangulate(bm, faces=novas)["faces"]:
        base = cor.get(f.verts[0])
        for lp in f.loops:
            u = cor.get(lp.vert, base)
            lp[uv].uv = u if (u - base).length < 0.03 else base
    print("CANO pontes", len(pontes), "tampas", tampas, {q: sum(1 for v in _parte.values() if v == q) for q in ("cano", "d", "e", "corpo")})
    bmesh.ops.delete(bm, geom=[v for v in bm.verts if not v.link_faces], context="VERTS")
    bm.to_mesh(m.data)
    bm.free()


def alaranjar(m):
    """A bola veio cor-de-rosa: vidro derretido é laranja. E as bolhas das costas, que no jogo estouravam em branco, ficam azuis."""
    import numpy as np
    for n in m.data.materials[0].node_tree.nodes:
        if n.type != "TEX_IMAGE" or n.image.colorspace_settings.name == "Non-Color":
            continue
        p = np.empty(len(n.image.pixels), "f4")
        n.image.pixels.foreach_get(p)
        p = p.reshape(-1, 4)
        quente = np.clip((p[:, 0] - np.maximum(p[:, 1], 0.92 * p[:, 2])) / 0.16 - 0.35, 0, 1) * np.clip((p[:, 0] - 0.45) / 0.2, 0, 1)
        bolha = np.clip((p[:, 2] - p[:, 0]) / 0.1 - 0.3, 0, 1) * np.clip((p[:, 2] - 0.38) / 0.2, 0, 1)
        for i, (f, b) in enumerate(((0.96, 0.46), (0.62, 0.6), (0.25, 0.62))):
            p[:, i] *= (1 + (f - 1) * quente) * (1 + (b - 1) * bolha)
        nova = bpy.data.images.new("cor_vidro", *n.image.size)
        nova.pixels.foreach_set(np.clip(p, 0, 1).ravel())
        nova.filepath_raw = os.path.join(tempfile.mkdtemp(), "cor.jpg")
        nova.file_format = "JPEG"
        nova.save(quality=94)
        n.image = bpy.data.images.load(nova.filepath_raw)


def rig_vidreiro(m, g):
    soltar_cano(m)
    return rig_dois(
        [(0, 0.02, 0.52), (0, 0.02, 0.62), (0, 0.02, 0.72), (0.02, -0.06, 0.87), (0.08, -0.26, 0.8)],
        {"d": [(0.08, 0.05, 0.5), (0.1, 0.055, 0.27), (0.09, 0.09, 0.08), (0.135, -0.03, 0.015)],
         "e": [(-0.09, 0.03, 0.5), (-0.11, 0.0, 0.27), (-0.13, 0.0, 0.08), (-0.18, -0.13, 0.015)]},
        BRACOS_VIDREIRO,
        [osso("cano", CANO[0], CANO[-1], "peito"), osso("bola", CANO[-1], Vector(CANO[-1]) + Vector((0.05, -0.04, -0.045)), "cano"),
         osso("saia_f", (0, -0.08, 0.6), (0, -0.1, 0.24), "quadril"), osso("saia_t", (0, 0.11, 0.6), (0, 0.14, 0.24), "quadril")])(m, g)


def peso_vidreiro(m, arm):
    vg = m.vertex_groups
    meio = Vector(CANO[-1])
    canelas = [((0.1, 0.055, 0.27), (0.09, 0.09, 0.08)), ((-0.11, 0.0, 0.27), (-0.13, 0.0, 0.08))]
    for v in m.data.vertices:
        c, q = v.co, _parte.get(lugar(v.co), "corpo")
        tem = {vg[g.group].name: g.weight for g in v.groups}
        if q == "cano":
            novo = {"bola" if (c - meio).length < 0.082 else "cano": 1.0}
        elif q in "de":
            if c.z > 0.72:
                continue
            novo = {o: w for o, w in tem.items() if o in (f"braco_{q}_a", f"braco_{q}_b", f"mao_{q}")} or {f"braco_{q}_b": 1.0}
        elif c.z > 0.7 and c.y > 0.01:  # as bolhas de vidro das costas
            novo = {"peito": 1.0}
        elif c.z > 0.62:
            novo = {o: w for o, w in tem.items() if o not in ("cano", "bola") and not o.startswith(("mao_", "braco_d_b", "braco_e_b"))}
        elif c.z < 0.1 or (c.z < 0.33 and min(longe_da_linha(c, p)[0] for p in canelas) < 0.043):
            novo = {o: w for o, w in tem.items() if o.startswith(("perna_", "pe_"))}
        else:
            # o avental e a saia: da cintura para baixo cada lado pende do seu osso; perto do joelho o pano vai com a coxa, que
            # não existe na malha (a perna é oca do joelho para cima) e não pode aparecer
            k, f = suave((0.62 - c.z) / 0.16), suave((0.09 - c.y) / 0.14)
            novo = {"quadril": 1 - k, "saia_f": k * f, "saia_t": k * (1 - f)}
            for l, (kx, ky) in (("d", (0.1, 0.055)), ("e", (-0.11, 0.0))):
                w = 0.92 * suave((0.17 - math.hypot(c.x - kx, (c.y - ky) * (0.75 if c.y < ky else 1.3))) / 0.09) * suave((0.52 - c.z) / 0.2)
                novo = {o: x * (1 - w) for o, x in novo.items()}
                novo[f"perna_{l}_a"] = w
        total = sum(novo.values())
        if total <= 1e-6:
            continue
        for g in list(v.groups):
            vg[g.group].remove([v.index])
        for o, w in novo.items():
            if w > 0.005 * total:
                vg[o].add([v.index], w / total, 'REPLACE')


def golpe_vidreiro(t):
    """Ergue o cano para trás do ombro e desce num arco para a frente, soltando o vidro."""
    P = Pose()
    prep = curva(t, [(0, 0), (0.1, -0.08), (0.38, 1), (0.47, 1.05), (GOLPE + 0.02, 0), (1, 0)])
    vai = curva(t, [(0.46, 0), (GOLPE + 0.02, 1.05), (0.66, 1), (0.78, 0.9), (1, 0)])
    tronco(P, frente=-0.32 * prep + 0.22 * vai, giro=0.45 * prep - 0.4 * vai, cabeca=0.1 * prep - 0.1 * vai)
    P.gira("quadril", Z, 0.14 * prep - 0.16 * vai)
    P.gira("cabeca", Z, -0.35 * prep + 0.25 * vai)
    P.gira("saia_f", X, -0.12 * vai)
    for l, sg in LADOS:
        perna(P, l, joelho=0.14 + 0.2 * vai, coxa=0.12 * vai, sg=sg)
    P.move("quadril", (0, 0, -0.02 * prep - 0.05 * vai))
    return P


SOPRA = [(0, 0), (0.2, 1), (0.8, 1), (1, 0)]


def soprar_vidreiro(t):
    """Enche o peito, leva o cano à boca e sopra; o corpo inteiro vai atrás do fôlego."""
    P = Pose()
    k = curva(t, SOPRA)
    puxa = curva(t, [(0, 0), (0.2, 1), (0.3, 1), (0.42, 0), (1, 0)])
    tronco(P, frente=-0.3 * puxa - 0.08 * k + 0.1 * (k - puxa) * k, giro=0.42 * k, cabeca=0.24 * k - 0.1 * puxa)
    P.gira("cabeca", Z, -0.4 * k)  # o ombro da mão de cima vem à frente e o rosto continua no alvo
    P.gira("peito", X, 0.02 * k * onda(t, 6))
    for l, sg in LADOS:
        perna(P, l, joelho=0.12 + 0.08 * k, coxa=0.06 * k, sg=sg)
    P.move("quadril", (0, 0.015 * puxa, -0.02 * k + 0.012 * puxa))
    return P


def junto_vidreiro(P, t, acao):
    if acao == "morrer":  # deitado sobre as bolhas, as pernas ainda descem até o chão
        k = curva(t, [(0.45, 0), (0.7, 1), (1, 1)])
        for l, sg in LADOS:
            perna(P, l, coxa=-0.2 * k, joelho=-0.3 * k, sg=sg)
        P.gira("cabeca", Y, 0.4 * k)
    if acao in ("andar", "correr"):  # a saia abre com o passo
        c = 1.0 if acao == "andar" else 1.6
        P.gira("saia_f", X, -0.05 * c + 0.05 * c * onda(t, 2, 0.1)).gira("saia_t", X, 0.06 * c + 0.06 * c * onda(t, 2, 0.35))


def cano_na_mao(esq, poses, nome):
    """O cano manda e as mãos vão atrás: em cada quadro ele ganha lugar e direção, e os dois braços o alcançam."""
    a0, u0 = Vector(CANO[0]), (Vector(CANO[-1]) - Vector(CANO[0]))
    longo, u0 = u0.length, u0.normalized()
    rep = esq.rep
    q0 = rep["cano"].to_quaternion()
    pior, n = {"d": 0.0, "e": 0.0}, max(1, len(poses) - 1)
    V = lambda *v: Vector(v).normalized()
    if nome == "morrer":  # os braços e o cano deitam por conta própria: não seguram o corpo no alto
        assentar(esq.arm, esq, poses, fora=("braco", "mao", "cano", "bola"))

    def mistura(a, b, k):
        return a.lerp(b, k)

    for f, po in enumerate(poses):
        t = f / n
        M = esq.fk(po)
        D = M["peito"] @ rep["peito"].inverted()
        dq = D.to_quaternion()
        em = lambda p: D @ Vector(p)
        a, q, incha, preso, corre = D @ a0, dq.copy(), 1.0, 1.0, 0.0
        vira = lambda u: u0.rotation_difference(u)
        if nome == "atacar":
            prep = curva(t, [(0, 0), (0.36, 1), (0.47, 1.0), (GOLPE + 0.02, 0), (1, 0)])
            vai = curva(t, [(0.47, 0), (GOLPE + 0.02, 1.0), (0.78, 1), (1, 0)])
            segue = curva(t, [(GOLPE, 0), (0.68, 1), (1, 1)])
            a = mistura(mistura(a, em((-0.07, -0.17, 0.66)), max(prep, 0)), em((-0.09, -0.17, 0.6)), vai)
            q = q.slerp(dq @ vira(V(0.72, 0.1, 0.55)), max(prep, 0))
            q = q.slerp(vira(V(0.2 - 0.45 * segue, -0.95, -0.02 - 0.3 * segue)), vai)
            incha = 1 + 0.12 * prep - curva(t, [(GOLPE - 0.03, 0), (GOLPE + 0.05, 0.45), (0.75, 0.4), (1, 0)])
            corre = -0.1 * max(prep, vai)
        elif nome == "soprar":
            k = curva(t, SOPRA)
            u = V(0.12, -0.74, -0.52 + 0.08 * onda(t, 1.5))
            boca = (M["cabeca"] @ rep["cabeca"].inverted()) @ Vector(BOCA_VIDREIRO)
            a = mistura(a, boca + u * 0.035, k)
            q = q.slerp(vira(u), k)
            sopro = curva(t, [(0, 0), (0.24, 0), (0.5, 1), (0.6, 0.95), (0.84, 0), (1, 0)])  # cheia quando a bolha cobre os outros
            incha = 1 + (0.75 + 0.06 * onda(t, 6)) * sopro
            corre = -0.17 * k
        elif nome == "correr":
            q = q.slerp(dq @ vira(V(0.8, -0.5, -0.3)), 0.8)
        elif nome == "dano":
            k = curva(t, [(0, 0), (0.2, 1), (1, 0)])
            q = q.slerp(dq @ vira(V(0.9, -0.3, -0.2)), k)
        elif nome == "morrer":
            # as mãos se abrem, o cano cai deitado na frente e a bola apaga
            cai = suave((t - 0.2) / 0.28)
            a = mistura(a, Vector((-0.2, -0.36, 0.025)), cai)
            a.z = max(0.025, a.z)
            q = q.slerp(vira(V(0.93, -0.36, 0.045)), cai)
            incha = 1 - 0.25 * cai
            preso = 1 - suave((t - 0.16) / 0.14)
        # a bola não entra no chão
        b = a + (q @ u0) * longo
        chao = 0.082 * incha + 0.008
        if b.z < chao:
            u = b - a
            alvo = Vector((u.x, u.y, 0)).normalized() * math.sqrt(max(1e-6, longo ** 2 - (chao - a.z) ** 2)) + Vector((0, 0, chao - a.z))
            q = u.rotation_difference(alvo) @ q
        base = M["peito"] @ esq.loc["cano"]
        W = Matrix.Translation(a) @ (q @ q0).to_matrix().to_4x4()
        L = base.inverted() @ W
        po["cano"] = [L.to_quaternion(), L.translation.copy()]
        po["bola"] = [Quaternion(), Vector(), Vector((incha,) * 3)]
        for l, desce in (("e", 0.0), ("d", corre)):
            if preso <= 0.0:
                # sem o cano, os braços acabam estendidos no chão ao lado do corpo
                k = suave((t - 0.32) / 0.34)
                sg = 1 if l == "d" else -1
                ombro = esq.fk(po)[f"braco_{l}_a"].translation
                antes = {o: po[o][0].copy() for o in (f"braco_{l}_a", f"braco_{l}_b", f"mao_{l}")}
                alcancar_braco(esq, po, list(antes), Vector((ombro.x + sg * 0.2, ombro.y - 0.26 + 0.1 * sg, 0.035)))
                for o, v in antes.items():
                    po[o][0] = v.slerp(po[o][0], k)
                continue
            antes = {o: po[o][0].copy() for o in (f"braco_{l}_a", f"braco_{l}_b", f"mao_{l}")}
            pulso_ = a + q @ (rep[f"mao_{l}"].translation - a0 + u0 * desce)
            alcancar_braco(esq, po, [f"braco_{l}_a", f"braco_{l}_b"], pulso_)
            M2 = esq.fk(po)
            if preso >= 1.0:
                pior[l] = max(pior[l], round((M2[f"mao_{l}"].translation - pulso_).length, 4))
            qm = (M2[f"braco_{l}_b"] @ esq.loc[f"mao_{l}"]).to_quaternion()
            po[f"mao_{l}"][0] = qm.inverted() @ q @ rep[f"mao_{l}"].to_quaternion()
            for o, v in antes.items():
                po[o][0] = v.slerp(po[o][0], preso)
    print("CANO", nome, "mão mais longe do cano:", pior)


FUNDO["fun_vidreiro"] = dict(
    tinta=alaranjar, centro=(-0.09, 0.15), rig=rig_vidreiro, pesos=peso_vidreiro, prende={"cabeca": 0.02}, junto=dict(pose=junto_vidreiro, fim=cano_na_mao),
    anim=anim_dois_fluida("fun_vidreiro", (32, 0.64, 0.1, 0.045), (21, 0.48, 0.14, 0.075), golpe_vidreiro, 0.7, 0.03, 0.05, passo_golpe=0.09,
                          molas=[Mola(["cabeca"], 3.0, 0.45, 0.6), Mola(["saia_f"], 2.0, 0.3, 0.8), Mola(["saia_t"], 1.9, 0.3, 0.8)],
                          especiais={"soprar": (72, soprar_vidreiro)}))


def construir_fundo(nome, origem, destino):
    d = FUNDO[nome]
    m = importar(os.path.join(origem, nome + ".glb"))
    m.data.transform(Matrix.Rotation(math.radians(d.get("giro", 0)), 4, "Z"))
    cx, cy = d.get("centro", (0, 0))
    m.data.transform(Matrix.Translation((-cx, -cy, 0)))
    if "tinta" in d:
        d["tinta"](m)
    if "reduz" in d:
        mod = m.modifiers.new("reduz", "DECIMATE")
        mod.ratio = d["reduz"] / len(m.data.polygons)
        bpy.context.view_layer.objects.active = m
        bpy.ops.object.modifier_apply(modifier="reduz")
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
