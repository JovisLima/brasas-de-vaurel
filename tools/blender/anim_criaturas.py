# Animações por criatura, feitas por código sobre os esqueletos de rig_criaturas.py.
# Cada animação é uma função t -> pose (t em [0, 1]); rig_lib.amostrar grava os quadros.
#
# Eixos (espaço da armadura): X para a direita da foto de frente, Y para trás, Z para cima; o bicho
# olha para -Y. Girar em torno de X com ângulo positivo inclina o topo para a frente; um membro
# pendurado vai para a frente com ângulo negativo.
#
# Nomes das animações (o jogo procura por eles, ver scripts/inimigo_tripo.gd):
#   parado, andar (laços), atacar (o golpe acerta em GOLPE do tempo), dano, morrer
#   e as especiais de cada colosso (rugido, arremessar, badalar, invocar...).
import math
from mathutils import Vector

X = Vector((1, 0, 0))
Y = Vector((0, 1, 0))
Z = Vector((0, 0, 1))
TAU = math.tau
GOLPE = 0.55  # fração do "atacar" em que o golpe acerta (o jogo acerta a velocidade por isso)


class Pose(dict):
    def gira(self, osso, eixo, ang):
        if ang:
            self.setdefault(osso, ([], None))[0].append((Vector(eixo), ang))
        return self

    def move(self, osso, v):
        g, d = self.get(osso, ([], None))
        d = Vector(v) if d is None else d + Vector(v)
        self[osso] = (g, d)
        return self


def s(x):
    return math.sin(x)


def onda(t, n=1, fase=0.0):
    return math.sin(TAU * (t * n + fase))


def pulso(t, centro, largura):
    """Sino suave de 0 a 1 em volta de `centro`."""
    d = abs(t - centro) / largura
    return 0.0 if d >= 1 else 0.5 + 0.5 * math.cos(math.pi * d)


# ------------------------------------------------------------------ pernas radiais (caranguejo, aranha)
class Perna:
    def __init__(self, arm, nome, fase):
        bs = [b for b in arm.data.bones if b.name.startswith(nome + "_")]
        bs.sort(key=lambda b: b.name)
        self.ossos = [b.name for b in bs]
        h = bs[0].head_local
        p = bs[-1].tail_local
        d = Vector((p.x - h.x, p.y - h.y, 0))
        self.dir = d.normalized() if d.length > 1e-5 else Vector((1, 0, 0))
        self.eixo_ergue = self.dir.cross(Z).normalized()  # + ergue a ponta
        tang = Z.cross(self.dir)
        self.frente = -1.0 if tang.y > 0 else 1.0       # sinal do giro em Z que leva a ponta para a frente
        self.fase = fase

    def passo(self, P, t, ergue=0.35, avanco=0.3, dobra=0.3):
        """Ciclo de passada: metade no ar (ergue e avança), metade no chão (empurra para trás)."""
        f = (t + self.fase) % 1.0
        if f < 0.5:
            k = f / 0.5
            sobe = math.sin(math.pi * k)
            vai = -1 + 2 * (0.5 - 0.5 * math.cos(math.pi * k))
        else:
            k = (f - 0.5) / 0.5
            sobe = 0.0
            vai = 1 - 2 * k
        a = self.ossos[0]
        P.gira(a, self.eixo_ergue, ergue * sobe)
        P.gira(a, Z, self.frente * avanco * vai)
        if len(self.ossos) > 1:
            P.gira(self.ossos[1], self.eixo_ergue, -dobra * sobe)
        return sobe

    def ergue(self, P, ang, dobra=0.0):
        P.gira(self.ossos[0], self.eixo_ergue, ang)
        if len(self.ossos) > 1 and dobra:
            P.gira(self.ossos[1], self.eixo_ergue, -dobra)


def pernas(arm, prefixo, lados=("e", "d"), n=4, alterna=True):
    """Pernas prefixo{i}_{lado}; fases em tetrápode (1 e 3 de um lado com 2 e 4 do outro)."""
    out = []
    for lado in lados:
        for i in range(1, n + 1):
            nome = f"{prefixo}{i}_{lado}"
            if not any(b.name.startswith(nome + "_") for b in arm.data.bones):
                continue
            grupo = (i + (0 if lado == lados[0] else 1)) % 2 if alterna else 0
            out.append(Perna(arm, nome, 0.5 * grupo + 0.04 * i))
    return out


# ================================================================== CARAPAÇU
# Caranguejo-ermitão que carrega uma torre em ruínas. Pesado e lento; a torre sempre atrasa um pouco
# o movimento do corpo (balança depois dele). Os olhos nos pedúnculos olham em volta.
#   parado  : respira, patas ajeitam o peso, pinças abrem e fecham devagar, olhos da torre vigiam
#   andar   : passada em tetrápode, corpo gingando, torre balança atrasada, pinças em guarda
#   atacar  : ergue as duas pinças bem alto (preparo) e esmaga para a frente; a torre cabeceia junto
#   dano    : encolhe para dentro da torre e os olhos recolhem
#   morrer  : as patas cedem, ele afunda e a torre tomba de lado
def anim_carapacu(arm):
    P_ = pernas(arm, "pata")
    gar = ("garra_e", "garra_d")

    def guarda(P, k=1.0):
        for g in gar:
            P.gira(g + "_a", X, -0.35 * k)
            P.gira(g + "_b", X, -0.25 * k)

    def parado(t):
        P = Pose()
        r = onda(t)
        P.move("raiz", (0, 0, 0.006 * r))
        P.gira("torre_a", X, 0.015 * onda(t, 1, -0.15))
        P.gira("torre_b", Y, 0.02 * onda(t, 1, 0.1))
        for i, p in enumerate(P_):
            p.ergue(P, 0.06 * max(0.0, onda(t, 1, i * 0.13)) ** 4)
        guarda(P, 0.5)
        for j, g in enumerate(gar):
            P.gira(g + "_c", Z, (0.18 if j else -0.18) * (0.5 + 0.5 * onda(t, 2, 0.25 * j)))
        P.gira("olho_torre_e", Z, 0.5 * onda(t, 1))
        P.gira("olho_torre_d", Z, 0.5 * onda(t, 1, 0.3))
        P.gira("cabeca", X, 0.04 * r)
        return P

    def andar(t):
        P = Pose()
        for p in P_:
            p.passo(P, t, ergue=0.32, avanco=0.22, dobra=0.25)
        P.move("raiz", (0, 0, 0.012 * abs(onda(t, 2))))
        P.gira("corpo", Y, 0.04 * onda(t))
        P.gira("corpo", Z, 0.03 * onda(t))
        # a torre balança atrasada e para o outro lado (pesa)
        P.gira("torre_a", Y, -0.035 * onda(t, 1, -0.12))
        P.gira("torre_b", Y, -0.03 * onda(t, 1, -0.22))
        P.gira("torre_a", X, 0.02 * onda(t, 2, -0.1))
        guarda(P, 1.0)
        for j, g in enumerate(gar):
            P.gira(g + "_a", X, 0.06 * onda(t, 1, 0.5 * j))
        P.gira("olho_torre_e", X, 0.15 * onda(t, 2))
        P.gira("olho_torre_d", X, 0.15 * onda(t, 2, 0.2))
        return P

    def atacar(t):
        P = Pose()
        sobe = curva(t, [(0, 0), (0.45, 1), (GOLPE, 1.05), (GOLPE + 0.05, -0.25), (0.8, -0.2), (1, 0)])
        abre = curva(t, [(0, 0), (0.4, 1), (GOLPE, 1), (GOLPE + 0.04, 0), (1, 0)])
        for j, g in enumerate(gar):
            sg = 1 if j else -1
            # sobe para a frente e para fora (abre os braços), desce esmagando à frente
            P.gira(g + "_a", X, -0.9 * max(0, sobe) - 0.35 * max(0, -sobe))
            P.gira(g + "_a", Y, sg * 0.35 * max(0, sobe))
            P.gira(g + "_b", X, -0.45 * max(0, sobe))
            P.gira(g + "_c", Z, sg * 0.45 * abre)
        P.gira("corpo", X, -0.12 * max(0, sobe) + 0.3 * max(0, -sobe))
        P.gira("torre_a", X, -0.04 * max(0, sobe) + 0.12 * max(0, -sobe))
        P.gira("torre_b", X, 0.06 * curva(t, [(0, 0), (GOLPE + 0.1, 0), (0.75, 1), (1, 0)]))
        P.move("raiz", (0, -0.05 * max(0, -sobe), -0.02 * max(0, -sobe)))
        for p in P_[:2] + P_[4:6]:
            p.ergue(P, -0.1 * max(0, -sobe))
        return P

    def dano(t):
        P = Pose()
        k = curva(t, [(0, 0), (0.2, 1), (1, 0)])
        P.move("raiz", (0, 0.04 * k, -0.03 * k))
        P.gira("corpo", X, -0.2 * k)
        P.gira("cabeca", X, -0.3 * k)
        for g in gar:
            P.gira(g + "_a", X, -0.5 * k)
            P.gira(g + "_b", X, -0.6 * k)
        P.gira("olho_torre_e", X, 0.6 * k)
        P.gira("olho_torre_d", X, 0.6 * k)
        P.gira("torre_b", X, 0.05 * curva(t, [(0, 0), (0.35, 1), (1, 0)]))
        return P

    def morrer(t):
        P = Pose()
        k = curva(t, [(0, 0), (0.5, 1), (1, 1)])
        tomba = curva(t, [(0, 0), (0.3, 0), (0.85, 1), (1, 1)])
        P.move("raiz", (0, 0, -0.16 * k))
        for i, p in enumerate(P_):
            p.ergue(P, 0.25 * k, dobra=-0.4 * k)
        for g in gar:
            P.gira(g + "_a", X, 0.3 * k)
        P.gira("corpo", Y, 0.35 * tomba)
        P.gira("torre_a", Y, 0.25 * tomba)
        P.gira("torre_b", Y, 0.1 * tomba)
        P.gira("olho_torre_e", X, 1.0 * k)
        P.gira("olho_torre_d", X, 1.0 * k)
        return P

    amostrar(arm, "parado", 72, parado)
    amostrar(arm, "andar", 40, andar)
    amostrar(arm, "atacar", 40, atacar, laco=False)
    amostrar(arm, "dano", 16, dano, laco=False)
    amostrar(arm, "morrer", 60, morrer, laco=False)


