# Como cada colosso morre ("morrer") e se enfurece ("furia"), cada um do seu jeito. Trilhas e classes em golpes_colossos.py.
#
# O corpo cai até o quadro `bate` e congela ali: o fim dele (virar pedregulho, ruína, gelo, cinza, ferrugem, poça) é do
# jogo, em scripts/vfx_golpes/<colosso>.gd, função `morre`. O `bate` da morte é o MORRE de lá; o da fúria, o do kit.


class Queda(Golpe):
    """Golpe com os pés escritos à mão: `pes_livres`: {"d": [(quadro, (x, y, z)[, modo])]}, `solas`: {"d": [(quadro, giro)]}
    (positivo levanta o calcanhar; 1,4 = só os dedos no chão, de joelhos)."""

    def __init__(self, *a, pes_livres=None, solas=None, **k):
        super().__init__(*a, **k)
        self.pes_livres, self.solas = pes_livres or {}, solas or {}


def _todos(canal, pts):
    return {canal % "d": pts, canal % "e": pts}


def _tremor(de, ate, forca, cresce=True):
    """Pedra fazendo força: vibra curto, cada vez mais."""
    def extra(P, f, sg=1):
        k = forca * tr(f, [(de, 0 if cresce else 1), (ate, 1, 'l'), (ate + 3, 0)]) if f >= de else 0.0
        P.gira("coluna", X, 0.022 * k * math.sin(f * 2.7))
        P.gira("peito", Z, 0.018 * k * math.sin(f * 3.4 + 1))
        P.gira("cabeca", X, 0.03 * k * math.sin(f * 3.1 + 2))
        for l, s_ in LADOS:
            P.gira(f"braco_{l}_a", Z, 0.024 * k * math.sin(f * 3.3 + s_))
    return extra


def _pendulo(corta, forca=1.0):
    """Marionete de fio cortado: os braços caem mortos e balançam até parar."""
    def extra(P, f, sg=1):
        for n, (q0, k0) in enumerate(corta):
            t = f - q0
            if t <= 0:
                continue
            k = forca * k0 * math.exp(-t / 13.0) * min(1.0, t / 4.0)
            for l, s_ in LADOS:
                P.gira(f"braco_{l}_a", X, 0.34 * k * math.sin(t * 0.36 + 0.5 * s_ + n))
                P.gira(f"braco_{l}_a", Y, 0.12 * k * math.sin(t * 0.3 + n))
                P.gira(f"braco_{l}_b", X, 0.2 * k * math.sin(t * 0.36 - 0.8 + 0.5 * s_))
            P.gira("cabeca", X, 0.1 * k * math.sin(t * 0.42 - 0.5))
            P.gira("cabeca", Y, 0.09 * k * math.sin(t * 0.33))
    return extra


# ---------------------------------------------------------------- Sentinela: um joelho, o punho no chão, tenta se erguer e baixa a cabeça

