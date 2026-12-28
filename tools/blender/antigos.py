# Animação fluida (anim_fluida.py) nas criaturas que já estavam no jogo antes dos kits: fauna, inimigos
# comuns e chefes. Parte do próprio .glb do jogo: tira o esqueleto e os clipes antigos, monta o esqueleto
# de novo e grava por cima, com a mesma malha, textura e escala.
#
#   python3 tools/blender/antigos.py <pasta com os .glb atuais> <pasta de saída> [nomes...]
#
# As linhas PASSO vão para "marcha" em scripts/inimigo_tripo.gd.
import os
import sys

_aqui = os.path.dirname(os.path.abspath(__file__))
_nome, __name__ = __name__, "antigos"
for _f in ("rig_lib.py", "rig_criaturas.py", "anim_criaturas.py", "anim_fluida.py", "kit_criaturas.py", "pesos_regioes.py", "golpes_colossos.py", "golpes_sentinela.py",
           "golpes_arauto.py", "golpes_mae_lodo.py", "golpes_patas.py", "golpes_carapacu.py", "golpes_tecelao.py", "golpes_silencio.py",
           "mortes_colossos.py"):
    exec(open(os.path.join(_aqui, _f), encoding="utf-8").read(), globals())
__name__ = _nome

# Graus para endireitar: o Tripo entregou estes olhando de lado, e no jogo andavam de viés (o escorpião, de ré).
ENDIREITAR = {"fen_escorpiao_sal": 180, "fau_lobo": 8, "fau_potro": -26, "fau_javali": -20, "fau_carneiro": -36, "bic_brasalisco": -4}

QUATRO.update({
    "fau_lobo": dict(corpo=(0.36, 0.35), nuca=(-0.36, 0.55), focinho=(-0.5, 0.53), rabo=[(0.2, 0.36), (0.33, 0.25), (0.49, 0.2)]),
    "fau_potro": dict(corpo=(0.4, 0.4), nuca=(-0.25, 0.66), focinho=(-0.47, 0.52), rabo=[(0.27, 0.45), (0.36, 0.38), (0.43, 0.22)]),
    "fau_javali": dict(corpo=(0.36, 0.38), nuca=(-0.24, 0.4), focinho=(-0.48, 0.24), rabo=[(0.36, 0.42), (0.43, 0.36), (0.49, 0.25)]),
    "fau_carneiro": dict(corpo=(0.45, 0.45), nuca=(-0.27, 0.6), focinho=(-0.47, 0.52), rabo=[(0.34, 0.5), (0.42, 0.52), (0.49, 0.54)]),
    "fau_lhama": dict(corpo=(0.42, 0.42), nuca=(-0.2, 0.84), focinho=(-0.36, 0.82), rabo=[(0.23, 0.47), (0.29, 0.48), (0.36, 0.45)]),
    "bic_brasalisco": dict(corpo=(0.24, 0.2), nuca=(-0.32, 0.4), focinho=(-0.49, 0.42), rabo=[(0.14, 0.18), (0.3, 0.12), (0.42, 0.2), (0.47, 0.4)]),
})
TORNOZELO.update(potro=0.09, carneiro=0.07, lhama=0.06, brasalisco=0.045)
MARCHA_QUATRO.update({
    "potro": ("cabecada", 0.35, 0.9, (20, 0.62, 0.12, 0.07), (16, 0.34, 0.17, 0.1), FASES_GALOPE),
    "carneiro": ("cabecada", 0.6, 0.8, (18, 0.62, 0.08, 0.045), (14, 0.38, 0.12, 0.07), FASES_GALOPE),
    "lhama": ("cabecada", 0.3, 0.7, (22, 0.62, 0.12, 0.07), (17, 0.34, 0.17, 0.1), FASES_GALOPE),
    "brasalisco": ("mordida", 0.3, 0.4, (18, 0.6, 0.09, 0.045), (13, 0.46, 0.12, 0.06), FASES_TROTE),
})
GESTOS_QUATRO.update(potro=("pastar",), carneiro=("pastar",), lhama=("pastar",))
ANTIGOS_QUATRO = ("fau_lobo", "fau_potro", "fau_javali", "fau_carneiro", "fau_lhama", "bic_brasalisco")
for _n in ANTIGOS_QUATRO:
    CRIATURAS[_n] = {"rig": rig_kit_quatro(_n), "anim": anim_kit_quatro(_n)}

