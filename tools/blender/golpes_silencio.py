# Clipes do Silêncio (13,2 m por unidade, 1,6 m/s). Trilhas e classes em golpes_colossos.py.
#
# É o único colosso que não pisa: paira um metro acima do chão, com as botas penduradas e o manto escorrendo. O corpo não
# tem peso, tem intenção: demora, demora, e o golpe já aconteceu. Depois da pancada ele fica imóvel (os outros ainda estão
# caindo) e só o pano continua andando. Por isso as molas estão nas tiras do manto e nas botas, nunca nos braços.
#
# Canais além dos comuns: pe_d.ponta (bico da bota para baixo), dedos_d.fecha (garra: + fecha, - abre), saia.abre (as
# duas tiras e as pernas abrem em roda), manto_f.abre e manto_t.abre (tira da frente e tira de trás, para fora).
V_SIL = 1.6 / 13.2

BASE_SIL = {"quadril.z": 0.085, "quadril.frente": 0.05, "coluna.frente": 0.12, "peito.frente": 0.1, "cabeca.frente": 0.12,
            "perna_d.coxa": -0.16, "perna_e.coxa": 0.04, "perna_d.joelho": 0.42, "perna_e.joelho": 0.24, "pe_d.ponta": 0.75, "pe_e.ponta": 0.6}
for _l, _k in (("d", 1.0), ("e", 0.8)):
    BASE_SIL.update({f"braco_{_l}.frente": 0.3 * _k, f"braco_{_l}.abre": 0.16, f"braco_{_l}.cotovelo": 0.55 * _k, f"braco_{_l}.pulso": -0.15,
                     f"dedos_{_l}.fecha": 0.15})

PANO = [Mola(["manto_f_a", "manto_t_a"], 1.9, 0.38, 0.8), Mola(["manto_f_b", "manto_f_c", "manto_t_b", "manto_t_c"], 1.6, 0.3, 0.9),
        Mola(["perna_d_b", "perna_e_b"], 1.7, 0.42, 0.6), Mola(["pe_d", "pe_e"], 2.0, 0.35, 0.6)]


class Vulto(Golpe):
    def pose(self, base, f):
        P = pose_do_golpe(self, base, f)

        def q(n):
            return base.get(n, 0.0) + (tr(f, self.trilhas[n]) if n in self.trilhas else 0.0)
        pano(P, f / 30.0, q("saia.abre"), q("manto_f.abre"), q("manto_t.abre"))
        for l, sg in LADOS:
            P.gira(f"pe_{l}", X, q(f"pe_{l}.ponta"))
            P.gira(f"dedos_{l}", X, q(f"dedos_{l}.fecha"))
            P.gira(f"dedos_{l}", Y, sg * 0.35 * q(f"dedos_{l}.fecha"))
        return P


def pano(P, t, saia=0.0, frente=0.0, tras=0.0, vento=1.0):
    """Manto e pernas no ar: nunca param de todo. `t` em segundos."""
    for i, (n, sg, k) in enumerate((("f", -1, frente), ("t", 1, tras))):
        for j, seg in enumerate("abc"):
            P.gira(f"manto_{n}_{seg}", X, sg * (0.75 * saia + k) * (0.6 if j == 0 else 0.3) + 0.06 * vento * (j + 1) * math.sin(TAU * (0.5 * t - 0.17 * j + 0.4 * i)))
            P.gira(f"manto_{n}_{seg}", Y, 0.04 * vento * (j + 1) * math.sin(TAU * (0.25 * t - 0.14 * j + 0.3 * i)))
    for l, sg in LADOS:
        P.gira(f"perna_{l}_a", Y, -sg * 0.55 * saia)
        P.gira(f"perna_{l}_a", X, 0.035 * vento * math.sin(TAU * (0.5 * t + 0.27 * sg)))
        P.gira(f"perna_{l}_b", X, 0.05 * vento * math.sin(TAU * (0.5 * t + 0.27 * sg - 0.12)))


def _par(canal, pts):
    return {canal % "d": pts, canal % "e": pts}


def _solucos(P, f, sg=1):
    """Lágrimas: dois soluços com o rosto nas mãos, e na cabeça jogada para trás um tremor fino."""
    k = pulso(f, 16, 5) + 0.8 * pulso(f, 24, 5)
    P.gira("coluna", X, 0.09 * k)
    P.gira("cabeca", X, 0.12 * k)
    for l, s_ in LADOS:
        P.gira(f"clavicula_{l}", Y, -s_ * 0.16 * k)
    t = tr(f, [(38, 0), (42, 1), (58, 0.6), (66, 0)])
    P.gira("cabeca", Y, 0.03 * t * math.sin(f * 1.9))


def _jorra(P, f, sg=1):
    """Sopro: o corpo inteiro treme enquanto o jato sai, como quem segura uma mangueira."""
    t = tr(f, [(14, 0), (36, 0.5, 'l'), (43, 0), (45, 1, 'l'), (66, 0.8), (72, 0)])
    P.gira("coluna", X, 0.02 * t * math.sin(f * 2.3))
    P.gira("peito", Z, 0.025 * t * math.sin(f * 1.7 + 1.0))
    P.gira("cabeca", X, 0.03 * t * math.sin(f * 2.9))