GOLPES_NOVOS["che_sentinela"][0].update({
    "morrer": Queda(124, 92, {
        "quadril.y": [(0, 0), (8, 0.05, 'f'), (16, 0.04), (30, -0.05, 'b'), (46, -0.045), (62, -0.055), (68, -0.05, 'b'), (124, -0.05)],
        "quadril.z": [(0, 0), (8, -0.02), (16, -0.02), (30, -0.215, 'b'), (33, -0.205, 'f'), (37, -0.215), (46, -0.21), (60, -0.12), (64, -0.125), (70, -0.22, 'b'), (124, -0.22)],
        "quadril.frente": [(0, 0), (8, -0.12, 'f'), (30, 0.18, 'b'), (46, 0.2), (60, 0.1), (70, 0.22, 'b'), (124, 0.24)],
        "quadril.giro": [(0, 0), (8, -0.12, 'f'), (30, 0.12), (124, 0.12)],
        "coluna.frente": [(0, 0), (8, -0.2, 'f'), (30, 0.28, 'b'), (46, 0.26), (60, 0.05), (70, 0.3, 'b'), (92, 0.36), (124, 0.36)],
        "peito.frente": [(0, 0), (8, -0.14, 'f'), (30, 0.14, 'b'), (60, 0.0), (70, 0.14, 'b'), (92, 0.2), (124, 0.2)],
        "cabeca.frente": [(0, 0), (8, -0.2, 'f'), (30, 0.3, 'b'), (46, 0.05), (60, -0.2), (70, 0.15, 'b'), (92, 0.6), (124, 0.6)],
        "braco_d.frente": [(0, 0), (8, 0.5, 'f'), (30, 0.6), (46, 0.7), (124, 0.7)],
        "braco_d.abre": [(0, 0), (8, 0.7, 'f'), (30, 0.1), (124, 0.05)],
        "braco_d.cotovelo": [(0, 0), (8, 0.4), (30, 0.9), (124, 0.8)],
        "braco_e.frente": [(0, 0), (8, -0.3, 'f'), (30, 0.7, 'b'), (124, 0.7)],
        "braco_e.abre": [(0, 0), (8, 0.6, 'f'), (30, 0.2), (124, 0.15)],
        "braco_e.cotovelo": [(0, 0), (8, 0.5), (30, 0.3, 'b'), (124, 0.3)],
    }, None,
        {"e": ([(20, (-0.32, -0.25, 0.35)), (30, (-0.24, -0.34, 0.05), 'b'), (124, (-0.24, -0.34, 0.05))], [(18, 0), (30, 1, 'b'), (124, 1)]),
         "d": ([(22, (0.25, -0.3, 0.5)), (34, (0.13, -0.33, 0.33)), (60, (0.13, -0.33, 0.4)), (70, (0.13, -0.33, 0.32), 'b'), (124, (0.13, -0.33, 0.32))], [(20, 0), (34, 1), (124, 1)])},
        extra=_tremor(42, 63, 1.4), olha=0.25,
        pes_livres={"d": [(0, (0, 0, 0)), (8, (0.0, 0, 0)), (18, (0.02, -0.17, 0.035)), (26, (0.03, -0.22, 0.0), 'b')], "e": [(0, (0.0, 0.0, 0.0)), (30, (-0.02, 0.15, 0.02), 'b')]},
        solas={"d": [(8, 0), (12, 0.25), (22, -0.15), (26, 0.0)], "e": [(12, 0.0), (30, 1.2, 'b')]}),

    # Fúria: enfia as mãos na fenda do peito e a rasga; o sino de dentro fica à mostra.
    "furia": Queda(100, 48, {
        "quadril.y": [(0, 0), (20, 0.03), (38, 0.035), (48, -0.04, 'b'), (74, -0.035), (100, 0)],
        "quadril.z": [(0, 0), (20, -0.075), (38, -0.095), (48, -0.02, 'b'), (74, -0.025), (100, 0)],
        "quadril.frente": [(0, 0), (20, 0.16), (38, 0.22), (48, -0.12, 'b'), (74, -0.1), (100, 0)],
        "coluna.frente": [(0, 0), (20, 0.26), (38, 0.36), (48, -0.26, 'b'), (51, -0.3, 'f'), (74, -0.24), (99, 0)],
        "peito.frente": [(0, 0), (20, 0.14), (38, 0.2), (48, -0.24, 'b'), (74, -0.2), (99, 0)],
        "cabeca.frente": [(0, 0), (20, 0.25), (38, 0.35), (50, -0.4, 'b'), (74, -0.34), (99, 0)],
        **_todos("clavicula_%s.tras", [(0, 0), (20, -0.35), (38, -0.3), (48, 0.5, 'b'), (74, 0.42), (99, 0)]),
        **_todos("braco_%s.frente", [(0, 0), (18, 0.95), (38, 0.95), (49, 0.75, 'b'), (74, 0.7), (100, 0)]),
        **_todos("braco_%s.abre", [(0, 0), (10, 0.4), (18, -0.1), (38, 0.05), (49, 1.25, 'b'), (74, 1.15), (100, 0)]),
        **_todos("braco_%s.cotovelo", [(0, 0), (18, 1.6), (38, 1.5), (49, 0.7, 'b'), (74, 0.65), (100, 0)]),
    }, {"d": [(0, 5, 0, 0), (16, 90, 0.05, 0.03), (99, 100, 0, 0)], "e": [(0, 100, -0.03, -0.03)]},
        {"d": ([(12, (0.14, -0.34, 0.6)), (20, (0.035, -0.27, 0.6), 'b'), (38, (0.06, -0.3, 0.58)), (48, (0.4, -0.22, 0.72), 'b'), (100, (0.4, -0.22, 0.72))], [(8, 0), (20, 1), (48, 1), (58, 0)]),
         "e": ([(12, (-0.14, -0.34, 0.6)), (20, (-0.035, -0.27, 0.6), 'b'), (38, (-0.06, -0.3, 0.58)), (48, (-0.4, -0.22, 0.72), 'b'), (100, (-0.4, -0.22, 0.72))], [(8, 0), (20, 1), (48, 1), (58, 0)])},
        sobe=0.03, extra=_tremor(20, 45, 1.5), olha=0.3),
})