# Dois pés: ataque, peso, curvado, balanço dos braços, andar e correr (quadros, no chão, meio passo, altura do pé)
ANTIGOS_DOIS = {
    "ini_bruto": (golpe_marreta, 0.8, 0.1, 0.3, (22, 0.6, 0.11, 0.055), (17, 0.44, 0.14, 0.08)),
    "ini_bruto_negro": (golpe_marreta, 1.0, 0.1, 0.25, (22, 0.6, 0.1, 0.055), (17, 0.44, 0.13, 0.08)),
    "ini_pavio": (golpe_bote, 0.2, 0.08, 0.25, (18, 0.58, 0.09, 0.05), (13, 0.4, 0.12, 0.08)),
    "ini_guardiao": (golpe_asas, 0.5, 0.06, 0.15, (20, 0.6, 0.075, 0.04), (15, 0.44, 0.1, 0.06)),
    "ini_cuspidor": (golpe_bote, 0.5, 0.0, 0.3, (18, 0.6, 0.06, 0.035), (13, 0.44, 0.08, 0.05)),
    "acp_chefinho": (golpe_soco("d", gancho=True), 0.7, 0.05, 0.3, (20, 0.6, 0.08, 0.045), (15, 0.44, 0.11, 0.06)),
    "fen_escoria": (golpe_soco("e"), 0.8, 0.08, 0.25, (22, 0.6, 0.1, 0.05), (17, 0.44, 0.13, 0.07)),
    "fau_urso_cinza": (golpe_marreta, 0.9, 0.05, 0.3, (22, 0.62, 0.07, 0.04), (16, 0.46, 0.09, 0.055)),
    "fen_besouro_raiz": (golpe_bote, 0.9, 0.12, 0.25, (20, 0.6, 0.1, 0.05), (15, 0.44, 0.13, 0.07)),
}


def anim_antigo_dois(nome):
    ataque, peso, curvado, bal, andar, correr = ANTIGOS_DOIS[nome]
    molas = [Mola([f"braco_{l}_b", f"mao_{l}"], 3.0, 0.45, 0.8) for l in "de"]
    molas += [Mola(["cabeca"], 3.2, 0.5, 0.6), Mola(["orelha_d", "orelha_e"], 3.5, 0.3, 1.4), Mola(["carga"], 3.0, 0.4, 0.5), Mola(["casco"], 3.0, 0.4, 0.5)]
    # o urso cai de bruços: de costas ele ficaria escorado no rabo
    return anim_dois_fluida(nome, andar, correr, ataque, peso, curvado, bal, molas=molas, tomba=1 if nome == "fau_urso_cinza" else -1)


for _n in ANTIGOS_DOIS:
    CRIATURAS[_n]["anim"] = anim_antigo_dois(_n)