# ================================================================== BÍPEDES
# Peças de pose reaproveitadas por todos os bípedes (colossos, Brutos, Sentinela, Urso...).
LADOS = (("d", 1), ("e", -1))


def braco(P, lado, sg, frente=0.0, abre=0.0, cotovelo=0.0, pulso=0.0, gira=0.0):
    """frente: ergue o braço para a frente (rad); abre: afasta do corpo; cotovelo: dobra (+)."""
    a = f"braco_{lado}_a"
    P.gira(a, X, -frente)
    P.gira(a, Y, -sg * abre)
    P.gira(a, Z, sg * gira)
    P.gira(f"braco_{lado}_b", X, -cotovelo)
    P.gira(f"mao_{lado}", X, -pulso)


def perna(P, lado, coxa=0.0, joelho=0.0, pe=0.0, abre=0.0, sg=1):
    """coxa: perna para a frente (+); joelho: dobra (+, a canela vai para trás); pe: ponta para cima."""
    P.gira(f"perna_{lado}_a", X, -coxa)
    P.gira(f"perna_{lado}_a", Y, -sg * abre)
    P.gira(f"perna_{lado}_b", X, joelho)
    P.gira(f"pe_{lado}", X, -pe)


def tronco(P, frente=0.0, lado=0.0, giro=0.0, cabeca=0.0, peito=None):
    """frente: inclina para a frente (+); lado: tomba para +x (+); giro: vira em Z."""
    P.gira("coluna", X, frente * 0.5)
    P.gira("peito", X, frente * 0.5 if peito is None else peito)
    P.gira("coluna", Y, lado * 0.5)
    P.gira("peito", Y, lado * 0.5)
    P.gira("coluna", Z, giro * 0.5)
    P.gira("peito", Z, giro * 0.5)
    P.gira("cabeca", X, cabeca - frente * 0.4)


def passada(P, t, peso=1.0, passo=0.45, braco_bal=0.35, altura=1.0, curvado=0.08):
    """Ciclo de caminhada de um bípede. peso 0 (leve) a 1 (colosso): mais ginga e tranco."""
    for lado, sg in LADOS:
        f = t + (0.0 if sg > 0 else 0.5)
        c = math.sin(TAU * f)
        no_ar = max(0.0, math.sin(TAU * f + 0.6))
        perna(P, lado, coxa=passo * c, joelho=passo * 1.4 * no_ar + 0.08, pe=0.25 * no_ar - 0.1 * max(0, -c), sg=sg)
        braco(P, lado, sg, frente=-braco_bal * c, cotovelo=0.25 + 0.15 * max(0, -c), abre=0.08)
    bob = abs(math.cos(TAU * t))
    P.move("quadril", (0, 0, -altura * (0.012 + 0.012 * peso) * (1 - bob)))
    P.gira("quadril", Y, (0.05 + 0.06 * peso) * onda(t))
    P.gira("quadril", Z, 0.08 * onda(t))
    tronco(P, frente=curvado + 0.03 * bob, lado=-(0.03 + 0.05 * peso) * onda(t), giro=-0.1 * onda(t), cabeca=0.02 * onda(t, 2))


def respira(P, t, k=1.0, braco_abre=0.06):
    r = onda(t)
    P.move("quadril", (0, 0, -0.004 * k * (1 + r)))
    tronco(P, frente=0.03 * k + 0.015 * r * k, cabeca=0.03 * onda(t, 1, 0.3) * k)
    P.gira("cabeca", Z, 0.12 * onda(t, 0.5) * k)
    for lado, sg in LADOS:
        braco(P, lado, sg, frente=0.04 * r * k, abre=braco_abre + 0.02 * r * k, cotovelo=0.18)
        perna(P, lado, coxa=0.02 * k, joelho=0.05 + 0.03 * k * (1 + r) * 0.5, sg=sg)


def dano_bipede(t, P=None, k=1.0):
    P = P or Pose()
    a = curva(t, [(0, 0), (0.18, 1), (1, 0)])
    tronco(P, frente=-0.3 * a * k, cabeca=-0.35 * a * k)
    P.move("quadril", (0, 0.03 * a * k, -0.01 * a))
    for lado, sg in LADOS:
        braco(P, lado, sg, frente=0.3 * a, abre=0.25 * a, cotovelo=0.5 * a)
        perna(P, lado, joelho=0.2 * a, sg=sg)
    return P


def morte_bipede(t, para_tras=True):
    P = Pose()
    cede = curva(t, [(0, 0), (0.35, 1), (1, 1)])
    cai = curva(t, [(0, 0), (0.25, 0), (0.8, 1), (1, 1)])
    for lado, sg in LADOS:
        perna(P, lado, coxa=0.5 * cede, joelho=1.0 * cede - 0.6 * cai, sg=sg)
        braco(P, lado, sg, frente=0.5 * cede - 0.2 * cai, abre=0.6 * cai, cotovelo=0.4 * cede)
    tronco(P, frente=0.3 * cede - 0.2 * cai, cabeca=-0.4 * cai)
    P.move("quadril", (0, 0, -0.15 * cede))
    # a raiz gira em volta dos pés: tomba para trás (ou para a frente)
    P.gira("raiz", X, (-1.45 if para_tras else 1.45) * cai)
    P.move("raiz", (0, (0.1 if para_tras else -0.1) * cai, 0.0))
    return P