# ---------------------------------------------------------------- Arauto: a armadura perde quem a movia; os braços caem mortos e ela desmonta

_PEITO_ARA = (-0.17, -0.3, 0.56)

GOLPES_NOVOS["col_arauto"][0].update({
    "morrer": Queda(104, 62, {
        "quadril.y": [(0, 0), (7, 0.05, 'f'), (18, 0.075), (30, 0.06), (44, -0.01), (104, -0.015)],
        "quadril.x": [(0, 0), (14, -0.03), (26, 0.03), (40, 0.01), (104, 0.015)],
        "quadril.z": [(0, 0), (7, -0.02), (30, -0.04), (42, -0.13, 'b'), (46, -0.12), (62, -0.14), (104, -0.145)],
        "quadril.frente": [(0, 0), (7, -0.1, 'f'), (28, -0.05), (42, 0.2, 'b'), (62, 0.24), (104, 0.25)],
        "quadril.lado": [(0, 0), (14, 0.08), (26, -0.08), (42, 0.05), (104, 0.07)],
        "coluna.frente": [(0, 0), (7, -0.2, 'f'), (28, -0.08), (42, 0.42, 'b'), (46, 0.38), (62, 0.46), (104, 0.48)],
        "coluna.lado": [(0, 0), (14, -0.1), (26, 0.12), (42, 0.08), (62, 0.12), (104, 0.13)],
        "peito.frente": [(0, 0), (7, -0.14, 'f'), (28, 0.05), (42, 0.32, 'b'), (62, 0.36), (104, 0.36)],
        "cabeca.frente": [(0, 0), (7, -0.3, 'f'), (24, 0.1), (40, 0.65, 'b'), (46, 0.55), (62, 0.68), (104, 0.7)],
        "cabeca.lado": [(0, 0), (24, 0.1), (42, 0.22), (104, 0.25)],
        **_todos("clavicula_%s.sobe", [(0, 0), (24, 0), (40, -0.3, 'b'), (104, -0.3)]),
        "braco_d.frente": [(0, 0), (8, 0.7, 'f'), (18, 0.3), (28, 0.5), (42, 0.75), (104, 0.75)],
        "braco_e.frente": [(0, 0), (8, -0.4, 'f'), (18, 0.4), (28, 0.2), (42, 0.7), (104, 0.7)],
        **_todos("braco_%s.abre", [(0, 0), (9, 0.8, 'f'), (28, 0.5), (42, -0.02, 'b'), (104, -0.02)]),
        **_todos("braco_%s.cotovelo", [(0, 0), (9, 0.6), (28, 0.4), (42, -0.1, 'b'), (104, -0.1)]),
    }, None, extra=_pendulo([(8, 0.5), (40, 1.0)]), olha=0.0,
        pes_livres={"d": [(0, (0, 0, 0)), (18, (0, 0, 0)), (23, (0.03, 0.05, 0.04)), (29, (0.05, 0.1, 0.0), 'b')], "e": [(0, (0, 0, 0)), (4, (0, 0, 0)), (10, (-0.03, 0.07, 0.045)), (16, (-0.04, 0.15, 0.0), 'b')]},
        solas={"d": [(18, 0), (22, 0.3), (29, 0), (40, 0.0), (46, 0.12)], "e": [(4, 0), (8, 0.3), (16, 0), (40, 0), (46, 0.3)]}),

    # Fúria: bate o sino da mão no sino rachado do peito, duas vezes; a ferrugem salta.
    "furia": GolpeArauto(94, 52, {
        "quadril.y": [(0, 0), (14, 0.03), (22, 0.0), (28, 0.02), (42, 0.045), (52, -0.03, 'b'), (72, -0.02), (94, 0)],
        "quadril.z": [(0, 0), (14, -0.04), (22, -0.03), (42, -0.075), (52, -0.03, 'b'), (72, -0.025), (94, 0)],
        "quadril.giro": [(0, 0), (14, -0.2), (22, 0.05, 'b'), (40, -0.34), (52, 0.08, 'b'), (72, 0.05), (94, 0)],
        "quadril.frente": [(0, 0), (22, 0.06), (42, 0.1), (52, -0.12, 'b'), (72, -0.1), (94, 0)],
        "coluna.frente": [(0, 0), (22, 0.1), (42, 0.18), (52, -0.2, 'b'), (55, -0.26, 'f'), (72, -0.2), (93, 0)],
        "coluna.giro": [(0, 0), (14, -0.24), (22, 0.06, 'b'), (40, -0.4), (52, 0.1, 'b'), (72, 0.05), (93, 0)],
        "peito.frente": [(0, 0), (22, 0.05), (42, 0.1), (52, -0.22, 'b'), (72, -0.18), (93, 0)],
        "cabeca.frente": [(0, 0), (22, 0.1), (42, 0.15), (54, -0.42, 'b'), (72, -0.35), (93, 0)],
        "braco_d.frente": [(0, 0), (22, 0.5), (42, 0.75), (53, -0.25, 'b'), (72, -0.2), (94, 0)],
        "braco_d.abre": [(0, 0), (22, 0.35), (42, 0.3), (53, 1.15, 'b'), (72, 1.0), (94, 0)],
        "braco_d.cotovelo": [(0, 0), (22, 0.8), (42, 1.0), (53, 0.45, 'b'), (72, 0.4), (94, 0)],
        "braco_e.frente": [(0, 0), (14, 0.3), (22, 0.9), (42, 0.3), (52, 0.95), (94, 0)],
        "braco_e.abre": [(0, 0), (14, 0.9), (22, 0.2), (42, 1.1), (52, 0.2), (72, 0.6), (94, 0)],
        "braco_e.cotovelo": [(0, 0), (22, 1.2), (42, 0.9), (52, 1.3), (72, 0.6), (94, 0)],
    }, {"d": [(0, 6, 0, 0), (17, 84, 0.05, 0.02), (93, 94, 0, 0)], "e": [(0, 24, -0.02, 0.0), (36, 94, -0.04, 0.05)]},
        {"e": ([(8, (-0.4, -0.12, 0.55)), (15, (-0.42, -0.16, 0.62)), (22, _PEITO_ARA, 'b'), (25, (-0.2, -0.33, 0.57), 'f'), (42, (-0.46, -0.02, 0.76)), (52, _PEITO_ARA, 'b'),
                (56, (-0.3, -0.36, 0.6), 'f'), (72, (-0.4, -0.22, 0.6)), (94, (-0.4, -0.12, 0.5))],
               [(4, 0), (14, 1), (68, 1), (84, 0)],
               [(8, (-0.6, -0.4, 0.4)), (15, (-0.4, -0.5, 0.8)), (22, (0.72, 0.5, 0.2), 'b'), (25, (0.5, 0.1, 0.4), 'f'), (42, (-0.5, 0.1, 0.9)), (52, (0.72, 0.5, 0.2), 'b'), (56, (0.1, -0.5, 0.6), 'f'),
                (72, (-0.5, -0.6, 0.2)), (94, (-0.4, -0.5, -0.6))])},
        sobe=0.03, treme=0.03, olha=0.3),
})