# ---------------------------------------------------------------- patas em volta e voadores
def extras_antigos(nome):
    """extras(P, t, prep, vai, acao): boca do Rastejante; pinças e rabo de ferrão do Escorpião."""
    def boca(P, t, prep, vai, acao):
        n = 3 if acao == "parado" else 1
        P.gira("boca", X, -0.14 * max(0, onda(t, n)) - 0.5 * prep + 0.1 * vai)
        P.gira("boca", Y, 0.05 * onda(t, n, 0.3))

    def escorpiao(P, t, prep, vai, acao):
        n = 3 if acao == "parado" else 1
        for i, s_ in enumerate("abcde"):
            # arma para trás e estala por cima do corpo; os últimos gomos chegam por último
            P.gira(f"rabo_{s_}", X, 0.05 * onda(t, n, -0.1 * i) - 0.2 * prep * (1 if i < 2 else -0.4) + 0.24 * vai)
            P.gira(f"rabo_{s_}", Y, 0.04 * onda(t, 1, -0.08 * i))
            if acao == "morrer":  # desaba de barriga e o rabo cai para o lado (de costas ficaria escorado nele)
                P.gira(f"rabo_{s_}", Y, 0.42 * curva(t, [(0, 0), (0.25 + 0.05 * i, 0), (0.6 + 0.05 * i, 1.05), (0.75 + 0.05 * i, 1), (1, 1)]))
        for lado, sg in LADOS:
            estala = pulso(t, 0.3 if sg > 0 else 0.7, 0.035) if acao == "parado" else 0.0
            P.gira(f"pinca_{lado}_a", X, -0.07 * onda(t, n, 0.25 * sg) - 0.4 * prep)
            P.gira(f"pinca_{lado}_a", Z, sg * (0.25 * prep - 0.15 * vai))
            P.gira(f"pinca_{lado}_c", Z, sg * (0.24 * estala + 0.25 * prep))
    return boca if nome == "ini_rastejante" else escorpiao


CRIATURAS["ini_rastejante"]["anim"] = anim_volta_fluida(
    "ini_rastejante", (16, 0.58, 0.07, 0.05), (11, 0.5, 0.095, 0.07), extras_antigos("ini_rastejante"), False,
    [Mola(["boca"], 3.0, 0.3)], vira=2.6, n=3, juntas=3)
CRIATURAS["fen_escorpiao_sal"]["anim"] = anim_volta_fluida(
    "fen_escorpiao_sal", (20, 0.6, 0.07, 0.045), (14, 0.46, 0.165, 0.07), extras_antigos("fen_escorpiao_sal"), False,
    [Mola(["rabo_c", "rabo_e"], 3.6, 0.6, 0.5), Mola(["pinca_d_b", "pinca_d_c", "pinca_e_b", "pinca_e_c"], 4.0, 0.5, 0.8)],
    vira=0.12, n=4, juntas=3)


def pesos_rastejante(m, arm):
    """Perna de ferro é dura e só puxa a perna: o peso automático levava junto as bolhas e entortava o pote a cada passo.
    O braço que sai do corpo até o alto da perna fica com o corpo: é ali em cima que ela gira."""
    def perna(ossos_, juntas):
        def regra(p):
            fora = (p.xy.length - juntas[0].xy.length + 0.035) / 0.03
            if fora <= 0:
                return {"corpo": 1.0}
            # em que altura da perna: quanto já passou de cada junta
            d, s = min(((p - (a + (b - a) * k)).length, i + k) for i, (a, b) in enumerate(zip(juntas, juntas[1:]))
                       for k in [max(0.0, min(1.0, (p - a).dot(b - a) / (b - a).length_squared))])
            w = {o: max(0.0, min(1.0, (s - i) / 0.4 + 0.5)) - (max(0.0, min(1.0, (s - i - 1) / 0.4 + 0.5)) if i < 2 else 0.0) for i, o in enumerate(ossos_)}
            w[ossos_[0]] += 1.0 - sum(w.values())
            k = min(1.0, fora)
            return {"corpo": 1.0 - k, **{o: x * k for o, x in w.items()}}
        return regra

    volta = [k * math.tau / 16 for k in range(16)]
    sementes = {"corpo": [(r * math.cos(a), r * math.sin(a), z) for r, z in ((0.12, 0.08), (0.36, 0.32), (0.36, 0.42), (0.2, 0.6)) for a in volta]}
    ossos = {"corpo": ["corpo", "boca"]}
    for nome in sorted({b.name[:-2] for b in arm.data.bones if b.name.startswith("pata")}):
        bs = [arm.data.bones[f"{nome}_{x}"] for x in "abc"]
        juntas = [b.head_local.copy() for b in bs] + [bs[-1].tail_local.copy()]
        sementes[nome] = [tuple(a.lerp(b, k)) for a, b in zip(juntas, juntas[1:]) for k in (0.3, 0.6, 1.0)]
        ossos[nome] = perna([b.name for b in bs], juntas)
    pesar_por_peca(m, sementes, ossos)