def bipede_basico(arm, peso, ataque, passo=0.42, braco_bal=0.35, curvado=0.08, quadros_andar=36,
                   especiais=None, morte_tras=True):
    amostrar(arm, "parado", 80, lambda t: (lambda P: (respira(P, t, 1.0), P)[1])(Pose()))
    amostrar(arm, "andar", quadros_andar, lambda t: (lambda P: (passada(P, t, peso, passo, braco_bal, curvado=curvado), P)[1])(Pose()))
    amostrar(arm, "atacar", 42, ataque, laco=False)
    amostrar(arm, "dano", 16, dano_bipede, laco=False)
    amostrar(arm, "morrer", 70, lambda t: morte_bipede(t, morte_tras), laco=False)
    for nome, (q, fn) in (especiais or {}).items():
        amostrar(arm, nome, q, fn, laco=False)


# ------------------------------------------------------------------ ECO-DE-PEDRA
# Gigante de pedra da Garganta dos Ecos. Anda curvado, arrastando os punhos, como uma rocha que se
# move: passos curtos e muito pesados, ombros que gingam.
#   atacar     : junta os dois punhos no alto e martela o chão à frente
#   arremessar : agacha, arranca um pedregulho do chão com as duas mãos, ergue e arremessa por cima
#   rugido     : (2,6 s) puxa o ar curvado, os braços se abrem devagar e o peito estufa; no fim, ruge
def anim_eco(arm):
    def ataque(t):
        P = Pose()
        sobe = curva(t, [(0, 0), (0.42, 1), (GOLPE, 1.05), (GOLPE + 0.06, -0.15), (0.85, -0.1), (1, 0)])
        bate = curva(t, [(0, 0), (GOLPE, 0), (GOLPE + 0.06, 1), (0.85, 1), (1, 0)])
        for lado, sg in LADOS:
            braco(P, lado, sg, frente=2.6 * max(0, sobe) + 1.2 * bate, abre=-0.15 * max(0, sobe), cotovelo=0.6 * max(0, sobe) + 0.1 * bate)
            perna(P, lado, coxa=0.15 * bate, joelho=0.35 * bate + 0.1 * max(0, sobe), sg=sg)
        tronco(P, frente=-0.25 * max(0, sobe) + 0.55 * bate, cabeca=0.2 * max(0, sobe))
        P.move("quadril", (0, -0.02 * bate, -0.04 * bate))
        return P

    def arremessar(t):
        P = Pose()
        agacha = curva(t, [(0, 0), (0.25, 1), (0.45, 0.2), (1, 0)])
        ergue = curva(t, [(0, 0), (0.25, 0), (0.55, 1), (0.68, 1), (0.76, -0.2), (1, 0)])
        joga = curva(t, [(0, 0), (0.68, 0), (0.76, 1), (0.9, 0.8), (1, 0)])
        for lado, sg in LADOS:
            braco(P, lado, sg, frente=1.0 * agacha + 2.7 * max(0, ergue) + 1.4 * joga, abre=0.1 - 0.12 * ergue,
                  cotovelo=0.3 * agacha + 0.9 * max(0, ergue) - 0.6 * joga)
            perna(P, lado, coxa=0.6 * agacha, joelho=1.1 * agacha, pe=-0.2 * agacha, sg=sg)
        tronco(P, frente=0.7 * agacha - 0.3 * max(0, ergue) + 0.5 * joga, cabeca=-0.2 * agacha + 0.3 * ergue)
        P.move("quadril", (0, 0.03 * agacha, -0.09 * agacha))
        return P

    def rugido(t):
        P = Pose()
        puxa = curva(t, [(0, 0), (0.15, 1), (0.8, 1), (0.86, 0), (1, 0)])
        ruge = curva(t, [(0, 0), (0.8, 0), (0.86, 1), (0.96, 1), (1, 0)])
        tremor = 0.02 * onda(t, 18) * puxa
        for lado, sg in LADOS:
            braco(P, lado, sg, frente=0.3 * puxa + 0.4 * ruge, abre=0.15 + 0.5 * t * puxa + 1.1 * ruge, cotovelo=0.7 * puxa + 0.2 * ruge)
            perna(P, lado, coxa=0.25 * puxa, joelho=0.5 * puxa + 0.2 * ruge, abre=0.1 * ruge, sg=sg)
        tronco(P, frente=0.45 * puxa - 0.35 * ruge + tremor, cabeca=-0.15 * puxa + 0.5 * ruge, peito=0.2 * puxa - 0.4 * ruge)
        P.move("quadril", (0, 0, -0.05 * puxa - 0.03 * ruge))
        return P

    bipede_basico(arm, peso=1.0, ataque=ataque, passo=0.36, braco_bal=0.25, curvado=0.18, quadros_andar=44,
                  especiais={"arremessar": (54, arremessar), "rugido": (78, rugido)})


# ------------------------------------------------------------------ SENTINELA DO SINO VELHO
# Guarda de pedra, disciplinada: anda ereta, em passo de marcha pesado, braços quase parados.
#   atacar  : gancho de direita (gira o tronco, o punho vem de lado)
#   badalar : (1,3 s até bater) ergue os dois punhos juntos bem alto e bate no chão como um badalo
def anim_sentinela(arm):
    def ataque(t):
        P = Pose()
        arma = curva(t, [(0, 0), (0.45, 1), (GOLPE, 1), (GOLPE + 0.07, -1), (0.85, -0.8), (1, 0)])
        tronco(P, frente=0.1 + 0.15 * max(0, -arma), giro=0.55 * arma, lado=0.05 * arma)
        braco(P, "d", 1, frente=0.6 + 0.9 * max(0, -arma), abre=0.9 * max(0, arma) + 0.2, cotovelo=1.3 * max(0, arma) + 0.25)
        braco(P, "e", -1, frente=0.5 * max(0, arma), cotovelo=0.9, abre=0.1)
        for lado, sg in LADOS:
            perna(P, lado, coxa=0.15 * sg * max(0, -arma), joelho=0.2, sg=sg)
        return P

    def badalar(t):
        P = Pose()
        sobe = curva(t, [(0, 0), (0.55, 1), (0.68, 1.05), (0.74, -0.2), (0.9, -0.2), (1, 0)])
        bate = curva(t, [(0, 0), (0.68, 0), (0.74, 1), (0.9, 1), (1, 0)])
        for lado, sg in LADOS:
            braco(P, lado, sg, frente=2.8 * max(0, sobe) + 1.5 * bate, abre=-0.25 * max(0, sobe) - 0.2 * bate, cotovelo=0.3 * max(0, sobe))
            perna(P, lado, coxa=0.3 * bate, joelho=0.6 * bate, abre=0.1 * bate, sg=sg)
        tronco(P, frente=-0.2 * max(0, sobe) + 0.7 * bate, cabeca=0.25 * max(0, sobe))
        P.move("quadril", (0, 0, -0.07 * bate + 0.01 * max(0, sobe)))
        return P

    bipede_basico(arm, peso=0.8, ataque=ataque, passo=0.34, braco_bal=0.12, curvado=0.02, quadros_andar=40,
                  especiais={"badalar": (60, badalar)})