def _cresce(P, f, sg=1):
    """Onda Muda: um tremor que cresce com os braços e morre de uma vez no corte."""
    t = tr(f, [(20, 0), (60, 1, 'l'), (63, 0)])
    for l, s_ in LADOS:
        P.gira(f"braco_{l}_a", X, 0.025 * t * math.sin(f * 2.6 + s_))
        P.gira(f"dedos_{l}", X, 0.09 * t * math.sin(f * 3.4 + 2 * s_))
    P.gira("cabeca", Y, 0.02 * t * math.sin(f * 2.2))


SILENCIO = {
    # Garras: recua como quem vai embora, a mão sobe aberta atrás do capuz e rasga o ar na diagonal, até o quadril do outro lado.
    "garras": Vulto(56, 28, {
        "quadril.y": [(0, 0), (14, 0.06), (22, 0.07), (28, -0.13, 'b'), (40, -0.12), (56, 0)],
        "quadril.x": [(0, 0), (22, 0.04), (28, -0.02, 'b'), (40, -0.03), (56, 0)],
        "quadril.z": [(0, 0), (14, 0.02), (22, 0.05), (28, -0.02, 'b'), (33, -0.035, 'f'), (42, -0.02), (56, 0)],
        "quadril.giro": [(0, 0), (14, 0.4), (22, 0.5), (28, -0.3, 'b'), (33, -0.52, 'f'), (42, -0.46), (56, 0)],
        "quadril.frente": [(0, 0), (16, -0.12), (22, -0.14), (28, 0.3, 'b'), (42, 0.26), (56, 0)],
        "quadril.lado": [(0, 0), (14, 0.1), (22, 0.14), (28, -0.1, 'b'), (33, -0.16, 'f'), (42, -0.14), (56, 0)],
        "coluna.giro": [(0, 0), (15, 0.4), (23, 0.48), (28, -0.3, 'b'), (33, -0.5, 'f'), (42, -0.42), (55, 0)],
        "coluna.frente": [(0, 0), (16, -0.2), (23, -0.24), (28, 0.34, 'b'), (33, 0.42, 'f'), (42, 0.36), (55, 0)],
        "coluna.lado": [(0, 0), (16, 0.14), (23, 0.18), (28, -0.16, 'b'), (42, -0.18), (55, 0)],
        "peito.giro": [(0, 0), (16, 0.22), (24, 0.28), (28, -0.2, 'b'), (33, -0.34, 'f'), (42, -0.3), (55, 0)],
        "peito.frente": [(0, 0), (18, -0.12), (24, -0.14), (28, 0.14, 'b'), (42, 0.12), (55, 0)],
        "cabeca.frente": [(0, 0), (20, -0.1), (28, 0.1, 'b'), (42, 0.08), (56, 0)],
        "clavicula_d.sobe": [(0, 0), (16, 0.35), (23, 0.55), (28, 0.0, 'b'), (34, -0.15, 'f'), (54, 0)],
        "clavicula_d.tras": [(0, 0), (16, 0.45), (23, 0.5), (28, -0.4, 'b'), (42, -0.35), (54, 0)],
        "braco_d.frente": [(0, 0), (10, -0.35), (18, 0.0), (24, 0.25), (28, 1.25, 'b'), (33, 1.0, 'f'), (42, 0.85), (56, 0)],
        "braco_d.abre": [(0, 0), (10, 0.85), (18, 1.75), (24, 2.1), (28, 0.1, 'b'), (33, -0.35, 'f'), (42, -0.3), (56, 0)],
        "braco_d.cotovelo": [(0, 0), (12, 0.4), (22, 0.75), (25, 0.55), (28, -0.4, 'b'), (34, -0.1), (56, 0)],
        "braco_d.pulso": [(0, 0), (18, -0.45), (25, -0.6), (29, 0.35, 'b'), (42, 0.3), (56, 0)],
        "dedos_d.fecha": [(0, 0), (12, -0.35), (24, -0.6), (28, -0.35, 'b'), (34, 0.55), (42, 0.5), (56, 0)],
        "braco_e.frente": [(0, 0), (16, 0.75), (24, 0.85), (30, -0.75, 'b'), (42, -0.65), (56, 0)],
        "braco_e.abre": [(0, 0), (16, 0.1), (24, 0.05), (30, 0.7, 'b'), (42, 0.6), (56, 0)],
        "braco_e.cotovelo": [(0, 0), (16, 0.55), (24, 0.6), (30, 0.1, 'b'), (56, 0)],
        "dedos_e.fecha": [(0, 0), (22, 0.4), (30, -0.4, 'b'), (42, -0.3), (56, 0)],
        "perna_d.coxa": [(0, 0), (20, 0.25), (28, -0.4, 'b'), (34, -0.55, 'f'), (56, 0)],
        "perna_e.coxa": [(0, 0), (20, 0.4), (28, -0.5, 'b'), (34, -0.65, 'f'), (56, 0)],
        "manto_t.abre": [(0, 0), (20, -0.2), (30, 0.8, 'b'), (40, 0.5), (56, 0)],
        "manto_f.abre": [(0, 0), (20, 0.5), (30, -0.4, 'b'), (40, -0.2), (56, 0)],
    }, None, {"d": ([(22, (0.42, 0.04, 0.98)), (25, (0.33, -0.3, 0.9), 'l'), (27, (0.12, -0.52, 0.66), 'l'), (28, (-0.04, -0.56, 0.5), 'l'), (30, (-0.24, -0.46, 0.33), 'l'),
                     (33, (-0.35, -0.28, 0.24), 'f'), (56, (-0.35, -0.24, 0.24))], [(22, 0), (25, 1), (34, 1), (44, 0)])},
        anda=V_SIL, lados=True),

    # Manto: fecha-se no próprio pano como um botão de flor, torce para um lado e abre rodando a volta inteira.
    "manto": Vulto(82, 36, {
        "quadril.z": [(0, 0), (20, -0.055), (27, -0.06), (36, 0.05, 'b'), (52, 0.03), (82, 0)],
        "quadril.giro": [(0, 0), (20, 0.75), (27, 0.85), (31, 0.15), (36, -2.2, 'l'), (42, -4.7, 'l'), (56, -TAU, 'f'), (82, -TAU)],
        "quadril.lado": [(27, 0), (34, 0.1), (44, -0.06), (56, 0)],
        "coluna.frente": [(0, 0), (20, 0.42), (27, 0.5), (35, -0.2, 'b'), (52, -0.12), (81, 0)],
        "peito.frente": [(0, 0), (20, 0.25), (27, 0.3), (35, -0.15, 'b'), (52, -0.1), (81, 0)],
        "cabeca.frente": [(0, 0), (20, 0.3), (27, 0.35), (36, -0.25, 'b'), (52, -0.15), (82, 0)],
        "coluna.giro": [(0, 0), (20, 0.3), (28, 0.4), (36, -0.35), (50, -0.2), (70, 0)],
        **_par("clavicula_%s.tras", [(0, 0), (20, -0.45), (27, -0.5), (35, 0.35, 'b'), (52, 0.25), (80, 0)]),
        **_par("clavicula_%s.sobe", [(0, 0), (20, 0.1), (35, 0.25, 'b'), (52, 0.1), (80, 0)]),
        **_par("braco_%s.frente", [(0, 0), (12, 0.7), (20, 0.85), (27, 0.9), (34, -0.1, 'b'), (52, -0.15), (82, 0)]),
        **_par("braco_%s.abre", [(0, 0), (8, 0.2), (20, -0.5), (27, -0.55), (35, 1.45, 'b'), (46, 1.3), (58, 0.7), (82, 0)]),
        **_par("braco_%s.cotovelo", [(0, 0), (20, 1.2), (27, 1.3), (35, -0.45, 'b'), (50, -0.35), (82, 0)]),
        **_par("dedos_%s.fecha", [(0, 0), (20, 0.6), (27, 0.7), (35, -0.5, 'b'), (52, -0.3), (82, 0)]),
        **_par("perna_%s.coxa", [(0, 0), (20, 0.75), (27, 0.85), (35, 0.0, 'b'), (82, 0)]),
        **_par("perna_%s.joelho", [(0, 0), (20, 0.9), (27, 1.0), (35, -0.15, 'b'), (56, 0.0), (82, 0)]),
        "saia.abre": [(0, 0), (20, -0.3), (27, -0.35), (36, 1.25, 'b'), (46, 1.0), (62, 0.25), (82, 0)],
    }, olha=0.0),

    # Mãos: mergulha os braços na própria sombra e puxa três vezes; a cada puxão uma mão enorme fecha debaixo de alguém.
    "maos": Vulto(104, 36, {
        "quadril.y": [(0, 0), (14, 0.05), (24, -0.05, 'b'), (72, -0.05), (88, 0.02), (104, 0)],
        "quadril.z": [(0, 0), (13, 0.05), (24, -0.15, 'b'), (33, -0.17), (36, -0.135, 'b'), (46, -0.17), (51, -0.135, 'b'), (61, -0.175), (66, -0.1, 'b'), (76, -0.1), (90, 0.02), (104, 0)],
        "quadril.lado": [(24, 0), (33, 0.04), (36, -0.1, 'b'), (46, -0.06), (51, 0.1, 'b'), (61, 0.03), (66, 0), (104, 0)],
        "quadril.frente": [(0, 0), (13, -0.15), (24, 0.5, 'b'), (33, 0.56), (36, 0.46, 'b'), (46, 0.56), (51, 0.46, 'b'), (61, 0.6), (66, 0.32, 'b'), (76, 0.32), (90, -0.04), (104, 0)],
        "coluna.frente": [(0, 0), (13, -0.25), (24, 0.55, 'b'), (33, 0.62), (36, 0.5, 'b'), (46, 0.62), (51, 0.5, 'b'), (61, 0.65), (66, 0.36, 'b'), (76, 0.36), (90, -0.05), (103, 0)],
        "coluna.giro": [(24, 0), (33, -0.08), (36, 0.28, 'b'), (46, 0.1), (51, -0.28, 'b'), (61, 0), (104, 0)],
        "peito.frente": [(0, 0), (13, -0.15), (24, 0.16, 'b'), (66, 0.1), (76, 0.1), (103, 0)],
        "cabeca.frente": [(0, 0), (13, -0.2), (25, 0.0), (36, -0.2, 'b'), (46, 0.0), (51, -0.2, 'b'), (61, 0.0), (66, -0.4, 'b'), (76, -0.35), (104, 0)],
        **_par("clavicula_%s.sobe", [(0, 0), (13, 0.45), (24, -0.1, 'b'), (66, 0.25, 'b'), (76, 0.2), (100, 0)]),
        **_par("braco_%s.frente", [(0, 0), (13, 0.35), (24, 1.0, 'b'), (76, 0.95), (90, 0.4), (104, 0)]),
        **_par("braco_%s.abre", [(0, 0), (13, 1.6), (24, 0.05, 'b'), (76, 0.1), (90, 0.3), (104, 0)]),
        **_par("braco_%s.cotovelo", [(0, 0), (13, 0.3), (24, -0.4, 'b'), (76, 0.1), (90, 0.4), (104, 0)]),
        "dedos_d.fecha": [(0, 0), (13, -0.6), (32, -0.5), (36, 0.9, 'b'), (44, -0.4), (62, -0.4), (66, 1.0, 'b'), (80, 0.8), (104, 0)],
        "dedos_e.fecha": [(0, 0), (13, -0.6), (47, -0.5), (51, 0.9, 'b'), (59, -0.4), (62, -0.4), (66, 1.0, 'b'), (80, 0.8), (104, 0)],
        "perna_d.coxa": [(0, 0), (13, -0.1), (24, 0.35), (76, 0.3), (90, -0.1), (104, 0)],
        "perna_e.coxa": [(0, 0), (13, -0.1), (24, 0.15), (76, 0.1), (90, -0.1), (104, 0)],
        **_par("perna_%s.joelho", [(0, 0), (13, 0.1), (24, 1.35), (76, 1.2), (90, 0.2), (104, 0)]),
        "saia.abre": [(0, 0), (13, -0.1), (25, 0.55, 'b'), (66, 0.45), (90, 0.1), (104, 0)],
        "manto_t.abre": [(0, 0), (25, 0.5, 'b'), (76, 0.4), (104, 0)],
    }, None,
        {"d": ([(18, (0.3, -0.3, 0.5)), (24, (0.17, -0.42, 0.0), 'b'), (33, (0.16, -0.42, -0.1)), (36, (0.19, -0.36, 0.0), 'b'), (46, (0.17, -0.42, -0.08)), (61, (0.16, -0.42, -0.11)),
                (66, (0.2, -0.34, 0.05), 'b'), (78, (0.21, -0.33, 0.07)), (92, (0.24, -0.26, 0.3)), (104, (0.24, -0.26, 0.3))], [(17, 0), (24, 1, 'b'), (80, 1), (94, 0)]),
         "e": ([(18, (-0.3, -0.3, 0.5)), (24, (-0.17, -0.42, 0.0), 'b'), (33, (-0.16, -0.42, -0.07)), (47, (-0.16, -0.42, -0.11)), (51, (-0.19, -0.36, 0.0), 'b'), (61, (-0.16, -0.42, -0.11)),
                (66, (-0.2, -0.34, 0.05), 'b'), (78, (-0.21, -0.33, 0.07)), (92, (-0.24, -0.26, 0.3)), (104, (-0.24, -0.26, 0.3))], [(17, 0), (24, 1, 'b'), (80, 1), (94, 0)])},
        olha=0.45),

    # Onda Muda: rege. Sobe os braços como quem puxa a orquestra inteira para cima e corta: os punhos fecham e nada mais se mexe.
    "onda_muda": Vulto(114, 66, {
        "quadril.z": [(0, 0), (15, -0.045), (54, 0.13), (61, 0.14), (66, -0.03, 'b'), (69, -0.05, 'f'), (88, -0.045), (114, 0)],
        "quadril.y": [(0, 0), (15, -0.02), (54, 0.03), (66, -0.03, 'b'), (88, -0.03), (114, 0)],
        "quadril.frente": [(0, 0), (15, 0.16), (54, -0.1), (61, -0.12), (66, 0.12, 'b'), (88, 0.12), (113, 0)],
        "coluna.frente": [(0, 0), (15, 0.34), (54, -0.24), (61, -0.3), (66, 0.26, 'b'), (69, 0.32, 'f'), (88, 0.3), (113, 0)],
        "peito.frente": [(0, 0), (15, 0.18), (54, -0.18), (61, -0.22), (66, 0.14, 'b'), (88, 0.14), (113, 0)],
        "cabeca.frente": [(0, 0), (15, 0.3), (54, -0.45), (61, -0.55), (66, 0.3, 'b'), (88, 0.3), (113, 0)],
        **_par("clavicula_%s.sobe", [(0, 0), (15, -0.15), (54, 0.55), (61, 0.6), (66, 0.0, 'b'), (88, 0.0), (110, 0)]),
        **_par("clavicula_%s.tras", [(0, 0), (15, -0.3), (54, 0.35), (61, 0.45), (66, -0.4, 'b'), (88, -0.38), (110, 0)]),
        **_par("braco_%s.frente", [(0, 0), (15, 0.45), (34, 0.4), (54, 0.1), (61, 0.05), (66, 0.95, 'b'), (88, 0.95), (114, 0)]),
        **_par("braco_%s.abre", [(0, 0), (15, -0.3), (34, 0.95), (54, 2.0), (61, 2.15), (66, -0.3, 'b'), (88, -0.3), (114, 0)]),
        **_par("braco_%s.cotovelo", [(0, 0), (15, 0.2), (34, 0.1), (54, -0.25), (61, -0.2), (66, 0.95, 'b'), (88, 0.95), (114, 0)]),
        **_par("braco_%s.pulso", [(0, 0), (15, 0.35), (34, 0.5), (54, -0.2), (61, -0.35), (66, 0.4, 'b'), (88, 0.4), (113, 0)]),
        **_par("dedos_%s.fecha", [(0, 0), (15, 0.3), (40, -0.5), (61, -0.65), (66, 1.1, 'b'), (88, 1.1), (112, 0)]),
        **_par("perna_%s.coxa", [(0, 0), (15, 0.2), (54, -0.1), (66, 0.1, 'b'), (114, 0)]),
        **_par("perna_%s.joelho", [(0, 0), (15, 0.2), (54, -0.05), (66, 0.35, 'b'), (88, 0.25), (114, 0)]),
        "saia.abre": [(0, 0), (54, 0.2), (61, 0.05), (69, 1.1, 'b'), (84, 0.6), (114, 0)],
    }, extra=_cresce, olha=0.3),

    # Lágrimas: chora com o capuz nas mãos e joga a cabeça para trás com os braços abertos embaixo; a chuva vem depois.
    "lagrimas": Vulto(86, 40, {
        "quadril.z": [(0, 0), (12, -0.04), (28, -0.055), (40, 0.075, 'b'), (60, 0.06), (86, 0)],
        "quadril.y": [(0, 0), (12, 0.02), (40, 0.0), (86, 0)],
        "quadril.frente": [(0, 0), (12, 0.16), (28, 0.2), (40, -0.16, 'b'), (60, -0.13), (86, 0)],
        "coluna.frente": [(0, 0), (12, 0.34), (28, 0.4), (40, -0.4, 'b'), (60, -0.34), (85, 0)],
        "peito.frente": [(0, 0), (12, 0.2), (28, 0.24), (40, -0.34, 'b'), (60, -0.28), (85, 0)],
        "cabeca.frente": [(0, 0), (12, 0.35), (28, 0.45), (40, -0.7, 'b'), (60, -0.6), (85, 0)],
        **_par("clavicula_%s.tras", [(0, 0), (12, -0.4), (28, -0.45), (40, 0.45, 'b'), (60, 0.4), (84, 0)]),
        **_par("clavicula_%s.sobe", [(0, 0), (12, 0.25), (28, 0.3), (40, -0.1, 'b'), (84, 0)]),
        **_par("braco_%s.frente", [(0, 0), (12, 1.15), (28, 1.2), (40, -0.35, 'b'), (60, -0.3), (86, 0)]),
        **_par("braco_%s.abre", [(0, 0), (12, -0.35), (28, -0.4), (40, 0.95, 'b'), (60, 0.8), (86, 0)]),
        **_par("braco_%s.cotovelo", [(0, 0), (12, 1.35), (28, 1.45), (40, -0.2, 'b'), (60, -0.1), (86, 0)]),
        **_par("braco_%s.pulso", [(0, 0), (12, 0.3), (28, 0.35), (40, -0.4, 'b'), (60, -0.3), (86, 0)]),
        **_par("dedos_%s.fecha", [(0, 0), (12, 0.25), (28, 0.35), (40, -0.55, 'b'), (60, -0.4), (86, 0)]),
        **_par("perna_%s.coxa", [(0, 0), (12, 0.35), (28, 0.4), (40, -0.3, 'b'), (60, -0.25), (86, 0)]),
        "saia.abre": [(0, 0), (28, -0.15), (42, 0.6, 'b'), (60, 0.25), (86, 0)],
    }, None, {"d": ([(8, (0.13, -0.36, 0.7)), (12, (0.05, -0.37, 0.77)), (28, (0.045, -0.38, 0.7)), (33, (0.13, -0.42, 0.72))], [(5, 0), (12, 1), (28, 1), (35, 0)]),
              "e": ([(8, (-0.13, -0.36, 0.7)), (13, (-0.05, -0.38, 0.75)), (28, (-0.045, -0.39, 0.68)), (33, (-0.13, -0.42, 0.72))], [(6, 0), (13, 1), (28, 1), (35, 0)])},
        extra=_solucos, olha=0.2),

    # Sopro: enche o vazio de dentro do manto, com o peito para o céu, e cospe o corpo inteiro para a frente pelo capuz.
    "sopro": Vulto(106, 44, {
        "quadril.y": [(0, 0), (16, 0.06), (36, 0.075), (44, -0.1, 'b'), (68, -0.085), (106, 0)],
        "quadril.z": [(0, 0), (16, 0.03), (36, 0.07), (44, 0.0, 'b'), (68, 0.0), (80, -0.03), (106, 0)],
        "quadril.frente": [(0, 0), (16, -0.14), (36, -0.2), (44, 0.4, 'b'), (68, 0.36), (80, 0.3), (106, 0)],
        "coluna.frente": [(0, 0), (16, -0.26), (36, -0.36), (44, 0.4, 'b'), (68, 0.36), (80, 0.42), (105, 0)],
        "peito.frente": [(0, 0), (16, -0.22), (36, -0.36), (44, 0.16, 'b'), (68, 0.14), (80, 0.24), (105, 0)],
        "cabeca.frente": [(0, 0), (16, -0.35), (36, -0.5), (43, -0.3), (46, -0.15, 'b'), (68, -0.15), (80, 0.35), (105, 0)],
        **_par("clavicula_%s.tras", [(0, 0), (16, 0.35), (36, 0.55), (44, 0.6), (68, 0.5), (104, 0)]),
        **_par("clavicula_%s.sobe", [(0, 0), (16, 0.15), (36, 0.4), (44, 0.0, 'b'), (104, 0)]),
        **_par("braco_%s.frente", [(0, 0), (16, -0.4), (36, -0.65), (44, -1.25, 'b'), (68, -1.15), (80, -0.4), (106, 0)]),
        **_par("braco_%s.abre", [(0, 0), (16, 0.55), (36, 0.85), (44, 0.5, 'b'), (68, 0.5), (80, 0.2), (106, 0)]),
        **_par("braco_%s.cotovelo", [(0, 0), (16, -0.1), (36, -0.2), (44, -0.4, 'b'), (68, -0.35), (106, 0)]),
        **_par("dedos_%s.fecha", [(0, 0), (16, -0.3), (36, -0.5), (44, 0.8, 'b'), (68, 0.7), (106, 0)]),
        **_par("perna_%s.coxa", [(0, 0), (16, 0.15), (36, 0.25), (44, -0.6, 'b'), (68, -0.55), (106, 0)]),
        "saia.abre": [(0, 0), (36, 0.35), (44, 0.1), (106, 0)],
        "manto_t.abre": [(0, 0), (36, 0.1), (46, 1.2, 'b'), (68, 1.0), (106, 0)],
        "manto_f.abre": [(0, 0), (36, 0.4), (46, -0.9, 'b'), (68, -0.7), (106, 0)],
    }, extra=_jorra, olha=0.45),

    # Invocar: finca as duas garras no ar à frente do peito e abre a noite como uma cortina.
    "invocar": Vulto(82, 38, {
        "quadril.y": [(0, 0), (14, -0.04), (22, -0.05), (38, 0.05, 'b'), (56, 0.045), (82, 0)],
        "quadril.z": [(0, 0), (14, -0.03), (22, -0.035), (38, 0.055, 'b'), (56, 0.045), (82, 0)],
        "quadril.frente": [(0, 0), (14, 0.2), (22, 0.24), (38, -0.14, 'b'), (56, -0.12), (81, 0)],
        "coluna.frente": [(0, 0), (14, 0.2), (22, 0.24), (38, -0.24, 'b'), (56, -0.2), (81, 0)],
        "peito.frente": [(0, 0), (14, 0.05), (22, 0.08), (38, -0.28, 'b'), (56, -0.22), (81, 0)],
        "cabeca.frente": [(0, 0), (22, 0.05), (38, -0.2, 'b'), (56, -0.15), (81, 0)],
        **_par("clavicula_%s.tras", [(0, 0), (14, -0.45), (22, -0.5), (38, 0.5, 'b'), (56, 0.45), (80, 0)]),
        **_par("braco_%s.frente", [(0, 0), (14, 1.1), (22, 1.15), (38, 0.75, 'b'), (56, 0.65), (82, 0)]),
        **_par("braco_%s.abre", [(0, 0), (14, -0.25), (22, -0.3), (38, 1.35, 'b'), (56, 1.2), (82, 0)]),
        **_par("braco_%s.cotovelo", [(0, 0), (14, 0.35), (22, 0.3), (38, 0.2, 'b'), (56, 0.15), (82, 0)]),
        **_par("dedos_%s.fecha", [(0, 0), (12, -0.5), (18, 0.6, 'b'), (38, 0.8), (42, -0.6, 'b'), (56, -0.4), (82, 0)]),
        **_par("perna_%s.coxa", [(0, 0), (22, -0.25), (38, 0.2, 'b'), (56, 0.15), (82, 0)]),
        "saia.abre": [(0, 0), (22, -0.1), (40, 0.55, 'b'), (56, 0.3), (82, 0)],
    }, None, {"d": ([(9, (0.16, -0.4, 0.72)), (14, (0.04, -0.47, 0.72), 'b'), (22, (0.03, -0.48, 0.71)), (30, (0.18, -0.44, 0.72)), (38, (0.5, -0.2, 0.74), 'b'), (56, (0.5, -0.18, 0.72))],
                    [(6, 0), (14, 1), (46, 1), (62, 0)]),
              "e": ([(9, (-0.16, -0.4, 0.72)), (14, (-0.04, -0.47, 0.72), 'b'), (22, (-0.03, -0.48, 0.71)), (30, (-0.18, -0.44, 0.72)), (38, (-0.5, -0.2, 0.74), 'b'), (56, (-0.5, -0.18, 0.72))],
                    [(6, 0), (14, 1), (46, 1), (62, 0)])}, olha=0.4),

    # Troca de ato: o manto desaba vazio no chão, um instante de nada, e ele se ergue de dentro do pano, maior.
    "rugido": Vulto(92, 42, {
        "quadril.z": [(0, 0), (10, 0.02), (24, -0.27, 'b'), (33, -0.28), (42, 0.17, 'b'), (62, 0.14), (92, 0)],
        "quadril.y": [(0, 0), (24, 0.03), (42, 0.0), (92, 0)],
        "quadril.frente": [(0, 0), (24, 0.45, 'b'), (33, 0.5), (42, -0.16, 'b'), (62, -0.13), (91, 0)],
        "coluna.frente": [(0, 0), (24, 0.75, 'b'), (33, 0.8), (42, -0.32, 'b'), (62, -0.26), (91, 0)],
        "peito.frente": [(0, 0), (24, 0.35, 'b'), (33, 0.4), (42, -0.3, 'b'), (62, -0.24), (91, 0)],
        "cabeca.frente": [(0, 0), (24, 0.55, 'b'), (33, 0.6), (43, -0.6, 'b'), (62, -0.5), (91, 0)],
        **_par("clavicula_%s.sobe", [(0, 0), (24, -0.25), (33, -0.25), (42, 0.55, 'b'), (62, 0.45), (90, 0)]),
        **_par("braco_%s.frente", [(0, 0), (24, 0.55, 'b'), (33, 0.6), (42, 0.2, 'b'), (62, 0.15), (92, 0)]),
        **_par("braco_%s.abre", [(0, 0), (24, 0.3), (33, 0.25), (42, 2.05, 'b'), (62, 1.8), (76, 0.8), (92, 0)]),
        **_par("braco_%s.cotovelo", [(0, 0), (24, 0.5), (33, 0.6), (42, -0.35, 'b'), (62, -0.25), (92, 0)]),
        **_par("dedos_%s.fecha", [(0, 0), (24, 0.5), (33, 0.6), (42, -0.65, 'b'), (62, -0.5), (92, 0)]),
        **_par("perna_%s.coxa", [(0, 0), (24, 1.15, 'b'), (33, 1.2), (42, -0.1, 'b'), (92, 0)]),
        **_par("perna_%s.joelho", [(0, 0), (24, 1.7, 'b'), (33, 1.75), (42, -0.1, 'b'), (92, 0)]),
        "saia.abre": [(0, 0), (24, 0.7, 'b'), (33, 0.6), (44, 1.2, 'b'), (62, 0.5), (92, 0)],
    }, olha=0.1),

    "dano": Vulto(18, 5, {
        "quadril.y": [(0, 0), (5, 0.05, 'f'), (18, 0)],
        "quadril.z": [(0, 0), (6, 0.02), (18, 0)],
        "coluna.frente": [(0, 0), (4, -0.26, 'f'), (18, 0)],
        "cabeca.frente": [(0, 0), (5, -0.4, 'f'), (18, 0)],
        "cabeca.lado": [(0, 0), (5, 0.2), (18, 0)],
        **_par("braco_%s.frente", [(0, 0), (6, 0.4), (18, 0)]),
        **_par("braco_%s.abre", [(0, 0), (6, 0.45), (18, 0)]),
        **_par("dedos_%s.fecha", [(0, 0), (6, -0.5), (18, 0)]),
        "saia.abre": [(0, 0), (7, 0.5), (18, 0)],
    }, olha=0.0),
}