# ---------------------------------------------------------------- Mãe-Lodo: os braços sobem como quem se afoga e o corpo escorre

def _incha_e_estoura(P, f, sg=1):
    """O lodo ferve por dentro: treme cada vez mais depressa e sobe pelo tronco até estourar."""
    k = tr(f, [(10, 0), (44, 1, 'l'), (48, 0)])
    P.gira("coluna", Y, 0.06 * k * math.sin(f * (0.8 + 0.028 * f)))
    P.gira("quadril", Y, -0.035 * k * math.sin(f * (0.8 + 0.028 * f)))
    P.gira("cabeca", Y, 0.07 * k * math.sin(f * (0.8 + 0.028 * f) + 1.0))
    P.gira("peito", X, 0.035 * k * math.sin(f * 2.3))
    mole(48, 1.7, [(60, 0.9)])(P, f, sg)


GOLPES_NOVOS["col_mae_lodo"][0].update({
    "morrer": Queda(108, 44, {
        "quadril.y": [(0, 0), (8, 0.05, 'f'), (24, 0.04), (50, 0.0), (108, 0.0)],
        "quadril.z": [(0, 0), (8, -0.03), (22, -0.02), (44, -0.13), (62, -0.24), (80, -0.27), (108, -0.28)],
        "quadril.frente": [(0, 0), (8, -0.14, 'f'), (24, -0.12), (50, 0.05), (72, 0.3), (108, 0.36)],
        "quadril.lado": [(0, 0), (24, 0.08), (44, -0.06), (64, 0.05), (108, 0.05)],
        "coluna.frente": [(0, 0), (8, -0.24, 'f'), (24, -0.22), (46, -0.1), (70, 0.34), (90, 0.45), (108, 0.46)],
        "coluna.lado": [(0, 0), (22, -0.14), (42, 0.14), (60, -0.05), (108, 0.0)],
        "peito.frente": [(0, 0), (8, -0.16, 'f'), (30, -0.2), (52, -0.05), (74, 0.3), (108, 0.36)],
        "cabeca.frente": [(0, 0), (8, -0.3, 'f'), (28, -0.5), (54, -0.35), (76, 0.4), (108, 0.5)],
        **_todos("clavicula_%s.sobe", [(0, 0), (22, 0.45), (48, 0.5), (66, -0.25), (108, -0.3)]),
        "braco_d.frente": [(0, 0), (8, 0.6, 'f'), (24, 2.5), (34, 2.2), (44, 2.7), (54, 2.3), (70, 0.8, 'b'), (108, 0.6)],
        "braco_e.frente": [(0, 0), (8, 0.2, 'f'), (28, 2.2), (38, 2.7), (48, 2.2), (58, 2.5), (74, 0.9, 'b'), (108, 0.7)],
        "braco_d.abre": [(0, 0), (12, 0.8), (26, 0.2), (44, 0.35), (54, 0.4), (72, 0.7), (108, 0.8)],
        "braco_e.abre": [(0, 0), (12, 0.8), (28, 0.35), (44, 0.15), (56, 0.4), (76, 0.7), (108, 0.8)],
        "braco_d.cotovelo": [(0, 0), (24, 0.6), (34, 1.1), (44, 0.4), (54, 0.9), (72, 0.2), (108, 0.1)],
        "braco_e.cotovelo": [(0, 0), (28, 1.1), (38, 0.4), (48, 1.0), (58, 0.6), (76, 0.2), (108, 0.1)],
        **_todos("braco_%s.pulso", [(0, 0), (26, -0.4), (44, 0.4), (56, -0.3), (74, 0.3), (108, 0.2)]),
    }, None, olha=0.0,
        pes_livres={"d": [(0, (0, 0, 0)), (30, (0.0, 0, 0)), (70, (0.06, -0.02, 0.0))], "e": [(0, (0, 0, 0)), (30, (0, 0, 0)), (70, (-0.06, -0.02, 0.0))]}),

    # Fúria: abraça a barriga, incha tremendo e estoura para cima.
    "furia": Queda(100, 48, {
        "quadril.y": [(0, 0), (18, 0.03), (42, 0.04), (48, -0.02, 'b'), (72, -0.01), (100, 0)],
        "quadril.z": [(0, 0), (18, -0.09), (42, -0.13), (48, 0.02, 'b'), (52, 0.03, 'f'), (60, -0.05, 'b'), (72, -0.02), (100, 0)],
        "quadril.frente": [(0, 0), (18, 0.16), (42, 0.2), (48, -0.14, 'b'), (72, -0.1), (100, 0)],
        "coluna.frente": [(0, 0), (18, 0.3), (42, 0.42), (48, -0.28, 'b'), (72, -0.18), (99, 0)],
        "peito.frente": [(0, 0), (18, 0.18), (42, 0.26), (48, -0.24, 'b'), (72, -0.16), (99, 0)],
        "peito.y": [(0, 0)],
        "cabeca.frente": [(0, 0), (18, 0.25), (42, 0.36), (50, -0.5, 'b'), (72, -0.35), (99, 0)],
        **_todos("clavicula_%s.tras", [(0, 0), (18, -0.4), (42, -0.45), (48, 0.4, 'b'), (72, 0.3), (99, 0)]),
        **_todos("clavicula_%s.sobe", [(0, 0), (42, -0.1), (49, 0.5, 'b'), (72, 0.35), (99, 0)]),
        "braco_d.frente": [(0, 0), (18, 0.75), (42, 0.8), (50, 0.25, 'b'), (66, 0.35), (100, 0)],
        "braco_e.frente": [(0, 0), (18, 0.6), (42, 0.65), (50, 0.15, 'b'), (68, 0.3), (100, 0)],
        "braco_d.abre": [(0, 0), (10, 0.5), (20, -0.25), (42, -0.35), (50, 2.35, 'b'), (64, 1.7), (74, 1.8), (100, 0)],
        "braco_e.abre": [(0, 0), (10, 0.5), (20, -0.25), (42, -0.35), (51, 2.2, 'b'), (66, 1.75), (76, 1.6), (100, 0)],
        **_todos("braco_%s.cotovelo", [(0, 0), (18, 1.5), (42, 1.7), (51, 0.3, 'b'), (68, 0.45), (100, 0)]),
        **_todos("braco_%s.pulso", [(0, 0), (42, 0.3), (52, -0.6, 'b'), (68, -0.2), (100, 0)]),
    }, {"d": [(0, 5, 0, 0), (15, 90, 0.05, 0.02), (99, 100, 0, 0)], "e": [(0, 100, -0.03, -0.02)]}, sobe=0.03, extra=_incha_e_estoura, olha=0.2),
})