# ------------------------------------------------------------------ ARAUTO DE FERRUGEM
# Arauto de lata enferrujada que anuncia o fim: marcha solene, o sino-maça balançando pendurado.
#   atacar  : ergue o sino-maça por cima do ombro e desce num golpe diagonal
#   badalar : levanta o sino no alto e o sacode (o toque desafinado que confunde)
def anim_arauto(arm):
    def ataque(t):
        P = Pose()
        sobe = curva(t, [(0, 0), (0.45, 1), (GOLPE, 1.05), (GOLPE + 0.07, -0.3), (0.85, -0.25), (1, 0)])
        bate = curva(t, [(0, 0), (GOLPE, 0), (GOLPE + 0.07, 1), (0.85, 1), (1, 0)])
        braco(P, "e", -1, frente=2.7 * max(0, sobe) + 1.0 * bate, abre=0.4 * max(0, sobe) - 0.3 * bate, cotovelo=0.9 * max(0, sobe))
        P.gira("maca", X, 0.6 * max(0, sobe) - 0.4 * bate)
        braco(P, "d", 1, frente=0.4 * sobe, abre=0.3, cotovelo=0.5)
        tronco(P, frente=-0.15 * max(0, sobe) + 0.4 * bate, giro=-0.35 * max(0, sobe) + 0.3 * bate, lado=0.1 * bate)
        for lado, sg in LADOS:
            perna(P, lado, coxa=-0.15 * sg * bate, joelho=0.15 + 0.15 * bate, sg=sg)
        return P

    def badalar(t):
        P = Pose()
        ergue = curva(t, [(0, 0), (0.25, 1), (0.85, 1), (1, 0)])
        sacode = math.sin(TAU * t * 6) * pulso(t, 0.55, 0.32)
        braco(P, "e", -1, frente=2.4 * ergue, abre=0.5 * ergue + 0.25 * sacode, cotovelo=0.5 * ergue)
        P.gira("maca", Y, 0.6 * sacode)
        P.gira("maca", X, 0.3 * ergue)
        braco(P, "d", 1, frente=0.6 * ergue, abre=0.8 * ergue, cotovelo=0.3)
        tronco(P, frente=-0.2 * ergue, cabeca=0.35 * ergue, lado=0.05 * sacode)
        return P

    def passada_arauto(t):
        P = Pose()
        passada(P, t, 0.6, 0.38, 0.18, curvado=0.0)
        P.gira("maca", X, 0.25 * onda(t, 1, 0.15))  # o sino balança atrasado
        P.gira("maca", Y, 0.12 * onda(t, 2))
        return P

    bipede_basico(arm, peso=0.6, ataque=ataque, passo=0.38, braco_bal=0.18, curvado=0.0, quadros_andar=40,
                  especiais={"badalar": (60, badalar)})
    # a marcha com o sino balançando substitui a passada comum
    arm.animation_data.nla_tracks.remove(arm.animation_data.nla_tracks["andar"])
    bpy.data.actions.remove(bpy.data.actions["andar"])
    amostrar(arm, "andar", 40, passada_arauto)


# ------------------------------------------------------------------ MÃE-LODO
# Mãe de todo o lodo do Charco: gingado mole de quem pesa muito, corpo que balança de um lado para
# o outro e braços compridos arrastando, pingando.
#   atacar  : abre os dois braços e fecha num tapão à frente (abraço de lama)
#   dividir : estremece inteira e se curva, soltando os filhotes
def anim_mae_lodo(arm):
    def ataque(t):
        P = Pose()
        abre = curva(t, [(0, 0), (0.45, 1), (GOLPE, 1), (GOLPE + 0.07, -0.2), (0.85, -0.2), (1, 0)])
        fecha = curva(t, [(0, 0), (GOLPE, 0), (GOLPE + 0.07, 1), (0.85, 1), (1, 0)])
        for lado, sg in LADOS:
            braco(P, lado, sg, frente=0.8 * max(0, abre) + 1.4 * fecha, abre=1.3 * max(0, abre) - 0.35 * fecha, cotovelo=0.3 * abre + 0.2 * fecha)
            perna(P, lado, joelho=0.15 + 0.25 * fecha, coxa=0.1 * fecha, sg=sg)
        tronco(P, frente=-0.2 * max(0, abre) + 0.45 * fecha, cabeca=0.2 * max(0, abre) - 0.1 * fecha)
        P.move("quadril", (0, 0, -0.03 * fecha))
        return P

    def dividir(t):
        P = Pose()
        k = curva(t, [(0, 0), (0.2, 1), (0.75, 1), (1, 0)])
        treme = onda(t, 14) * k
        tronco(P, frente=0.4 * k + 0.05 * treme, lado=0.08 * treme, cabeca=-0.2 * k)
        for lado, sg in LADOS:
            braco(P, lado, sg, frente=0.3 * k, abre=0.6 * k + 0.1 * treme, cotovelo=0.6 * k)
            perna(P, lado, coxa=0.2 * k, joelho=0.4 * k, sg=sg)
        P.move("quadril", (0.01 * treme, 0, -0.05 * k))
        return P

    def gingado(t):
        P = Pose()
        passada(P, t, 1.0, 0.3, 0.2, curvado=0.12)
        P.gira("quadril", Y, 0.08 * onda(t))  # ginga a mais, de pato
        for lado, sg in LADOS:
            braco(P, lado, sg, abre=0.15, frente=0.1 * onda(t, 1, 0.3 if sg > 0 else 0.8))
        return P

    bipede_basico(arm, peso=1.0, ataque=ataque, passo=0.3, braco_bal=0.2, curvado=0.12, quadros_andar=44,
                  especiais={"dividir": (50, dividir)}, morte_tras=False)
    arm.animation_data.nla_tracks.remove(arm.animation_data.nla_tracks["andar"])
    bpy.data.actions.remove(bpy.data.actions["andar"])
    amostrar(arm, "andar", 44, gingado)


# ------------------------------------------------------------------ TECELÃO DE CINZA
# Tecelão de pé sobre seis patas de aranha, sempre tecendo: os quatro braços giram os fusos em
# círculos defasados, como quem fia. Anda deslizando, com o tronco quase parado sobre as patas.
#   atacar  : empina para trás nas patas de trás, ergue os quatro braços e crava os fusos à frente
#   invocar : abre os braços, puxa os fios para si com força duas vezes (chama os Enfumados)
def anim_tecelao(arm):
    P_ = pernas(arm, "pata", n=3)

    def tece(P, t, k=1.0, vel=1):
        for lado, sg in LADOS:
            for i in (1, 2):
                f = vel * t + 0.25 * i + (0.5 if sg < 0 else 0)
                a = f"braco{i}_{lado}_a"
                P.gira(a, X, -0.25 * k * math.sin(TAU * f))
                P.gira(a, Y, -sg * 0.15 * k * math.cos(TAU * f))
                P.gira(f"braco{i}_{lado}_b", X, -0.3 * k * math.cos(TAU * f))

    def parado(t):
        P = Pose()
        tece(P, t, 1.0, 2)
        P.gira("coluna", Y, 0.03 * onda(t))
        P.gira("cabeca", Z, 0.2 * onda(t, 1, 0.2))
        P.gira("cabeca", Y, 0.08 * onda(t, 1))
        P.gira("tear", Z, 0.05 * onda(t))
        for i, p in enumerate(P_):
            p.ergue(P, 0.08 * max(0.0, onda(t, 2, i / 6)) ** 6)
        return P

    def andar(t):
        P = Pose()
        for p in P_:
            p.passo(P, t, ergue=0.3, avanco=0.32, dobra=0.3)
        P.move("raiz", (0, 0, 0.006 * abs(onda(t, 2))))
        P.gira("corpo", Y, 0.03 * onda(t))
        P.gira("coluna", Y, -0.03 * onda(t))
        P.gira("coluna", X, 0.06)
        tece(P, t, 0.6, 1)
        return P

    def ataque(t):
        P = Pose()
        sobe = curva(t, [(0, 0), (0.45, 1), (GOLPE, 1.05), (GOLPE + 0.06, -0.4), (0.85, -0.3), (1, 0)])
        for p in P_[:1] + P_[3:4]:
            p.ergue(P, 0.4 * max(0, sobe))
        P.gira("corpo", X, -0.18 * max(0, sobe) + 0.15 * max(0, -sobe))
        P.gira("coluna", X, -0.12 * max(0, sobe) + 0.35 * max(0, -sobe))
        P.gira("peito", X, 0.2 * max(0, -sobe))
        for lado, sg in LADOS:
            for i in (1, 2):
                P.gira(f"braco{i}_{lado}_a", X, -1.3 * max(0, sobe) - 0.9 * max(0, -sobe))
                P.gira(f"braco{i}_{lado}_a", Y, -sg * 0.25 * max(0, sobe))
                P.gira(f"braco{i}_{lado}_b", X, -0.6 * max(0, sobe) + 0.3 * max(0, -sobe))
        return P

    def invocar(t):
        P = Pose()
        abre = curva(t, [(0, 0), (0.25, 1), (0.4, 0.2), (0.55, 1), (0.7, 0.1), (1, 0)])
        for lado, sg in LADOS:
            for i in (1, 2):
                P.gira(f"braco{i}_{lado}_a", Y, -sg * 0.7 * abre)
                P.gira(f"braco{i}_{lado}_a", X, -0.4 * (1 - abre) * curva(t, [(0, 0), (0.2, 1), (0.9, 1), (1, 0)]))
                P.gira(f"braco{i}_{lado}_b", X, -0.7 * (1 - abre))
        P.gira("coluna", X, -0.15 * abre)
        P.gira("cabeca", X, -0.3 * abre)
        P.gira("tear", X, -0.1 * abre)
        return P

    def dano(t):
        P = Pose()
        k = curva(t, [(0, 0), (0.18, 1), (1, 0)])
        P.gira("coluna", X, -0.25 * k)
        P.gira("cabeca", X, -0.3 * k)
        for lado, sg in LADOS:
            for i in (1, 2):
                P.gira(f"braco{i}_{lado}_a", Y, -sg * 0.4 * k)
        return P

    def morrer(t):
        P = Pose()
        cede = curva(t, [(0, 0), (0.4, 1), (1, 1)])
        cai = curva(t, [(0, 0), (0.3, 0), (0.85, 1), (1, 1)])
        for p in P_:
            p.ergue(P, 0.5 * cede, dobra=-0.5 * cede)
        P.move("raiz", (0, 0, -0.12 * cede))
        P.gira("raiz", X, 1.3 * cai)
        P.move("raiz", (0, -0.05 * cai, 0))
        for lado, sg in LADOS:
            for i in (1, 2):
                P.gira(f"braco{i}_{lado}_a", Y, -sg * 0.8 * cai)
        P.gira("cabeca", X, 0.4 * cai)
        return P

    amostrar(arm, "parado", 60, parado)
    amostrar(arm, "andar", 32, andar)
    amostrar(arm, "atacar", 40, ataque, laco=False)
    amostrar(arm, "dano", 16, dano, laco=False)
    amostrar(arm, "morrer", 66, morrer, laco=False)
    amostrar(arm, "invocar", 54, invocar, laco=False)