def _parado(t):
    """Quatro segundos: respira sem ar, procura com o capuz e, uma vez, a cabeça pende de lado de repente."""
    P = Pose()
    q = t * 120.0
    v = dict(BASE_SIL)
    v["quadril.z"] += 0.014 * onda(t, 2) + 0.004 * onda(t, 4, 0.2)
    P.move("quadril", (0.012 * onda(t, 1, 0.1), 0.0, v["quadril.z"]))
    P.gira("quadril", X, v["quadril.frente"] + 0.015 * onda(t, 2, 0.3))
    P.gira("quadril", Y, 0.02 * onda(t, 1, 0.35))
    P.gira("coluna", X, v["coluna.frente"] + 0.025 * onda(t, 2, 0.2))
    P.gira("coluna", Z, 0.05 * onda(t, 1))
    P.gira("peito", X, v["peito.frente"] + 0.02 * onda(t, 2, 0.12))
    P.gira("cabeca", X, v["cabeca.frente"] + 0.03 * onda(t, 2, 0.05))
    P.gira("cabeca", Z, 0.22 * onda(t, 1, 0.08))
    P.gira("cabeca", Y, tr(q, [(66, 0), (71, 0.3, 'f'), (92, 0.27), (108, 0)]))
    for l, sg in LADOS:
        f = 0.0 if sg > 0 else 0.37
        braco(P, l, sg, frente=v[f"braco_{l}.frente"] + 0.07 * onda(t, 1, f), abre=v[f"braco_{l}.abre"] + 0.035 * onda(t, 2, f),
              cotovelo=v[f"braco_{l}.cotovelo"] + 0.08 * onda(t, 1, f + 0.1), pulso=v[f"braco_{l}.pulso"] + 0.12 * onda(t, 1, f + 0.2))
        P.gira(f"dedos_{l}", X, v[f"dedos_{l}.fecha"] + 0.28 * onda(t, 2, f + 0.3))
        perna(P, l, coxa=v[f"perna_{l}.coxa"], joelho=v[f"perna_{l}.joelho"], sg=sg)
        P.gira(f"pe_{l}", X, v[f"pe_{l}.ponta"] + 0.08 * onda(t, 2, f))
    pano(P, t * 4.0)
    return P