# ---------------------------------------------------------------- Carapaçu: um lado cede, as garras seguram, e a torre desaba com ele

def _com_morte(nome, morte):
    fazer, base, molas = PATAS_NOVOS[nome]
    PATAS_NOVOS[nome] = (lambda fases: {**fazer(fases), "morrer": morte(fases)}, base, molas)


def _fora(l, dx, dy=0.0):
    return (dx if l == "d" else -dx, dy)


# Carapaçu: o tranco joga o castelo para um lado, o sino arrebenta da trave e sai voando por cima da cabeça dele; o lado de lá
# ainda tenta erguer a pedra, perde, e ele tomba com a torre torta e as patas de cima encolhidas. O sino bate no chão à frente.
SINO_SOLTA, SINO_CHAO = 23, 59


def _sino_cai(g):
    """Depois de `SINO_SOLTA` o sino não é mais da torre: voa, bate no chão no `SINO_CHAO`, quica e deita de lado."""
    malha = next(o for o in bpy.data.objects if o.type == 'MESH' and "sino" in o.vertex_groups)
    gi = malha.vertex_groups["sino"].index
    pele = [v.co.copy() for v in malha.data.vertices if any(x.group == gi and x.weight > 0.5 for x in v.groups)]

    def deitado(locais):
        """De lado no chão, a boca para o lado e um pouco para a frente, apoiado na beira da boca e no ombro."""
        meio_y = sum(v.y for v in locais) / len(locais)  # y vai de onde ele pendura até a boca
        a, b = -0.2, 0.9
        for _ in range(24):
            k = (a + b) / 2
            q = Vector((0, 1, 0)).rotation_difference(Vector((0.85, -0.5, k)))
            z = [(v.y > meio_y, (q @ v).z) for v in locais]
            if min(z_ for boca, z_ in z if boca) < min(z_ for boca, z_ in z if not boca):
                a = k  # só a boca encosta: ergue a boca
            else:
                b = k
        return q

    def depois(esq, po, f):
        M = esq.fk(po)
        if f <= SINO_SOLTA:
            g.sino_de = M["sino"].copy()
            return
        locais = [esq.rep["sino"].inverted() @ v for v in pele]
        meio = sum(locais, Vector()) / len(locais)
        q0, c0 = g.sino_de.to_quaternion(), g.sino_de @ meio
        c1 = Vector((0.06, -0.62, 0.0))
        d = deitado(locais) @ q0.inverted()
        eixo, ang = d.to_axis_angle()
        if eixo.x < 0:  # a volta que tomba para a frente
            eixo, ang = -eixo, TAU - ang
        u = min(1.0, (f - SINO_SOLTA) / (SINO_CHAO - SINO_SOLTA))
        q = Quaternion(eixo, ang * u) @ q0
        s_ = f - SINO_CHAO
        if s_ > 0:  # chocalha até parar
            q = Quaternion((0.85, -0.5, 0.0), 0.3 * math.exp(-s_ / 6.0) * math.sin(s_ * 0.75)) @ q
        anda = u + (0.09 * (1 - math.exp(-s_ / 5.0)) if s_ > 0 else 0.0)
        c = Vector((c0.x + (c1.x - c0.x) * anda, c0.y + (c1.y - c0.y) * anda, 0.0))
        baixo = min((q @ (v - meio)).z for v in locais)
        if u < 1.0:
            sobe = 0.13
            chao = c1.z - baixo
            c.z = c0.z + sobe * u + (chao - c0.z - sobe) * u * u
            c.z = max(c.z, -baixo)
        else:
            c.z = -baixo + (0.055 * math.sin(math.pi * s_ / 9.0) if s_ < 9 else 0.012 * math.sin(math.pi * (s_ - 9) / 5.0) if s_ < 14 else 0.0)
        W = Matrix.Translation(c - q @ meio) @ q.to_matrix().to_4x4()
        base = (M[esq.pai["sino"]] @ esq.loc["sino"]).inverted() @ W
        po["sino"] = [base.to_quaternion(), base.to_translation()]
    return depois