CRIATURAS["ini_rastejante"]["pesos"] = pesos_rastejante


def colher(antiga, arm):
    """Chama uma animação de anim_criaturas.py sem gravar nada: {clipe: (quadros, pose, laço)}."""
    achados, guardada = {}, globals()["amostrar"]

    def anota(arm_, nome, quadros, fn, passo=2, laco=True):
        achados[nome] = (quadros, fn, laco)
        # clipe vazio: algumas trocam a passada, e para isso tiram o clipe que já gravaram
        act = bpy.data.actions.new(nome)
        if arm_.animation_data is None:
            arm_.animation_data_create()
        tr = arm_.animation_data.nla_tracks.new()
        tr.name = nome
        tr.strips.new(nome, 1, act)
    globals()["amostrar"] = anota
    try:
        antiga(arm)
    finally:
        globals()["amostrar"] = guardada
        for tr in list(arm.animation_data.nla_tracks):
            arm.animation_data.nla_tracks.remove(tr)
        for a in list(bpy.data.actions):
            bpy.data.actions.remove(a)
    return achados


def anim_no_ar(antiga, molas):
    """Quem voa ou é de fumaça: as mesmas poses, um quadro-chave por quadro, pontas com atraso e uma
    versão mais rápida de "andar" para correr."""
    def fn(arm):
        esq = Esqueleto(arm)
        for nome, (q, pose, laco) in colher(antiga, arm).items():
            amostrar_fluido(arm, nome, q, pose, laco, None, None, molas, esq)
            if nome == "andar":
                amostrar_fluido(arm, "correr", round(q * 0.7), pose, True, None, None, molas, esq)
    return fn


CRIATURAS["ini_asa"]["anim"] = anim_no_ar(anim_asa, [
    Mola([f"asa_{l}_{s_}" for l in "de" for s_ in "bc"], 5.0, 0.4, 0.8), Mola(["rabo_a", "rabo_b", "rabo_c"], 2.5, 0.3),
    Mola([f"perna_{l}_{s_}" for l in "de" for s_ in "ab"], 3.0, 0.35)])
CRIATURAS["ini_vulto"]["anim"] = anim_no_ar(anim_vulto, [Mola(["fumaca_c", "fumaca_e"], 3.0, 0.55, 0.5)])

# ---------------------------------------------------------------- gigantes
# peso, curvado, balanço dos braços, andar (quadros, no chão, meio passo, altura do pé). Os golpes são os
# de anim_criaturas.py, no mesmo tempo (o jogo conta com ele), agora com os pés presos.
GIGANTES = {
    "col_eco": (anim_eco, 1.0, 0.12, 0.16, (62, 0.64, 0.17, 0.04)),
    "che_sentinela": (anim_sentinela, 0.8, 0.02, 0.1, (46, 0.62, 0.17, 0.04)),
    "col_arauto": (anim_arauto, 0.6, 0.0, 0.14, (48, 0.62, 0.17, 0.04)),
    "col_mae_lodo": (anim_mae_lodo, 1.0, 0.12, 0.22, (46, 0.64, 0.12, 0.035)),
}


# Só a Sentinela corre, e só na versão pequena dela, a Armadura Oca ("marcha" em VARIANTES, inimigo_tripo.gd).
CORRIDA = {"che_sentinela": (24, 0.44, 0.17, 0.07)}