# ------------------------------------------------------------------ O SILÊNCIO
# Manto vazio que flutua um palmo acima do chão. Nunca pisa: sobe e desce devagar, a barra do manto
# ondula como fumaça e as mãos compridas pairam à frente. Ao avançar, inclina e o manto escorre
# para trás.
#   atacar : abre os braços e o manto como asas (o capuz sobe) e fecha num abraço à frente
MANTO = ("f", "t", "e", "d")


def manto(P, t, k=1.0, arrasto=0.0, vel=1):
    # cada aba ondula com fase própria; "arrasto" puxa todas para trás (andando)
    for i, n in enumerate(MANTO):
        eixo = X if n in ("e", "d") else Y
        sg = 1 if n in ("d", "f") else -1
        for j, seg in enumerate("abc"):
            f = vel * t + 0.25 * i + 0.15 * j
            P.gira(f"manto_{n}_{seg}", eixo, 0.12 * k * math.sin(TAU * f) * (j + 1) / 2)
            P.gira(f"manto_{n}_{seg}", Y if eixo is X else X, sg * 0.08 * k * math.cos(TAU * f))
        P.gira(f"manto_{n}_a", X, -0.35 * arrasto)
        P.gira(f"manto_{n}_b", X, -0.2 * arrasto)


def anim_silencio(arm):
    def mãos(P, t, frente=0.35, abre=0.1):
        for lado, sg in LADOS:
            braco(P, lado, sg, frente=frente + 0.06 * onda(t, 1, 0.3 if sg > 0 else 0.6), abre=abre, cotovelo=0.45 + 0.05 * onda(t))
            P.gira(f"mao_{lado}", X, -0.2 * onda(t, 1, 0.1))

    def parado(t):
        P = Pose()
        P.move("raiz", (0, 0, 0.012 * onda(t)))
        manto(P, t, 1.0, 0.0, 1)
        mãos(P, t)
        P.gira("coluna", X, 0.05 + 0.02 * onda(t, 1, 0.2))
        P.gira("cabeca", Z, 0.25 * onda(t, 0.5))
        P.gira("cabeca", X, 0.1)
        return P

    def andar(t):
        P = Pose()
        P.move("raiz", (0, 0, 0.01 * onda(t, 2)))
        manto(P, t, 1.3, 1.0, 2)
        mãos(P, t, frente=0.15, abre=0.15)
        P.gira("quadril", X, 0.15)
        P.gira("coluna", X, 0.08)
        P.gira("peito", Y, 0.04 * onda(t))
        return P

    def ataque(t):
        P = Pose()
        abre = curva(t, [(0, 0), (0.45, 1), (GOLPE, 1.05), (GOLPE + 0.08, -0.2), (0.85, -0.2), (1, 0)])
        fecha = curva(t, [(0, 0), (GOLPE, 0), (GOLPE + 0.08, 1), (0.85, 1), (1, 0)])
        manto(P, t, 1.0 + 2.0 * max(0, abre), -0.6 * max(0, abre) + 0.6 * fecha, 2)
        for lado, sg in LADOS:
            braco(P, lado, sg, frente=0.6 * max(0, abre) + 1.4 * fecha, abre=1.4 * max(0, abre) - 0.4 * fecha, cotovelo=0.2 + 0.4 * fecha)
        P.gira("coluna", X, -0.2 * max(0, abre) + 0.35 * fecha)
        P.gira("cabeca", X, -0.3 * max(0, abre) + 0.2 * fecha)
        P.move("raiz", (0, -0.04 * fecha, 0.05 * max(0, abre)))
        return P

    def dano(t):
        P = Pose()
        k = curva(t, [(0, 0), (0.18, 1), (1, 0)])
        manto(P, t, 1.0 + k, 0.5 * k)
        P.gira("coluna", X, -0.25 * k)
        P.gira("cabeca", X, -0.35 * k)
        P.move("raiz", (0, 0.04 * k, 0.02 * k))
        mãos(P, t, frente=0.35 + 0.4 * k, abre=0.1 + 0.4 * k)
        return P

    def morrer(t):
        P = Pose()
        k = curva(t, [(0, 0), (0.7, 1), (1, 1)])
        # o manto se esvazia: desaba sobre si mesmo e as abas se espalham no chão
        P.move("raiz", (0, 0, -0.25 * k))
        for n in MANTO:
            sg = 1 if n in ("d", "f") else -1
            eixo = Y if n in ("e", "d") else X
            P.gira(f"manto_{n}_a", eixo, (1 if n in ("e", "t") else -1) * 0.9 * k)
        P.gira("coluna", X, 0.6 * k)
        P.gira("peito", X, 0.4 * k)
        P.gira("cabeca", X, 0.5 * k)
        for lado, sg in LADOS:
            braco(P, lado, sg, frente=0.2 * k, abre=0.6 * k, cotovelo=0.2)
        return P

    amostrar(arm, "parado", 90, parado)
    amostrar(arm, "andar", 48, andar)
    amostrar(arm, "atacar", 40, ataque, laco=False)
    amostrar(arm, "dano", 16, dano, laco=False)
    amostrar(arm, "morrer", 70, morrer, laco=False)


# ------------------------------------------------------------------ MOBS BÍPEDES
def golpe_marreta(t):
    """Dois punhos juntos por cima da cabeça e martela à frente (Bruto, Bruto Brasa-Negra)."""
    P = Pose()
    sobe = curva(t, [(0, 0), (0.45, 1), (GOLPE, 1.05), (GOLPE + 0.06, -0.15), (0.85, -0.1), (1, 0)])
    bate = curva(t, [(0, 0), (GOLPE, 0), (GOLPE + 0.06, 1), (0.85, 1), (1, 0)])
    for lado, sg in LADOS:
        braco(P, lado, sg, frente=2.5 * max(0, sobe) + 1.2 * bate, abre=-0.2 * max(0, sobe), cotovelo=0.7 * max(0, sobe))
        perna(P, lado, joelho=0.3 * bate + 0.1, coxa=0.1 * bate, sg=sg)
    tronco(P, frente=-0.25 * max(0, sobe) + 0.5 * bate, cabeca=0.2 * max(0, sobe))
    P.move("quadril", (0, 0, -0.03 * bate))
    return P


