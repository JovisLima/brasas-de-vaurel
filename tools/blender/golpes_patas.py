# Golpes dos colossos de muitas patas (Carapaçu e Tecelão). Mesmas trilhas de golpes_colossos.py, com outro corpo:
#   raiz.x/y/z e <osso do tronco>.x/y/z ........ desloca
#   <osso do tronco>.frente/lado/giro ........... inclina (positivo: para a frente, para o lado "d", ombro "d" para trás)
#   <braço>.frente/abre/gira/cotovelo/pulso ..... ombro, cotovelo e pulso soltos ("garra_d", "braco1_e"...)
#   <braço>.dedo ................................ abre a pinça
# As patas andam sozinhas até a pancada, cada uma cravada enquanto o corpo passa; as de `patas` obedecem ao que está
# escrito, no espaço do corpo: {"pata1_d": [(sai, chega, (dx, dy)), ...]} ou, com o caminho no ar, (sai, chega, (dx, dy), [(quadro, (dx, dy, dz)), ...]).
EIXO_DEDO = {}  # {"garra_d": eixo}: em volta de que eixo o dedo de cada pinça abre (rig de cada bicho)


def abre_dedo(P, b, quanto):
    P.gira(b + "_dedo", EIXO_DEDO.get(b, Y if b.endswith("_d") else -Y), quanto)


TRONCO_PATAS = ("corpo", "coluna", "peito", "cabeca", "torre_a", "torre_b", "tear", "roda_tear", "sino", "veu")


class GolpePatas(Golpe):
    def membro(self, l):
        return [l + "_a", l + "_b", l + "_c"]

    def pose(self, base, f):
        v = dict(base)
        for n, pts in self.trilhas.items():
            v[n] = v.get(n, 0.0) + tr(f, pts)

        def q(n):
            return v.get(n, 0.0)
        P = Pose()
        treme = self.treme * math.sin(f * 2.7) * tr(f, [(self.bate, 0), (self.bate + 1, 1, 'l'), (self.bate + 9, 0, 'f')]) if self.treme else 0.0
        P.move("raiz", (q("raiz.x"), q("raiz.y"), q("raiz.z")))
        for o in TRONCO_PATAS:
            if o not in self.ossos:
                continue
            if q(o + ".x") or q(o + ".y") or q(o + ".z"):
                P.move(o, (q(o + ".x"), q(o + ".y"), q(o + ".z")))
            P.gira(o, Y, q(o + ".lado"))
            P.gira(o, X, q(o + ".frente") + (treme if o == "corpo" else 0.0))
            P.gira(o, Z, q(o + ".giro"))
        if "veu" in self.ossos:  # o véu pende: desfaz a inclinação do tronco, mas não entra no peito quando ele se joga para trás
            P.gira("veu", X, -0.85 * max(0.0, sum(q(o + ".frente") for o in ("corpo", "coluna", "peito", "cabeca"))))
            P.gira("veu", Y, -0.7 * sum(q(o + ".lado") for o in ("corpo", "coluna", "peito", "cabeca")))
        for b in sorted({o[:-2] for o in self.ossos if o.endswith("_a") and o.startswith(("garra", "braco"))}):
            sg = 1 if b.endswith("_d") else -1
            P.gira(b + "_a", X, -q(b + ".frente"))
            P.gira(b + "_a", Y, -sg * q(b + ".abre"))
            P.gira(b + "_a", Z, sg * q(b + ".gira"))
            P.gira(b + "_b", X, -q(b + ".cotovelo"))
            P.gira(b + "_c", X, -q(b + ".pulso"))
            if b + "_dedo" in self.ossos:
                abre_dedo(P, b, q(b + ".dedo"))
        if self.extra:
            self.extra(P, f)
        return P


def passadas(fases, anda, bate, quadros, ciclo=40, apoio=0.62):
    """Pisadas de quem continua andando até a pancada: cada pata fica no lugar do mundo por cima do qual o corpo passa."""
    r = {}
    if anda <= 0.0:
        return r
    for l, fase in fases.items():
        lista, k = [], -1
        while True:
            ini = (k - fase) * ciclo
            fim = ini + apoio * ciclo
            if ini > bate:
                break
            if fim > 0:
                meio = min((ini + fim) / 2, bate)
                lista.append([ini, fim, 0.0, -anda * meio / 30.0])
            k += 1
        lista[-1][1] = quadros
        r[l] = [tuple(p) for p in lista]
    return r


def golpe_patas(fases, quadros, bate, trilhas, maos=None, anda=0.0, patas=None, sobe=0.045, lados=False, extra=None, treme=0.0):
    """Monta o golpe e a versão _p (parado no lugar). `patas` no espaço do corpo vale nas duas."""
    def escritas(v):
        pis, voos = {}, {}

        def mundo(f, p):
            return (p[0], p[1] - v * min(f, bate) / 30.0)
        for l, passos in (patas or {}).items():
            onde, desde, lista, voo = (0.0, 0.0), 0, [], []
            for sai, chega, para, *caminho in passos:
                a, b = mundo(desde if desde else sai, onde), mundo(chega, para)
                lista.append((desde, sai, *a))
                if len(para) > 2:  # termina no ar (pata encolhida de quem morreu)
                    voo += [(sai, (*a, 0.0))] + [(q, (*mundo(q, p[:2]), p[2]), *m) for q, p, *m in (caminho[0] if caminho else [])] + [(chega, (*b, para[2]))]
                    desde = quadros + 1
                    onde = para[:2]
                    break
                if caminho:
                    voo += [(sai, (*a, 0.0))] + [(q, (*mundo(q, p[:2]), p[2]), *m) for q, p, *m in caminho[0]] + [(chega, (*b, 0.0), 'b')]
                else:
                    voo += [(sai, (*a, 0.0)), ((sai + chega) / 2, ((a[0] + b[0]) / 2, (a[1] + b[1]) / 2, sobe)), (chega, (*b, 0.0))]
                onde, desde = para, chega
            lista.append((desde, max(desde, quadros), *mundo(desde, onde)))
            pis[l] = lista
            voos[l] = voo
        return pis, voos
    p1, v1 = escritas(anda)
    p0, v0 = escritas(0.0)
    return GolpePatas(quadros, bate, trilhas, {**passadas(fases, anda, bate, quadros), **p1}, maos, anda, sobe, lados, extra, 0.0, treme, v1,
                      (p0, v0) if anda > 0.0 else None)


def pernas_dos_golpes(esq, P_):
    pn = pernas_volta(esq, P_, 3)
    pn.meio = {l: Vector() for l in pn.pes}
    return pn