def soco_andando(lado_soco):
    """Soco reto: o punho recua até a orelha e sai para a frente com o ombro inteiro. As pernas ficam livres:
    no jogo, o golpe entra por cima da passada (scripts/golpe_por_cima.gd)."""
    sgs = 1 if lado_soco == "d" else -1

    def fn(t):
        P = Pose()
        arma = curva(t, [(0, 0), (0.36, 1), (0.48, 1.05), (GOLPE, 0), (1, 0)])
        vai = curva(t, [(0, 0), (0.48, 0), (GOLPE, 1), (0.68, 1), (1, 0)])
        for l, sg in LADOS:
            if sg == sgs:
                braco(P, l, sg, frente=0.1 - 0.5 * arma + 1.35 * vai, abre=0.1 + 0.35 * arma, cotovelo=0.25 + 1.5 * arma - 0.15 * vai)
            else:
                braco(P, l, sg, frente=0.15 + 0.6 * arma - 0.35 * vai, abre=0.1, cotovelo=0.4 + 0.5 * arma)
        tronco(P, frente=0.06 * arma + 0.26 * vai, giro=sgs * (0.5 * arma - 0.6 * vai), cabeca=0.08 * vai)
        P.gira("cabeca", Z, -sgs * (0.35 * arma - 0.4 * vai))  # os olhos ficam no alvo
        return P
    return fn


def varrida_andando(lado="d"):
    """Varrida: um braço abre para trás e passa rente, de um lado ao outro, com o tronco inteiro."""
    sgs = 1 if lado == "d" else -1
    outro = "e" if lado == "d" else "d"

    def fn(t):
        P = Pose()
        arma = curva(t, [(0, 0), (0.38, 1), (0.46, 1), (0.66, -1), (0.8, -0.9), (1, 0)])
        baixa = pulso(t, GOLPE, 0.25)
        braco(P, lado, sgs, frente=0.75 * (1 - abs(arma)) * baixa + 0.5 * abs(arma), abre=1.15 * max(0, arma) + 0.15,
              cotovelo=0.2 + 0.25 * max(0, -arma), gira=0.7 * max(0, -arma))
        braco(P, outro, -sgs, frente=0.35 * max(0, arma) - 0.3 * max(0, -arma), abre=0.2 + 0.35 * max(0, -arma), cotovelo=0.6)
        tronco(P, frente=0.1 + 0.3 * baixa, giro=sgs * 0.75 * arma)
        P.gira("cabeca", Z, -sgs * 0.55 * arma)
        return P
    return fn


def arremesso_andando(t):
    """Arremesso com um braço: arranca de baixo, leva atrás da cabeça e solta por cima do ombro."""
    P = Pose()
    pega = curva(t, [(0, 0), (0.18, 1), (0.34, 0), (1, 0)])
    arma = curva(t, [(0, 0), (0.18, 0), (0.42, 1), (0.5, 1), (0.62, 0), (1, 0)])
    solta = curva(t, [(0, 0), (0.5, 0), (0.62, 1), (0.75, 0.8), (1, 0)])
    braco(P, "d", 1, frente=0.7 * pega + 2.5 * arma + 1.1 * solta, abre=0.1 + 0.25 * arma, cotovelo=0.2 + 1.2 * arma)
    braco(P, "e", -1, frente=0.3 * pega + 1.0 * arma - 0.3 * solta, abre=0.15, cotovelo=0.4)
    tronco(P, frente=0.45 * pega - 0.22 * arma + 0.4 * solta, giro=0.45 * arma - 0.45 * solta)
    P.gira("cabeca", Z, -0.35 * arma + 0.35 * solta)
    return P


GOLPES_ANDANDO = {"soco_d": (38, soco_andando("d")), "soco_e": (38, soco_andando("e")), "varrer": (42, varrida_andando()), "lancar": (44, arremesso_andando)}