def golpe_soco(lado_soco="d", gancho=False, arma=False):
    """Soco ou golpe de lado com um braço (Capitão, Escória com o balde, Urso)."""
    sgs = 1 if lado_soco == "d" else -1
    outro = "e" if lado_soco == "d" else "d"

    def fn(t):
        P = Pose()
        arma_ = curva(t, [(0, 0), (0.45, 1), (GOLPE, 1), (GOLPE + 0.07, -1), (0.85, -0.8), (1, 0)])
        tronco(P, frente=0.08 + 0.2 * max(0, -arma_), giro=sgs * 0.5 * arma_)
        if gancho:
            braco(P, lado_soco, sgs, frente=0.6 + 0.9 * max(0, -arma_), abre=0.9 * max(0, arma_) + 0.2, cotovelo=1.3 * max(0, arma_) + 0.25)
        else:
            # de cima para baixo, como quem bate com um balde ou uma clava
            braco(P, lado_soco, sgs, frente=2.2 * max(0, arma_) + 1.0 * max(0, -arma_), abre=0.4 * max(0, arma_), cotovelo=0.8 * max(0, arma_))
        braco(P, outro, -sgs, frente=0.3 + 0.3 * max(0, arma_), cotovelo=0.8, abre=0.15)
        for lado, sg in LADOS:
            perna(P, lado, coxa=0.2 * sg * sgs * max(0, -arma_), joelho=0.2, sg=sg)
        return P
    return fn


def golpe_bote(t):
    """Avança o corpo e agarra com as duas mãos (Pavio) ou cospe (Cuspidor): cabeça para a frente."""
    P = Pose()
    recua = curva(t, [(0, 0), (0.45, 1), (GOLPE, 1), (GOLPE + 0.06, 0), (1, 0)])
    vai = curva(t, [(0, 0), (GOLPE, 0), (GOLPE + 0.06, 1), (0.8, 1), (1, 0)])
    tronco(P, frente=-0.25 * recua + 0.5 * vai, cabeca=0.3 * vai - 0.15 * recua)
    for lado, sg in LADOS:
        braco(P, lado, sg, frente=0.3 * recua + 1.4 * vai, abre=0.5 * recua - 0.1 * vai, cotovelo=0.9 * recua + 0.1 * vai)
        perna(P, lado, coxa=0.25 * vai * sg, joelho=0.25 * recua + 0.15 * vai, sg=sg)
    P.move("quadril", (0, -0.04 * vai, -0.02 * recua))
    return P


def golpe_asas(t):
    """Guardião: abre as asas no alto e fecha nas garras, com bote."""
    P = golpe_bote(t)
    abre = curva(t, [(0, 0), (0.45, 1), (GOLPE, 1), (GOLPE + 0.06, -0.3), (1, 0)])
    for lado, sg in LADOS:
        braco(P, lado, sg, abre=1.0 * abre, frente=0.8 * max(0, abre))
        P.gira(f"orelha_{lado}", X, 0.4 * max(0, abre))
    return P


MOBS_BIPEDES = {
    # arquivo: (ataque, peso, passo, balanço dos braços, curvado, quadros da passada)
    "ini_bruto": (golpe_marreta, 0.8, 0.42, 0.3, 0.15, 32),
    "ini_bruto_negro": (golpe_marreta, 1.0, 0.4, 0.25, 0.15, 36),
    "ini_pavio": (golpe_bote, 0.2, 0.34, 0.15, 0.1, 28),
    "ini_guardiao": (golpe_asas, 0.5, 0.36, 0.12, 0.1, 30),
    "ini_cuspidor": (golpe_bote, 0.5, 0.3, 0.3, 0.0, 26),
    "acp_chefinho": (golpe_soco("d", gancho=True), 0.7, 0.4, 0.3, 0.1, 30),
    "fen_escoria": (golpe_soco("e"), 0.8, 0.38, 0.25, 0.12, 34),
    "fau_urso_cinza": (golpe_marreta, 0.9, 0.34, 0.3, 0.12, 30),
}


def anim_mob_bipede(arquivo):
    ataque, peso, passo, bal, curvado, q = MOBS_BIPEDES[arquivo]

    def fn(arm):
        bipede_basico(arm, peso=peso, ataque=ataque, passo=passo, braco_bal=bal, curvado=curvado, quadros_andar=q)
    return fn


# ------------------------------------------------------------------ QUADRÚPEDES (fauna, Brasalisco)
# Trote em pares diagonais (frente-direita com trás-esquerda), lombo que sobe e desce, cabeça que
# acompanha a passada e rabo que abana. Parado: pasta ou fareja, olha de lado, mexe o rabo.
#   atacar : cada bicho do seu jeito (cabeçada do carneiro/potro/javali, cuspe da lhama, mordida
#            do lobo e do Brasalisco)
#   morrer : as patas cedem e ele tomba de lado
def pata_q(P, nome, frente=0.0, dobra=0.0, traseira=False):
    """frente: pata para a frente (+); dobra: dobra o joelho (a de trás dobra ao contrário)."""
    P.gira(nome + "_a", X, -frente)
    P.gira(nome + "_b", X, (-dobra if traseira else dobra))
    P.gira(nome + "_c", X, (dobra * 0.6 if traseira else -dobra * 0.6))


def trote(P, t, passo=0.35, ergue=0.5, cab=0.08, rabo=0.3):
    for fr, lado, fase in (("1", "d", 0.0), ("2", "e", 0.0), ("1", "e", 0.5), ("2", "d", 0.5)):
        f = t + fase
        c = math.sin(TAU * f)
        no_ar = max(0.0, math.sin(TAU * f + 0.7))
        pata_q(P, f"pata{fr}_{lado}", frente=passo * c, dobra=ergue * no_ar, traseira=fr == "2")
    P.move("quadril", (0, 0, 0.012 * abs(onda(t, 2))))
    P.gira("quadril", Y, 0.03 * onda(t))
    P.gira("peito", X, 0.03 * onda(t, 2))
    P.gira("pescoco", X, cab * onda(t, 2, 0.1))
    P.gira("cabeca", X, -cab * 0.5 * onda(t, 2, 0.2))
    if rabo:
        for i, seg in enumerate("ab"):
            P.gira(f"rabo_{seg}", Z, rabo * (0.5 + 0.5 * i) * onda(t, 2, 0.15 * i))