def _andar(t):
    """Desliza deitado no ar: o capuz puxa, as mãos ficam para trás e as botas vão por último."""
    P = Pose()
    P.move("quadril", (0.02 * onda(t, 1), 0.0, BASE_SIL["quadril.z"] + 0.016 * onda(t, 2)))
    P.gira("quadril", X, 0.3 + 0.03 * onda(t, 2, 0.25))
    P.gira("quadril", Y, 0.05 * onda(t, 1, 0.25))
    P.gira("quadril", Z, 0.05 * onda(t, 1, 0.1))
    P.gira("coluna", X, 0.16 + 0.03 * onda(t, 2, 0.15))
    P.gira("coluna", Z, -0.07 * onda(t, 1, 0.05))
    P.gira("peito", X, 0.08)
    P.gira("cabeca", X, -0.12 + 0.03 * onda(t, 2, 0.05))
    P.gira("cabeca", Y, 0.05 * onda(t, 1, 0.4))
    for l, sg in LADOS:
        f = 0.0 if sg > 0 else 0.5
        braco(P, l, sg, frente=-0.12 + 0.16 * onda(t, 1, f), abre=0.3 + 0.05 * onda(t, 2, f), cotovelo=0.35 + 0.12 * onda(t, 1, f - 0.1), pulso=0.2 * onda(t, 1, f - 0.2))
        P.gira(f"dedos_{l}", X, 0.05 + 0.25 * onda(t, 1, f + 0.3))
        perna(P, l, coxa=-0.5 + 0.1 * onda(t, 1, f + 0.5), joelho=0.42 + 0.12 * onda(t, 1, f + 0.35), sg=sg)
        P.gira(f"pe_{l}", X, 0.8 + 0.12 * onda(t, 1, f + 0.2))
    pano(P, t * 2.0, 0.0, -0.45, 0.45, 1.4)
    return P