def anim_gigante(nome):
    antiga, peso, curvado, bal, andar = GIGANTES[nome]
    pedra = nome != "col_mae_lodo"  # só a Mãe-Lodo é mole; pedra e ferro não balançam
    golpes = dict(GOLPES_ANDANDO)
    if nome == "col_arauto":
        golpes["varrer"] = (42, varrida_andando("e"))  # a maça está na mão esquerda
    molas = [Mola([f"braco_{l}_b", f"mao_{l}"], 2.0, 0.45, 0.7) for l in "de"] + [Mola(["cabeca"], 2.2, 0.5, 0.5)]
    if pedra:
        molas = [Mola(["mao_e"], 1.5, 0.35, 0.5)] if nome == "col_arauto" else []  # a maça do Arauto pesa no pulso

    def fn(arm):
        velhos = colher(antiga, arm)
        especiais = {n: v[:2] for n, v in velhos.items() if n not in ("parado", "andar", "atacar", "dano", "morrer")}
        novos, base, *mais = GOLPES_NOVOS.get(nome, ({}, {}))
        feitos = {n + l for n, g in novos.items() for l in (("_d", "_e", "") if g.lados else ("",))}
        velhos_golpes = {n: v for n, v in {**especiais, **golpes}.items() if n not in feitos}
        anim_dois_fluida(nome, andar, CORRIDA.get(nome), velhos["atacar"][1], peso, curvado, bal, passo_golpe=0.06, molas=molas,
                         tomba=1 if nome == "col_mae_lodo" else -1, especiais=velhos_golpes, pedra=pedra, pisao=0.0 if "pisar" in feitos else 0.12)(arm)
        if novos:
            esq = Esqueleto(arm)
            gravar_golpes(arm, esq, pernas_dois(esq), base, novos, mais[0] if mais else molas)
    return fn


for _n in GIGANTES:
    CRIATURAS[_n]["anim"] = anim_gigante(_n)


def golpes_carapacu():
    """Pinças: uma belisca à frente, uma varre de lado, as duas jogam gelo por cima da torre."""
    def pinca(lado_, sgs):
        def fn(t):
            P = Pose()
            arma = curva(t, [(0, 0), (0.36, 1), (0.48, 1.05), (GOLPE, 0), (1, 0)])
            vai = curva(t, [(0, 0), (0.48, 0), (GOLPE, 1), (0.7, 1), (1, 0)])
            for l, sg in LADOS:
                k = 1.0 if sg == sgs else 0.25
                P.gira(f"garra_{l}_a", X, -0.35 - 0.7 * arma * k + 0.45 * vai * k)
                P.gira(f"garra_{l}_a", Y, sg * 0.3 * arma * k)
                P.gira(f"garra_{l}_a", Z, sg * (0.35 * arma - 0.25 * vai) * k)
                P.gira(f"garra_{l}_b", X, -0.25 - 0.5 * arma * k + 0.3 * vai * k)
                P.gira(f"garra_{l}_c", Z, sg * (0.5 * arma - 0.15 * vai) * k)
            P.gira("torre_a", X, -0.05 * arma + 0.08 * vai)
            P.gira("torre_a", Y, sgs * (0.05 * arma - 0.05 * vai))
            P.gira("cabeca", X, -0.1 * arma + 0.12 * vai)
            return P
        return fn

    def varrer(t):
        P = Pose()
        arma = curva(t, [(0, 0), (0.38, 1), (0.46, 1), (0.66, -1), (0.8, -0.9), (1, 0)])
        P.gira("garra_d_a", X, -0.35 - 0.2 * abs(arma))
        P.gira("garra_d_a", Z, 0.85 * arma)
        P.gira("garra_d_b", Z, 0.3 * arma)
        P.gira("garra_d_c", Z, 0.4 * max(0, arma))
        P.gira("garra_e_a", X, -0.35)
        P.gira("garra_e_a", Z, 0.2 * arma)
        P.gira("garra_e_b", X, -0.25)
        P.gira("torre_a", Z, 0.12 * arma)
        P.gira("torre_a", Y, 0.05 * arma)
        return P

    def lancar(t):
        P = Pose()
        arma = curva(t, [(0, 0), (0.3, -0.5), (0.5, -0.5), (0.62, 1), (0.75, 0.9), (1, 0)])
        for l, sg in LADOS:
            P.gira(f"garra_{l}_a", X, -0.35 - 0.95 * max(0, arma) + 0.4 * max(0, -arma))
            P.gira(f"garra_{l}_b", X, -0.25 - 0.55 * max(0, arma))
            P.gira(f"garra_{l}_c", Z, sg * 0.45 * max(0, arma))
        P.gira("torre_a", X, 0.1 * max(0, -arma) - 0.07 * max(0, arma))
        return P
    return {"soco_d": (38, pinca("d", 1), False), "soco_e": (38, pinca("e", -1), False), "varrer": (42, varrer, False), "lancar": (44, lancar, False)}