def anim_quadrupede(ataque="mordida", passo=0.35, quadros=24):
    def fn(arm):
        tem_rabo = "rabo_a" in arm.pose.bones

        def parado(t):
            P = Pose()
            baixa = curva(t, [(0, 0), (0.2, 1), (0.55, 1), (0.7, 0), (1, 0)])
            P.gira("pescoco", X, 0.55 * baixa)
            P.gira("cabeca", X, 0.2 * baixa + 0.08 * onda(t, 6) * baixa)
            P.gira("cabeca", Z, 0.3 * pulso(t, 0.85, 0.12))
            P.move("quadril", (0, 0, 0.004 * onda(t, 2)))
            P.gira("peito", X, 0.02 * onda(t, 2))
            if tem_rabo:
                P.gira("rabo_a", Z, 0.35 * onda(t, 3))
                P.gira("rabo_b", Z, 0.4 * onda(t, 3, 0.15))
            return P

        def andar(t):
            P = Pose()
            trote(P, t, passo, 0.55, 0.08, 0.3 if tem_rabo else 0)
            return P

        def atacar(t):
            P = Pose()
            prep = curva(t, [(0, 0), (0.45, 1), (GOLPE, 1), (GOLPE + 0.06, 0), (1, 0)])
            vai = curva(t, [(0, 0), (GOLPE, 0), (GOLPE + 0.06, 1), (0.8, 1), (1, 0)])
            if ataque == "cabecada":
                P.gira("pescoco", X, 0.5 * prep + 0.4 * vai)
                P.gira("cabeca", X, 0.3 * prep - 0.2 * vai)
                P.move("quadril", (0, 0.04 * prep - 0.08 * vai, -0.01 * prep))
                for lado in ("d", "e"):
                    pata_q(P, f"pata1_{lado}", frente=-0.25 * prep + 0.3 * vai)
                    pata_q(P, f"pata2_{lado}", frente=0.25 * prep - 0.35 * vai, dobra=0.3 * prep, traseira=True)
            elif ataque == "coice":
                P.gira("quadril", X, -0.15 * prep)
                P.gira("pescoco", X, -0.4 * prep + 0.5 * vai)
                P.gira("cabeca", X, -0.3 * prep + 0.2 * vai)
                for lado in ("d", "e"):
                    pata_q(P, f"pata1_{lado}", frente=0.3 * prep, dobra=0.6 * prep)
            else:
                P.gira("quadril", X, 0.1 * prep - 0.12 * vai)
                P.gira("pescoco", X, 0.25 * prep - 0.2 * vai)
                P.gira("cabeca", X, -0.35 * vai)
                P.move("quadril", (0, -0.1 * vai, -0.03 * prep + 0.04 * vai))
                for lado in ("d", "e"):
                    pata_q(P, f"pata1_{lado}", frente=0.5 * vai, dobra=0.4 * prep)
                    pata_q(P, f"pata2_{lado}", frente=0.2 * prep - 0.4 * vai, dobra=0.5 * prep, traseira=True)
            if tem_rabo:
                P.gira("rabo_a", X, -0.4 * prep)
            return P

        def dano(t):
            P = Pose()
            k = curva(t, [(0, 0), (0.18, 1), (1, 0)])
            P.move("quadril", (0, 0.04 * k, 0))
            P.gira("pescoco", X, -0.3 * k)
            P.gira("cabeca", Z, 0.2 * k)
            for lado in ("d", "e"):
                pata_q(P, f"pata1_{lado}", frente=-0.2 * k, dobra=0.2 * k)
            return P

        def morrer(t):
            P = Pose()
            cede = curva(t, [(0, 0), (0.4, 1), (1, 1)])
            tomba = curva(t, [(0, 0), (0.3, 0), (0.8, 1), (1, 1)])
            for fr in "12":
                for lado in ("d", "e"):
                    pata_q(P, f"pata{fr}_{lado}", frente=0.2 * (1 if fr == "1" else -1) * cede, dobra=0.8 * cede, traseira=fr == "2")
            P.move("raiz", (0, 0, -0.04 * cede))
            P.gira("raiz", Y, 1.35 * tomba)
            P.gira("pescoco", X, 0.3 * tomba)
            return P

        amostrar(arm, "parado", 90, parado)
        amostrar(arm, "andar", quadros, andar)
        amostrar(arm, "atacar", 36, atacar, laco=False)
        amostrar(arm, "dano", 16, dano, laco=False)
        amostrar(arm, "morrer", 50, morrer, laco=False)
    return fn


QUADRUPEDES = {
    "fau_carneiro": ("cabecada", 0.35, 22),
    "fau_potro": ("cabecada", 0.4, 22),
    "fau_javali": ("cabecada", 0.38, 18),
    "fau_lhama": ("coice", 0.35, 24),
    "fau_lobo": ("mordida", 0.42, 18),
    "bic_brasalisco": ("mordida", 0.38, 20),
}


# ------------------------------------------------------------------ PATAS EM VOLTA DO CORPO
# Rastejante: caldeirão de bolhas sobre seis patinhas; corre aos tropeços e a boca abre e fecha.
# Escorpião de Sal-Gema: oito patas em onda, pinças abrindo e o rabo sempre armado; ataca com o
# ferrão por cima do corpo.
def anim_radial(tipo):
    def fn(arm):
        P_ = pernas(arm, "pata", n=4)
        ossos = arm.pose.bones

        def extras(P, t, k_atq=0.0, recolhe=0.0):
            if "boca" in ossos:
                P.gira("boca", X, -0.15 * max(0, onda(t, 2)) - 0.5 * k_atq)
            if "rabo_a" in ossos:
                for i, s_ in enumerate("abcde"):
                    P.gira(f"rabo_{s_}", X, 0.05 * onda(t, 1, 0.1 * i) - 0.25 * k_atq * (1 if i < 2 else -0.6) + 0.2 * recolhe)
            for lado, sg in LADOS:
                if f"pinca_{lado}_a" in ossos:
                    P.gira(f"pinca_{lado}_a", X, -0.1 * onda(t, 1, 0.3 * sg) - 0.4 * k_atq)
                    P.gira(f"pinca_{lado}_c", Z, sg * 0.25 * max(0, onda(t, 2)))

        def parado(t):
            P = Pose()
            P.move("raiz", (0, 0, 0.008 * onda(t)))
            for i, p in enumerate(P_):
                p.ergue(P, 0.12 * max(0.0, onda(t, 2, i / 6)) ** 6)
            extras(P, t)
            return P

        def andar(t):
            P = Pose()
            for p in P_:
                p.passo(P, t, ergue=0.4, avanco=0.3, dobra=0.3)
            P.move("raiz", (0, 0, 0.015 * abs(onda(t, 2))))
            P.gira("corpo", Y, 0.05 * onda(t))
            extras(P, t)
            return P

        def atacar(t):
            P = Pose()
            prep = curva(t, [(0, 0), (0.45, 1), (GOLPE, 1), (GOLPE + 0.06, 0), (1, 0)])
            vai = curva(t, [(0, 0), (GOLPE, 0), (GOLPE + 0.06, 1), (0.8, 1), (1, 0)])
            P.gira("corpo", X, -0.2 * prep + 0.25 * vai)
            P.move("raiz", (0, -0.08 * vai, 0.03 * prep))
            for p in P_:
                if p.dir.y < 0:  # patas da frente sobem no preparo
                    p.ergue(P, 0.5 * prep)
            extras(P, t, k_atq=prep - 0.5 * vai, recolhe=vai)
            return P

        def dano(t):
            P = Pose()
            k = curva(t, [(0, 0), (0.18, 1), (1, 0)])
            P.move("raiz", (0, 0.04 * k, 0.03 * k))
            for p in P_:
                p.ergue(P, 0.25 * k)
            return P

        def morrer(t):
            P = Pose()
            k = curva(t, [(0, 0), (0.6, 1), (1, 1)])
            # vira de barriga para cima com as patas encolhidas
            P.gira("raiz", Y, 2.6 * curva(t, [(0, 0), (0.2, 0), (0.7, 1), (1, 1)]))
            P.move("raiz", (0, 0, 0.15 * pulso(t, 0.45, 0.3)))
            for p in P_:
                p.ergue(P, 0.6 * k, dobra=0.8 * k)
            return P

        amostrar(arm, "parado", 60, parado)
        amostrar(arm, "andar", 20 if tipo == "rastejante" else 28, andar)
        amostrar(arm, "atacar", 36, atacar, laco=False)
        amostrar(arm, "dano", 14, dano, laco=False)
        amostrar(arm, "morrer", 50, morrer, laco=False)
    return fn