def _morte_carapacu(fases):
    g = golpe_patas(fases, 104, 56, {
        "raiz.z": [(0, 0), (8, 0.035, 'f'), (22, -0.095, 'b'), (26, -0.08, 'f'), (44, -0.04), (56, -0.123, 'b'), (60, -0.108, 'f'), (65, -0.122, 'b'), (104, -0.122)],
        "raiz.y": [(0, 0), (8, 0.05, 'f'), (22, 0.0, 'b'), (44, 0.02), (56, -0.01, 'b'), (104, -0.01)],
        "raiz.x": [(0, 0), (8, -0.015), (22, 0.045, 'b'), (44, 0.015), (56, 0.05, 'b'), (104, 0.05)],
        "corpo.lado": [(0, 0), (8, -0.06), (22, 0.25, 'b'), (27, 0.21, 'f'), (44, 0.05), (48, 0.06), (56, 0.36, 'b'), (61, 0.31, 'f'), (66, 0.34, 'b'), (104, 0.34)],
        "corpo.frente": [(0, 0), (8, -0.16, 'f'), (22, 0.09, 'b'), (44, -0.08), (56, 0.09, 'b'), (104, 0.09)],
        "corpo.giro": [(0, 0), (8, -0.05), (22, 0.05), (44, 0.0), (56, 0.09), (104, 0.09)],
        "cabeca.frente": [(0, 0), (8, -0.12, 'f'), (22, 0.06), (44, -0.12), (56, 0.1, 'b'), (104, 0.1)],
        "garra_d.dedo": [(0, 0), (8, 0.7, 'f'), (22, 0.2), (44, 0.4), (58, 0.9, 'b'), (68, 0.55), (104, 0.55)],
        "garra_e.dedo": [(0, 0), (8, 0.8, 'f'), (22, 0.3), (44, 0.3), (58, 0.8, 'b'), (69, 0.45), (104, 0.45)],
    }, {"garra_d": ([(4, _GD), (9, (0.3, -0.36, 0.42), 'f'), (22, (0.27, -0.42, 0.02), 'b'), (44, (0.27, -0.42, 0.02)), (57, (0.4, -0.36, 0.02), 'b'), (104, (0.4, -0.36, 0.02))], [(1, 0), (8, 1), (104, 1)]),
        "garra_e": ([(4, _GE), (9, (-0.34, -0.38, 0.46), 'f'), (22, (-0.32, -0.44, 0.24)), (30, (-0.24, -0.45, 0.02), 'b'), (46, (-0.24, -0.45, 0.02)), (52, (-0.28, -0.42, 0.26)), (62, (-0.27, -0.44, 0.02), 'b'), (104, (-0.27, -0.44, 0.02))], [(1, 0), (8, 1), (104, 1)])},
        extra=lambda P, f, sg=1: (P.gira("corpo", X, 0.012 * tr(f, [(28, 0), (46, 1, 'l'), (52, 0)]) * math.sin(f * 2.9)),
                                  [P.gira(f"olho_{l}", X, tr(f, [(0, 0), (54, 0), (70, 1.0), (104, 1.0)])) for l in "de"]),
        patas={**{f"pata{i}_d": [(12 + i, 22, _fora("d", 0.035)), (48, 56, _fora("d", 0.06, 0.0))] for i in range(1, 4)},
               "pata1_e": [(50, 74, (0.07, 0.06, 0.13), [(57, (-0.02, -0.03, 0.17)), (64, (0.05, 0.05, 0.1))])],
               "pata2_e": [(51, 76, (0.09, 0.0, 0.17), [(58, (-0.03, 0.0, 0.2)), (66, (0.06, 0.0, 0.13))])],
               "pata3_e": [(52, 78, (0.05, -0.08, 0.12), [(59, (-0.02, 0.0, 0.15)), (67, (0.04, -0.06, 0.09))])]})
    g.depois = _sino_cai(g)
    g.molas = [MOLAS_CARA[0]]
    return g