def _morrer(f):
    """O manto se esvazia: leva as garras ao capuz, some de dentro dele, e o pano desce sozinho, dobra e se estende no chão."""
    P = Pose()
    v = lambda *p: tr(f, p)
    P.move("quadril", (0, v((0, 0), (10, 0.05, 'f'), (40, 0.02), (80, -0.03), (104, 0.1)), v((0, 0.085), (12, 0.13, 'f'), (34, 0.1), (62, -0.1), (80, -0.24, 'b'), (120, -0.28))))
    P.gira("quadril", X, v((0, 0.05), (10, -0.18, 'f'), (34, 0.0), (62, 0.3), (80, 0.75, 'b'), (102, 1.42, 'b'), (120, 1.45, 'f')))
    P.gira("quadril", Y, v((0, 0), (40, 0.05), (80, 0.12), (102, 0.05)))
    P.gira("quadril", Z, v((0, 0), (62, 0.0), (102, -0.22), (120, -0.22)))
    P.gira("coluna", X, v((0, 0.12), (10, -0.3, 'f'), (34, 0.2), (62, 0.45), (80, 0.55), (102, 0.1, 'b'), (120, 0.08)))
    P.gira("coluna", Z, v((0, 0), (60, 0.0), (102, 0.16)))
    P.gira("peito", X, v((0, 0.1), (10, -0.2, 'f'), (34, 0.2), (62, 0.3), (80, 0.3), (102, 0.03, 'b'), (120, 0.0)))
    P.gira("cabeca", X, v((0, 0.12), (10, -0.5, 'f'), (34, 0.35), (62, 0.55), (80, 0.5), (102, 0.0, 'b'), (120, 0.0)))
    P.gira("cabeca", Y, v((0, 0), (62, 0.1), (102, 0.55), (120, 0.6)))
    for l, sg in LADOS:
        a = 0 if sg > 0 else 5  # uma mão cai depois da outra
        braco(P, l, sg, frente=v((0, 0.3), (10, -0.2, 'f'), (30, 1.3), (44 + a, 1.25), (64 + a, 0.3), (82, 0.45), (102, 0.08), (120, 0.05)),
              abre=v((0, 0.16), (10, 1.1, 'f'), (30, -0.25), (44 + a, -0.2), (66 + a, 0.4), (82, 0.55), (102, 0.9 if sg > 0 else 0.5, 'b'), (120, 0.95 if sg > 0 else 0.55)),
              cotovelo=v((0, 0.5), (10, 0.1, 'f'), (30, 1.8), (44 + a, 1.7), (64 + a, 0.2), (82, 0.15), (120, 0.05)),
              pulso=v((0, -0.15), (30, 0.3), (66, -0.2), (102, 0.0)))
        P.gira(f"dedos_{l}", X, v((0, 0.15), (10, -0.6, 'f'), (30, 0.4), (66, 0.1), (104, -0.1)))
        perna(P, l, coxa=v((0, -0.1), (30, 0.1), (62, 0.8), (80, 1.0), (102, 0.1, 'b')), joelho=v((0, 0.35), (30, 0.4), (62, 1.5), (80, 1.9), (102, 0.15, 'b')),
              abre=v((0, 0), (62, 0.1), (102, 0.3 if sg > 0 else 0.12)), sg=sg)
        P.gira(f"pe_{l}", X, v((0, 0.7), (80, 0.7), (102, 0.45)))
    pano(P, f / 30.0, v((0, 0), (12, 0.5), (40, 0.1), (74, 0.5), (88, 0.6), (106, -0.2)), 0.0, 0.0, v((0, 1), (80, 1), (100, 0)))
    return P


def anim_silencio(arm):
    esq = Esqueleto(arm)
    amostrar_fluido(arm, "parado", 120, _parado, True, molas=PANO, esq=esq)
    amostrar_fluido(arm, "andar", 60, _andar, True, molas=PANO, esq=esq)
    amostrar_fluido(arm, "morrer", 120, lambda t: _morrer(t * 120.0), False, molas=PANO, esq=esq)
    gravar_golpes(arm, esq, None, BASE_SIL, SILENCIO, PANO)
    g = SILENCIO["garras"]
    gravar_golpes(arm, esq, None, BASE_SIL, {"atacar": Vulto(g.quadros, g.bate, g.trilhas, None, g.maos, g.anda, olha=g.olha)}, PANO)


CRIATURAS["col_silencio"] = {"rig": rig_silencio, "anim": anim_silencio,
                             "fotos": {"parado": [0.25], "andar": [0.25], "garras_d": [0.4, 0.5], "morrer": [1.0]}}