# ------------------------------------------------------------------ ASA-FULIGEM
# Morcego de fuligem: sempre no ar, batendo as asas (o jogo sobe e desce o corpo); ataca dando um
# rasante com as garras à frente.
def anim_asa(arm):
    def bate(P, t, n, amp=0.6):
        for lado, sg in LADOS:
            a = math.sin(TAU * t * n)
            P.gira(f"asa_{lado}_a", Y, sg * amp * a)
            P.gira(f"asa_{lado}_b", Y, sg * amp * 0.5 * math.sin(TAU * t * n - 0.6))
            P.gira(f"asa_{lado}_c", Y, sg * amp * 0.4 * math.sin(TAU * t * n - 1.1))
        for i, s_ in enumerate("abc"):
            if f"rabo_{s_}" in arm.pose.bones:
                P.gira(f"rabo_{s_}", X, 0.15 * math.sin(TAU * t * n - 0.5 * i))
        for lado in ("d", "e"):
            if f"perna_{lado}_a" in arm.pose.bones:
                P.gira(f"perna_{lado}_a", X, 0.3 + 0.1 * math.sin(TAU * t * n))

    def parado(t):
        P = Pose()
        bate(P, t, 3, 0.5)
        P.move("raiz", (0, 0, 0.02 * onda(t, 3, -0.2)))
        return P

    def andar(t):
        P = Pose()
        bate(P, t, 2, 0.7)
        P.gira("corpo", X, 0.25)
        P.move("raiz", (0, 0, 0.025 * onda(t, 2, -0.2)))
        return P

    def atacar(t):
        P = Pose()
        prep = curva(t, [(0, 0), (0.45, 1), (GOLPE, 1), (GOLPE + 0.06, 0), (1, 0)])
        vai = curva(t, [(0, 0), (GOLPE, 0), (GOLPE + 0.06, 1), (0.8, 1), (1, 0)])
        bate(P, t, 2, 0.4 * (1 - prep))
        for lado, sg in LADOS:
            P.gira(f"asa_{lado}_a", Y, -sg * 0.9 * prep + sg * 0.4 * vai)  # abre bem alto e fecha
            if f"perna_{lado}_a" in arm.pose.bones:
                P.gira(f"perna_{lado}_a", X, -1.0 * vai)
        P.gira("corpo", X, -0.3 * prep + 0.5 * vai)
        P.move("raiz", (0, -0.12 * vai, 0.06 * prep - 0.06 * vai))
        return P

    def dano(t):
        P = Pose()
        k = curva(t, [(0, 0), (0.18, 1), (1, 0)])
        bate(P, t, 2, 0.3)
        P.gira("corpo", X, -0.4 * k)
        P.move("raiz", (0, 0.05 * k, 0.03 * k))
        return P

    def morrer(t):
        P = Pose()
        k = curva(t, [(0, 0), (0.5, 1), (1, 1)])
        for lado, sg in LADOS:
            P.gira(f"asa_{lado}_a", Y, sg * 1.0 * k)
            P.gira(f"asa_{lado}_b", Y, sg * 0.8 * k)
        P.gira("raiz", X, -1.3 * k)
        return P

    amostrar(arm, "parado", 30, parado)
    amostrar(arm, "andar", 30, andar)
    amostrar(arm, "atacar", 36, atacar, laco=False)
    amostrar(arm, "dano", 14, dano, laco=False)
    amostrar(arm, "morrer", 40, morrer, laco=False)


# ------------------------------------------------------------------ VULTO
# Fumaça em forma de gente: o corpo todo ondula como chama de vela, mais na base; ao atacar,
# estica-se para trás e chicoteia para a frente.
def anim_vulto(arm):
    segs = "abcde"

    def onda_corpo(P, t, amp=1.0, inclina=0.0, n=1):
        for i, s_ in enumerate(segs):
            k = (len(segs) - i) / len(segs)
            P.gira(f"fumaca_{s_}", Y, 0.08 * amp * k * math.sin(TAU * (n * t - 0.12 * i)))
            P.gira(f"fumaca_{s_}", X, 0.05 * amp * k * math.cos(TAU * (n * t - 0.1 * i)) + inclina / len(segs))

    def parado(t):
        P = Pose()
        onda_corpo(P, t, 1.0, 0.0, 1)
        return P

    def andar(t):
        P = Pose()
        onda_corpo(P, t, 1.4, 0.35, 2)
        return P

    def atacar(t):
        P = Pose()
        prep = curva(t, [(0, 0), (0.45, 1), (GOLPE, 1), (GOLPE + 0.06, 0), (1, 0)])
        vai = curva(t, [(0, 0), (GOLPE, 0), (GOLPE + 0.06, 1), (0.8, 1), (1, 0)])
        onda_corpo(P, t, 0.6, -0.6 * prep + 1.0 * vai, 2)
        return P

    def dano(t):
        P = Pose()
        k = curva(t, [(0, 0), (0.18, 1), (1, 0)])
        onda_corpo(P, t, 1.0 + 2 * k, -0.5 * k, 3)
        return P

    def morrer(t):
        P = Pose()
        k = curva(t, [(0, 0), (1, 1)])
        onda_corpo(P, t, 2.0 * (1 - k), 0.8 * k, 3)
        P.move("raiz", (0, 0, -0.4 * k))
        return P

    amostrar(arm, "parado", 60, parado)
    amostrar(arm, "andar", 40, andar)
    amostrar(arm, "atacar", 36, atacar, laco=False)
    amostrar(arm, "dano", 14, dano, laco=False)
    amostrar(arm, "morrer", 50, morrer, laco=False)


def anim_besouro(arm):
    # anda pesado, o casco de raízes balançando; ataca com as duas garrinhas e uma cabeçada
    bipede_basico(arm, peso=0.9, ataque=golpe_bote, passo=0.34, braco_bal=0.2, curvado=0.2, quadros_andar=30)


# ================================================================== registro
# arquivo do Tripo -> função do esqueleto (rig_criaturas.py) e das animações (este arquivo)
CRIATURAS = {
    "col_carapacu": {"rig": rig_carapacu, "anim": anim_carapacu},
    "col_eco": {"rig": rig_eco, "anim": anim_eco,
                "fotos": {"andar": [0, 0.25], "atacar": [0.42, 0.62], "arremessar": [0.25, 0.6, 0.78], "rugido": [0.5, 0.9]}},
    "che_sentinela": {"rig": rig_sentinela, "anim": anim_sentinela,
                      "fotos": {"andar": [0.25], "atacar": [0.45, 0.62], "badalar": [0.6, 0.8]}},
    "col_arauto": {"rig": rig_arauto, "anim": anim_arauto,
                   "fotos": {"andar": [0.25], "atacar": [0.45, 0.62], "badalar": [0.5]}},
    "col_tecelao": {"rig": rig_tecelao, "anim": anim_tecelao,
                    "fotos": {"parado": [0, 0.25], "andar": [0.25], "atacar": [0.45, 0.62], "invocar": [0.25]}},
    "col_silencio": {"rig": rig_silencio, "anim": anim_silencio,
                     "fotos": {"parado": [0.25], "andar": [0.25], "atacar": [0.45, 0.65], "morrer": [1.0]}},
    "col_mae_lodo": {"rig": rig_mae_lodo, "anim": anim_mae_lodo,
                     "fotos": {"andar": [0.25], "atacar": [0.45, 0.62], "dividir": [0.5]}},
}
CRIATURAS.update({
    "ini_rastejante": {"rig": rig_rastejante, "anim": anim_radial("rastejante")},
    "fen_escorpiao_sal": {"rig": rig_escorpiao, "anim": anim_radial("escorpiao")},
    "fen_besouro_raiz": {"rig": rig_besouro, "anim": anim_besouro},
    "ini_asa": {"rig": rig_asa, "anim": anim_asa},
    "ini_vulto": {"rig": rig_vulto, "anim": anim_vulto},
})
for _a, (_at, _ps, _q) in QUADRUPEDES.items():
    CRIATURAS[_a] = {"rig": rig_quadrupede, "anim": anim_quadrupede(_at, _ps, _q),
                     "fotos": {"andar": [0, 0.25], "atacar": [0.45, 0.62], "morrer": [1.0]}}
for _a in MOBS_BIPEDES:
    CRIATURAS[_a] = {"rig": rig_mob_bipede(_a), "anim": anim_mob_bipede(_a),
                     "fotos": {"andar": [0.25], "atacar": [0.45, 0.62]}}