def golpes_tecelao():
    """Quatro braços: os dois de um lado chicoteiam, os quatro varrem, os de cima jogam a brasa."""
    def braco4(P, l, sg, i, sobe, frente, abre):
        P.gira(f"braco{i}_{l}_a", X, -1.3 * sobe - 0.9 * frente)
        P.gira(f"braco{i}_{l}_a", Y, -sg * abre)
        P.gira(f"braco{i}_{l}_b", X, -0.6 * sobe + 0.3 * frente)

    def chicote(sgs):
        def fn(t):
            P = Pose()
            for i in (1, 2):
                a = 0.03 * (i - 1)  # o braço de baixo chega um instante depois
                arma = curva(t, [(0, 0), (0.36 + a, 1), (0.47 + a, 1), (GOLPE + a, 0), (1, 0)])
                vai = curva(t, [(0, 0), (0.47 + a, 0), (GOLPE + a, 1), (0.7, 1), (1, 0)])
                for l, sg in LADOS:
                    k = 1.0 if sg == sgs else 0.2
                    braco4(P, l, sg, i, arma * k, vai * k, 0.35 * arma * k)
            arma = curva(t, [(0, 0), (0.36, 1), (0.47, 1), (GOLPE, -1), (0.7, -0.9), (1, 0)])
            P.gira("coluna", Z, sgs * 0.4 * arma)
            P.gira("coluna", X, -0.1 * max(0, arma) + 0.25 * max(0, -arma))
            P.gira("cabeca", Z, -sgs * 0.3 * arma)
            return P
        return fn

    def varrer(t):
        P = Pose()
        arma = curva(t, [(0, 0), (0.38, 1), (0.46, 1), (0.66, -1), (0.8, -0.9), (1, 0)])
        for l, sg in LADOS:
            for i in (1, 2):
                braco4(P, l, sg, i, 0.0, 0.7 * curva(t, [(0, 0), (0.38, 1), (0.8, 1), (1, 0)]), 0.6 * max(0, arma * sg))
        P.gira("coluna", Z, 0.7 * arma)
        P.gira("coluna", X, 0.15 * abs(arma))
        P.gira("cabeca", Z, -0.45 * arma)
        return P

    def lancar(t):
        P = Pose()
        arma = curva(t, [(0, 0), (0.42, 1), (0.5, 1), (0.62, 0), (1, 0)])
        solta = curva(t, [(0, 0), (0.5, 0), (0.62, 1), (0.75, 0.8), (1, 0)])
        for l, sg in LADOS:
            braco4(P, l, sg, 1, arma, solta, 0.15 * arma)
            braco4(P, l, sg, 2, 0.0, 0.2 * arma, 0.5 * arma)
        P.gira("coluna", X, -0.2 * arma + 0.35 * solta)
        P.gira("tear", X, -0.1 * arma + 0.1 * solta)
        return P
    return {"soco_d": (38, chicote(1), False), "soco_e": (38, chicote(-1), False), "varrer": (42, varrer, False), "lancar": (44, lancar, False)}