_com_morte("col_carapacu", _morte_carapacu)


# ---------------------------------------------------------------- Tecelão: pendurado nos próprios fios, que arrebentam um a um

def _marionete(fases):
    """Agarra os fios lá em cima; cada um que arrebenta larga uma garra e um lado cede. No último o casulo desaba, e as patas se
    fecham por cima dele, como as de toda aranha que morre."""
    def garra(i, l, cai, alto, baixo):
        sg = 1 if l == "d" else -1
        a, b = (sg * alto[0], *alto[1:]), (sg * baixo[0], *baixo[1:])
        cima, solta = (sg * .1, -.2, 1), (sg * -.3, -.5, -.6)
        return {f"braco{i}_{l}": ([(2, (sg * _REPOUSO[f"braco{i}"][0][0], *_REPOUSO[f"braco{i}"][0][1:])), (14, a), (cai, a), (cai + 9, b, 'b'), (104, b)],
                                  [(0, 0), (9, 1), (104, 1)], [(2, cima), (cai, cima), (cai + 9, solta, 'b'), (104, solta)], "corpo")}
    r = {}
    r.update(garra(1, "d", 46, (.12, -.30, .76), (.10, -.42, .365)))
    r.update(garra(1, "e", 62, (.12, -.30, .76), (.07, -.40, .355)))
    r.update(garra(2, "e", 30, (.22, -.28, .62), (.17, -.38, .335)))
    r.update(garra(2, "d", 62, (.22, -.28, .62), (.15, -.36, .335)))

    def fecha(n, l, de):
        """A pata larga o chão, abre no susto e se encolhe para baixo do corpo, a ponta para dentro."""
        x, y, _z = MEMBROS_TEC[n][3]
        sg = 1 if l == "d" else -1
        fim = (sg * -x * .42, -(y - .02) * .42, .10)
        return [(de, de + 26, fim, [(de + 8, (sg * .02, 0, .13)), (de + 17, (sg * -x * .25, -(y - .02) * .25, .2))])]
    ordem = {("pata2", "e"): 66, ("pata1", "d"): 68, ("pata3", "e"): 70, ("pata2", "d"): 71, ("pata1", "e"): 73, ("pata3", "d"): 75}
    return golpe_patas(fases, 104, 62, {
        "raiz.z": [(0, 0), (6, -0.02), (16, 0.05), (30, 0.045), (35, -0.02, 'b'), (38, -0.005, 'f'), (46, -0.01), (52, -0.07, 'b'), (55, -0.06, 'f'), (62, -0.065), (71, -0.185, 'b'), (74, -0.175, 'f'), (78, -0.185), (104, -0.19)],
        "raiz.x": [(0, 0), (30, 0), (37, -0.03), (46, -0.02), (54, 0.03), (62, 0.02), (71, 0), (104, 0)],
        "raiz.y": [(0, 0), (6, 0.04, 'f'), (30, 0.02), (71, -0.02), (104, -0.02)],
        "corpo.lado": [(0, 0), (30, 0), (37, -0.13, 'b'), (46, -0.1), (54, 0.14, 'b'), (62, 0.11), (72, 0.03), (104, 0.03)],
        "corpo.frente": [(0, 0), (6, -0.1, 'f'), (16, -0.3), (30, -0.26), (37, -0.18, 'b'), (54, -0.05, 'b'), (62, -0.06), (71, 0.12, 'b'), (78, 0.1), (104, 0.12)],
        "abdome.frente": [(0, 0), (16, 0.2), (30, 0.18), (54, 0.05), (70, -0.12, 'b'), (74, -0.06, 'f'), (80, -0.1), (104, -0.1)],
        "abdome.lado": [(0, 0), (37, -0.06, 'b'), (54, 0.08, 'b'), (72, 0.04), (104, 0.04)],
        "cabeca.frente": [(0, 0), (6, -0.2, 'f'), (20, -0.15), (54, 0.1), (74, 0.3, 'b'), (88, 0.36), (104, 0.36)],
        "cabeca.lado": [(0, 0), (37, 0.15), (54, -0.18), (74, 0.12), (104, 0.14)],
    }, r, sobe=0.03, patas={f"{n}_{l}": fecha(n, l, q) for (n, l), q in ordem.items()}, extra=_fia([(0, 0), (30, 4.0), (46, 9.0), (62, 13.0), (95, 18.0, 'f')]))


_com_morte("col_tecelao", _marionete)