def anim_gigante_patas(nome, antiga, n, andar, molas, golpes):
    """Gigantes de muitas patas: poses de anim_criaturas.py com cada pata presa no chão."""
    def fn(arm):
        esq = Esqueleto(arm)
        P_ = pernas(arm, "pata", n=n)
        pn = pernas_volta(esq, P_, 3)
        m = Marcha(*andar, {p.ossos[0][:-2]: p.fase for p in P_})
        fazer, base, molas_novas = PATAS_NOVOS.get(nome, (None, {}, []))
        novos = fazer(m.fases) if fazer else {}
        feitos = {k + l for k, g in novos.items() for l in (("_d", "_e", "") if g.lados else ("",))}
        velhos = {k: v for k, v in {**colher(antiga, arm), **golpes}.items() if k not in feitos}
        for clipe, (q, pose, laco) in velhos.items():
            if clipe == "andar":
                def firme(t, pose=pose):
                    # o corpo desliza na mesma altura: quem trabalha são as patas (antes quicava a cada pisada)
                    P = pose(t)
                    P["raiz"] = (P["raiz"][0], Vector((0, 0, -0.012 + 0.002 * onda(t, 2))))
                    return P
                amostrar_fluido(arm, clipe, m.quadros, firme, True, pn, lambda t: ({k: m.pe(k, t)[0] for k in m.fases}, {}), molas, esq)
            else:
                amostrar_fluido(arm, clipe, q, pose, laco, None if clipe == "morrer" else pn, None, molas, esq)
        if novos:
            gravar_golpes(arm, esq, pernas_dos_golpes(esq, P_), base, novos, molas_novas)
        guardar_velocidade(nome, m)
    return fn


CRIATURAS["col_carapacu"]["anim"] = anim_gigante_patas("col_carapacu", anim_carapacu, 4, (38, 0.64, 0.12, 0.05), [
    Mola(["olho_torre_e", "olho_torre_d"], 2.5, 0.25), Mola(["garra_e_b", "garra_e_c", "garra_d_b", "garra_d_c"], 2.5, 0.45, 0.8)], golpes_carapacu())
CRIATURAS["col_tecelao"]["anim"] = anim_gigante_patas("col_tecelao", anim_tecelao, 3, (42, 0.62, 0.1, 0.04), [
    Mola([f"braco{i}_{l}_{s_}" for i in (1, 2) for l in "de" for s_ in "bc"], 3.0, 0.4, 0.9), Mola(["tear"], 1.6, 0.3), Mola(["cabeca"], 2.5, 0.5, 0.6)], golpes_tecelao())
ANTIGOS = [*ANTIGOS_QUATRO, *ANTIGOS_DOIS, "ini_rastejante", "fen_escorpiao_sal", "ini_asa", "ini_vulto", *GIGANTES, "col_carapacu", "col_tecelao", "col_silencio"]


def soltar_esqueleto(m):
    """Malha limpa outra vez: sem o esqueleto, os pesos e os clipes que vieram no .glb."""
    m.modifiers.clear()
    m.vertex_groups.clear()
    for o in [o for o in bpy.data.objects if o.type == 'ARMATURE']:
        bpy.data.objects.remove(o)
    for a in list(bpy.data.actions):
        bpy.data.actions.remove(a)


def endireitar(m, graus):
    m.data.transform(Matrix.Rotation(math.radians(graus), 4, 'Z'))
    mn, mx = limites(m)
    m.data.transform(Matrix.Translation((-(mn.x + mx.x) / 2, -(mn.y + mx.y) / 2, -mn.z)))


def construir_antigo(nome, origem, destino, voxel=0.01):
    m = importar(os.path.join(origem, nome + ".glb"))
    ja_feito = "correr" in {a.name.split("_")[0] for a in bpy.data.actions}  # saiu daqui: já está direito
    soltar_esqueleto(m)
    if nome in ENDIREITAR and not ja_feito:
        endireitar(m, ENDIREITAR[nome])
    if nome.startswith("col_") or nome.startswith("che_"):
        fechar_furos(m)
    g = Grafo(m, voxel=voxel)
    arm = CRIATURAS[nome]["rig"](m, g)
    info = pesar(m, arm, g)
    pesar_soltos(m)
    if "pesos" in CRIATURAS[nome]:
        CRIATURAS[nome]["pesos"](m, arm)
    if nome in QUATRO:
        apoiar_patas(m, arm)
    CRIATURAS[nome]["anim"](arm)
    exportar(arm, m, os.path.join(destino, nome + ".glb"))
    print("ANTIGO", nome, "ossos", len(arm.data.bones), "acoes", [t.name for t in arm.animation_data.nla_tracks], info, "limites", limites(m))


if __name__ == "__main__":
    for _n in sys.argv[3:] or ANTIGOS:
        construir_antigo(_n, sys.argv[1], sys.argv[2])
