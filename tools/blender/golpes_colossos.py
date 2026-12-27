# Golpes dos colossos, clipe por clipe (docs/vfx/colossos/conceito.md). Entra por antigos.py.
#
# Cada golpe é um clipe de corpo inteiro, escrito em trilhas (canal -> quadros-chave), com:
#   - passo de verdade: `anda` é quanto o colosso avança por segundo no jogo até a pancada, e as pisadas são dadas em
#     coordenadas do mundo, então o pé fica cravado enquanto o corpo passa por cima;
#   - mão presa: no instante do golpe o punho está no chão (ou onde for), por cinemática inversa, e fica ali;
#   - peso: preparo lento que ainda anda um pouco no alto, pancada em 4 a 6 quadros que acelera até parar seco,
#     o quadril puxa o tronco, o tronco puxa o ombro, o ombro puxa o cotovelo.
#
# O jogo toca no tempo natural (30 quadros por segundo): o `bate` daqui é o preparo de scripts/golpes_colossos.gd.
# Golpes com lado têm as duas versões (_d e _e, espelhadas): o jogo escolhe pelo pé que está no chão.
#
# Eixos: X para o lado "d", Y para trás, Z para cima; o bicho olha para -Y. Giro positivo leva o ombro "d" para trás.
import math
import os
from mathutils import Matrix, Quaternion, Vector

VER_MAOS = bool(os.environ.get("VER_MAOS"))  # escreve onde está o ombro e quanto falta para a mão chegar, quadro a quadro


# ---------------------------------------------------------------- trilhas

def _chega(k, modo):
    if modo == 'b':      # bate: acelera e para seco
        return k ** 2.4
    if modo == 'f':      # freia: sai rápido e assenta
        return 1 - (1 - k) ** 3
    if modo == 'l':
        return k
    if modo == 'm':      # passa do ponto e volta (só o que é mole)
        q = k - 1
        return 1 + 2.7 * q ** 3 + 1.7 * q ** 2
    return k * k * (3 - 2 * k)


def tr(f, pontos):
    """pontos: (quadro, valor[, modo]); o modo diz como o canal CHEGA nesse quadro."""
    if f <= pontos[0][0]:
        return pontos[0][1]
    for a, b in zip(pontos, pontos[1:]):
        if f <= b[0]:
            k = (f - a[0]) / (b[0] - a[0]) if b[0] > a[0] else 1.0
            return a[1] + (b[1] - a[1]) * _chega(k, b[2] if len(b) > 2 else 's')
    return pontos[-1][1]


def tr3(f, pontos):
    return Vector([tr(f, [(p[0], p[1][i], *p[2:]) for p in pontos]) for i in range(3)])


class Golpe:
    """trilhas: {"osso.canal": pontos}; pisadas: {"d": [(de, até, x, y)]} no mundo; maos: {"d": (alvos, pesos)}.
    voos: {"d": [(quadro, (x, y, z))]} caminho do pé entre duas pisadas, no mundo (sem ele, um arco de altura `sobe`).
    anda: unidades por segundo até a pancada. lados: gera as versões _d e _e. olha: quanto a cabeça desfaz o giro do
    tronco. treme: tranco curto da pedra depois de bater. extra(P, f, sg): poses que não cabem em trilha.
    firme: (pisadas, voos) da versão _p, em que ele bate sem sair do lugar (no portão, no sino, em quem está colado):
    os pés saem debaixo do corpo e voltam para lá no fim."""

    def __init__(self, quadros, bate, trilhas, pisadas=None, maos=None, anda=0.0, sobe=0.05, lados=False, extra=None, olha=0.55, treme=0.0, voos=None,
                 firme=None):
        self.quadros, self.bate, self.trilhas = quadros, bate, trilhas
        self.pisadas, self.maos, self.anda, self.sobe = pisadas or {}, maos or {}, anda, sobe
        self.lados, self.extra, self.olha, self.treme, self.voos = lados, extra, olha, treme, voos or {}
        self.firme = firme

    def plantado(self):
        """O mesmo golpe sem avançar."""
        pis, voos = self.firme
        return type(self)(self.quadros, self.bate, self.trilhas, pis, self.maos, 0.0, self.sobe, self.lados, self.extra, self.olha, self.treme, voos)

    def membro(self, l):
        """Ossos do braço, do ombro à mão."""
        return [f"braco_{l}_a", f"braco_{l}_b", f"mao_{l}"]

    def avanco(self, f):
        return self.anda * min(f, self.bate) / 30.0

    def pose(self, base, f):
        return pose_do_golpe(self, base, f)

    def espelho(self):
        def nome(n):
            return n.replace("_d", "_#").replace("_e", "_d").replace("_#", "_e") if "_d" in n or "_e" in n else n

        def troca(n, pts):
            vira = n.split(".")[1] in ("x", "lado", "giro") and "_d" not in n and "_e" not in n
            return [(p[0], -p[1], *p[2:]) for p in pts] if vira else pts
        def outro(l):
            return {"d": "e", "e": "d"}.get(l) or nome(l)

        def vira(pts):
            return [(p[0], (-p[1][0], p[1][1], p[1][2]), *p[2:]) for p in pts] if isinstance(pts, list) else pts
        g = type(self)(self.quadros, self.bate, {nome(n): troca(n, p) for n, p in self.trilhas.items()},
                  {outro(l): [(a, b, -x, y) for a, b, x, y in v] for l, v in self.pisadas.items()},
                  {outro(l): (vira(alvo), peso, *map(vira, resto)) for l, (alvo, peso, *resto) in self.maos.items()},
                  self.anda, self.sobe, False, None, self.olha, self.treme,
                  {outro(l): vira(v) for l, v in self.voos.items()})
        if self.extra:
            g.extra = lambda P, f, sg=-1: self.extra(P, f, sg)
        return g


def pose_do_golpe(g, base, f):
    """Trilhas somadas à postura de guarda do colosso (`base`)."""
    v = {}
    for n, x in base.items():
        v[n] = x
    for n, pts in g.trilhas.items():
        v[n] = v.get(n, 0.0) + tr(f, pts)

    def q(n):
        return v.get(n, 0.0)
    P = Pose()
    P.move("quadril", (q("quadril.x"), q("quadril.y"), q("quadril.z")))
    # a cabeça desfaz parte do que o tronco faz: os olhos ficam no alvo
    fr = q("quadril.frente") + q("coluna.frente") + q("peito.frente")
    gi = q("quadril.giro") + q("coluna.giro") + q("peito.giro")
    la = q("quadril.lado") + q("coluna.lado") + q("peito.lado")
    t_ = g.treme * math.sin(f * 2.7) * tr(f, [(g.bate, 0), (g.bate + 1, 1, 'l'), (g.bate + 9, 0, 'f')]) if g.treme else 0.0
    for o in ("quadril", "coluna", "peito", "cabeca"):
        k = -g.olha if o == "cabeca" else 0.0
        P.gira(o, Y, q(o + ".lado") + k * la)
        P.gira(o, X, q(o + ".frente") + k * fr + (t_ if o == "coluna" else 0.0))
        P.gira(o, Z, q(o + ".giro") + k * gi)
    for l, sg in LADOS:
        b = f"braco_{l}"
        P.gira(f"clavicula_{l}", Y, -sg * q(f"clavicula_{l}.sobe"))
        P.gira(f"clavicula_{l}", Z, sg * q(f"clavicula_{l}.tras"))
        braco(P, l, sg, frente=q(b + ".frente"), abre=q(b + ".abre"), cotovelo=q(b + ".cotovelo"), pulso=q(b + ".pulso"), gira=q(b + ".gira"))
        if f"perna_{l}_a" in g.ossos:
            perna(P, l, coxa=q(f"perna_{l}.coxa"), joelho=q(f"perna_{l}.joelho"), abre=q(f"perna_{l}.abre"), sg=sg)
    if g.extra:
        g.extra(P, f)
    return P


# ---------------------------------------------------------------- mãos presas

def alcancar_braco(esq, po, ossos, alvo, voltas=40):
    """Leva a ponta da mão até `alvo` a partir da pose dada: ombro livre, cotovelo e pulso só dobram."""
    M = esq.fk(po)
    dobra = {o: (esq.rep[o].to_3x3().inverted() @ X).normalized() for o in ossos[1:]}
    alvo = quer = Vector(alvo)
    raiz = M[ossos[0]].translation.copy()
    elos = [M[o].translation for o in ossos] + [esq.ponta(M, ossos[-1])]
    cheio = sum((b - a).length for a, b in zip(elos, elos[1:]))
    ate = alvo - raiz
    if ate.length > 0.985 * cheio:
        alvo = raiz + ate * (0.985 * cheio / ate.length)
    for _ in range(voltas):
        tip = esq.ponta(M, ossos[-1])
        erro = alvo - tip
        if erro.length < 5e-4:
            break
        if erro.length > 0.08:
            erro *= 0.08 / erro.length
        cols = []
        for i, o in enumerate(ossos):
            eixos = [(X, 1.0), (Y, 1.0), (Z, 1.0)] if i == 0 else [((M[o].to_3x3() @ dobra[o]).normalized(), 1.0 if i == 1 else 0.35)]
            for e, p in eixos:
                cols.append((o, e, p, e.cross(tip - M[o].translation) * p))
        JJ = Matrix(((6e-4, 0, 0), (0, 6e-4, 0), (0, 0, 6e-4)))
        for _o, _e, _p, c_ in cols:
            for i in range(3):
                for j in range(3):
                    JJ[i][j] += c_[i] * c_[j]
        w = JJ.inverted() @ erro
        for o in ossos:
            q = Quaternion()
            for m, e, p, c_ in cols:
                if m == o:
                    q = Quaternion(e, max(-0.3, min(0.3, c_.dot(w))) * p) @ q
            esq.gira_mundo(po, M, o, q)
        for o in esq.ordem:
            if o in ossos:
                M[o] = esq.matriz(po, o, M)
    return (quer - esq.ponta(M, ossos[-1])).length


def prender_maos(esq, g, po, f):
    """maos: {braço: (alvos, pesos[, mira[, osso]])}. Sem `mira`, a ponta do último osso vai até o alvo; com ela, quem vai é o
    punho, e o que ele segura aponta para `mira`. Com `osso`, alvo e mira andam junto com aquele osso do tronco."""
    for l, (alvos, pesos, *mais) in g.maos.items():
        k = tr(f, pesos)
        if k <= 0.001:
            continue
        ossos = g.membro(l)
        solta = {o: po[o][0].copy() for o in ossos}
        M = esq.fk(po)
        ombro = M[ossos[0]].translation.copy() if VER_MAOS else None
        leva = M[mais[1]] @ esq.rep[mais[1]].inverted() if len(mais) > 1 else Matrix()
        falta = alcancar_braco(esq, po, ossos[:-1] if mais else ossos, leva @ tr3(f, alvos))
        if mais:
            M, punho = esq.fk(po), ossos[-1]
            agora = (esq.ponta(M, getattr(g, "segura", {}).get(l, punho)) - M[punho].translation).normalized()
            esq.gira_mundo(po, M, punho, agora.rotation_difference((leva.to_3x3() @ tr3(f, mais[0])).normalized()))
        if VER_MAOS and abs(f - round(f)) < 0.01:
            print("  mao_%s q%d ombro (%.2f %.2f %.2f) alvo (%.2f %.2f %.2f) falta %.3f peso %.2f" % (l, round(f), *ombro, *tr3(f, alvos), falta, k))
        if k > 0.98 and falta > 0.025 and falta > getattr(g, "falta", (0.0, 0))[0]:
            g.falta = (falta, f)
        if k < 0.999:
            for o in ossos:
                po[o][0] = mistura_q(solta[o], po[o][0], k)
    if hasattr(g, "depois"):
        g.depois(esq, po, f)


# ---------------------------------------------------------------- pés em passo

def pes_do_golpe(g, pn):
    if getattr(g, "pes_livres", None):  # quem cai de joelhos: o caminho e a sola de cada pé vêm escritos
        return lambda t: ({l: tr3(t * g.quadros, g.pes_livres[l]) + pn.meio[l] for l in pn.pes}, {l: tr(t * g.quadros, g.solas.get(l, [(0, 0.0)])) for l in pn.pes})

    def pes(t):
        f = t * g.quadros
        r, so = {}, {}
        for l in pn.pes:
            lista = g.pisadas.get(l) or [(0, g.quadros, 0.0, 0.0)]
            x, y, z, sola = lista[-1][2], lista[-1][3], 0.0, 0.0
            for i, (a, b, px, py) in enumerate(lista):
                if f <= b or i == len(lista) - 1:
                    if f >= a or i == 0:
                        x, y = px, py
                    else:
                        _, fa, ax, ay = lista[i - 1]
                        u = (f - fa) / max(a - fa, 1e-6)
                        k = u * u * (3 - 2 * u)
                        k = k * 0.65 + u * 0.35
                        x, y = ax + (px - ax) * k, ay + (py - ay) * k
                        alto = g.sobe[l] if isinstance(g.sobe, dict) else g.sobe
                        z = alto * math.sin(math.pi * u ** 0.8) ** 1.1 if 0 < u < 1 else 0.0
                        sola = 0.45 * math.sin(math.pi * min(1.0, u * 1.6)) * (1 - u) - 0.3 * u * math.sin(math.pi * u)
                        if l in g.voos:  # joelho alto, chute: o caminho do pé no ar vem escrito
                            x, y, z = tr3(f, g.voos[l])
                    break
            r[l] = Vector((x, y + g.avanco(f), z)) + pn.meio[l]
            so[l] = sola
        return r, so
    return pes


def gravar_golpes(arm, esq, pn, base, golpes, molas=()):
    """Grava cada golpe (e o espelho dos que têm lado). pn None = sem pernas (o Silêncio flutua)."""
    for nome, g in golpes.items():
        versoes = []
        for fim, v in [("", g)] + ([("_p", g.plantado())] if g.firme else []):
            versoes += [(nome + "_d" + fim, v), (nome + "_e" + fim, v.espelho())] if g.lados else [(nome + fim, v)]
        for n, v in versoes:
            v.ossos = set(esq.ordem)
            for t in [t for t in (arm.animation_data.nla_tracks if arm.animation_data else []) if t.name == n]:  # o clipe antigo de mesmo nome
                velho = t.strips[0].action
                arm.animation_data.nla_tracks.remove(t)
                bpy.data.actions.remove(velho)
            amostrar_fluido(arm, n, v.quadros, lambda t, v=v: v.pose(base, t * v.quadros), False, pn,
                            pes_do_golpe(v, pn) if pn is not None else None, getattr(v, "molas", molas), esq, cai=False,
                            antes=lambda po, t, v=v: prender_maos(esq, v, po, t * v.quadros))
            print("GOLPE %s quadros %d bate %d momento %.3f%s" % (n, v.quadros, v.bate, v.bate / v.quadros,
                  "  MAO NAO ALCANCA por %.3f no quadro %d" % v.falta if getattr(v, "falta", 0) else ""))


# ================================================================ ECO-DE-PEDRA (11,7 m por unidade, 1,6 m/s)
# Pedra inteira: nada balança depois de parar. O tronco cai como uma árvore, o punho fica no chão e ele se
# levanta empurrando o chão com a perna.
BASE_ECO = {"coluna.frente": 0.07, "peito.frente": 0.05, "braco_d.abre": 0.09, "braco_e.abre": 0.09, "braco_d.cotovelo": 0.22,
            "braco_e.cotovelo": 0.22, "braco_d.frente": 0.05, "braco_e.frente": 0.05}
V_ECO = 1.6 / 11.74


def arco_no_chao(raio, centro_y, pontos):
    """Caminho da mão rente ao chão: (quadro, graus a partir da frente para o lado "d", altura[, modo])."""
    r = []
    for q, graus, z, *modo in pontos:
        a = math.radians(graus)
        r.append((q, (raio * math.sin(a), centro_y - raio * math.cos(a), z), *(modo or ['l'])))
    return r


def _treme_rugido(P, f, sg=1):
    """Eco puxando o ar: o corpo inteiro vibra cada vez mais forte; no rugido, treme do peito para fora."""
    k = tr(f, [(14, 0), (72, 1, 'l'), (77, 0.2), (79, 1), (92, 0.5), (100, 0)])
    P.gira("coluna", X, 0.016 * k * math.sin(f * 2.9))
    P.gira("peito", Z, 0.014 * k * math.sin(f * 3.7 + 1))
    for l, s_ in LADOS:
        P.gira(f"braco_{l}_a", Z, 0.022 * k * math.sin(f * 3.3 + s_))


ECO = {
    # Martelo de um braço: recua no pé direito, o punho sobe acima da cabeça, o pé esquerdo dá o passo e o corpo cai junto.
    "soco": Golpe(52, 30, {
        "quadril.y": [(0, 0), (12, 0.045), (22, 0.05), (30, -0.075, 'b'), (40, -0.075), (52, -0.01)],
        "quadril.x": [(0, 0), (12, 0.03), (22, 0.032), (30, -0.02), (40, -0.02), (52, 0)],
        "quadril.z": [(0, 0), (8, -0.03), (21, -0.005), (30, -0.115, 'b'), (32, -0.125, 'f'), (40, -0.118), (52, -0.01)],
        "quadril.frente": [(0, 0), (16, -0.08), (22, -0.1), (30, 0.36, 'b'), (40, 0.34), (52, 0)],
        "quadril.giro": [(0, 0), (14, 0.22), (22, 0.26), (29, -0.25, 'b'), (40, -0.24), (52, 0)],
        "coluna.frente": [(0, 0), (16, -0.2), (24, -0.26), (30, 0.62, 'b'), (32, 0.66, 'f'), (40, 0.62), (51, 0)],
        "coluna.lado": [(0, 0), (16, -0.2), (24, -0.22), (30, 0.3, 'b'), (40, 0.28), (51, 0)],
        "coluna.giro": [(0, 0), (16, 0.3), (24, 0.36), (30, -0.3, 'b'), (40, -0.28), (51, 0)],
        "peito.frente": [(0, 0), (18, -0.1), (25, -0.14), (30, 0.22, 'b'), (40, 0.2), (51, 0)],
        "peito.giro": [(0, 0), (18, 0.2), (25, 0.24), (30, -0.2, 'b'), (40, -0.2), (51, 0)],
        "clavicula_d.sobe": [(0, 0), (18, 0.45), (26, 0.5), (30, -0.15, 'b'), (40, -0.12), (50, 0)],
        "clavicula_d.tras": [(0, 0), (18, 0.25), (26, 0.3), (30, -0.4, 'b'), (40, -0.36), (50, 0)],
        "braco_d.frente": [(0, 0), (8, 0.35), (19, 2.75), (26, 2.95, 'l'), (30, 1.15, 'b'), (40, 1.1), (52, 0)],
        "braco_d.abre": [(0, 0), (10, 0.5), (22, 0.3), (30, 0.0), (52, 0)],
        "braco_d.cotovelo": [(0, 0), (12, 1.3), (22, 0.75), (26, 0.85), (30, 0.1, 'b'), (40, 0.12), (52, 0)],
        "braco_d.pulso": [(0, 0), (20, 0.35), (30, -0.1, 'b'), (52, 0)],
        "braco_e.frente": [(0, 0), (16, 0.95), (24, 1.05), (30, -0.55, 'b'), (40, -0.5), (52, 0)],
        "braco_e.abre": [(0, 0), (16, 0.15), (30, 0.45), (40, 0.42), (52, 0)],
        "braco_e.cotovelo": [(0, 0), (16, 0.35), (30, 0.95), (40, 0.9), (52, 0)],
    }, {"d": [(0, 52, 0.02, -0.06)], "e": [(0, 8, 0, 0.13), (26, 52, -0.02, -0.27)]},
        {"d": ([(26, (0.1, -0.2, 0.62)), (30, (0.03, -0.44, 0.035), 'b'), (52, (0.03, -0.44, 0.035))], [(27, 0), (30, 1, 'b'), (40, 1), (46, 0)])},
        anda=V_ECO, sobe=0.05, lados=True, treme=0.02,
        firme=({"d": [(0, 3, 0, 0), (12, 52, 0.03, 0.07)], "e": [(0, 12, 0, 0), (27, 43, -0.02, -0.14), (51, 52, 0, 0)]}, None)),

    # Rasteira: abaixa o ombro, joga o braço lá atrás e ara a terra de um lado ao outro com o corpo inteiro.
    "varrer": Golpe(58, 32, {
        "quadril.y": [(0, 0), (16, 0.03), (26, 0.035), (33, -0.05, 'b'), (44, -0.02), (58, 0)],
        "quadril.x": [(0, 0), (16, 0.045), (26, 0.06), (36, -0.04), (46, -0.02), (58, 0)],
        "quadril.z": [(0, 0), (16, -0.12), (26, -0.165), (33, -0.17), (43, -0.1), (57, 0)],
        "quadril.frente": [(0, 0), (16, 0.2), (26, 0.22), (30, 0.3), (33, 0.36), (44, 0.14), (56, 0)],
        "quadril.lado": [(0, 0), (16, 0.12), (27, 0.24), (32, 0.04), (37, -0.12), (56, 0)],
        "quadril.giro": [(0, 0), (18, 0.32), (26, 0.36), (37, -0.42), (45, -0.38), (58, 0)],
        "coluna.frente": [(0, 0), (16, 0.3), (26, 0.32), (30, 0.42), (33, 0.55), (44, 0.22), (56, 0)],
        "coluna.lado": [(0, 0), (16, 0.3), (27, 0.55), (32, 0.12), (36, -0.28), (46, -0.12), (56, 0)],
        "coluna.giro": [(0, 0), (18, 0.45), (26, 0.5), (37, -0.55), (45, -0.5), (58, 0)],
        "peito.giro": [(0, 0), (19, 0.22), (26, 0.26), (38, -0.3), (46, -0.26), (58, 0)],
        "clavicula_d.tras": [(0, 0), (18, 0.35), (26, 0.4), (36, -0.45), (46, -0.4), (57, 0)],
        "clavicula_d.sobe": [(0, 0), (18, 0.1), (24, 0.1), (29, -0.3), (46, 0.1), (57, 0)],
        "braco_d.frente": [(0, 0), (16, -0.2), (26, -0.3), (33, 0.9), (40, 1.5), (47, 1.3), (58, 0)],
        "braco_d.abre": [(0, 0), (16, 1.0), (26, 1.15), (33, 0.3), (40, -0.35), (47, -0.3), (58, 0)],
        "braco_d.cotovelo": [(0, 0), (16, 0.1), (33, 0.05), (42, 0.55), (58, 0)],
        "braco_e.frente": [(0, 0), (18, 0.75), (26, 0.8), (37, -0.45), (46, -0.4), (58, 0)],
        "braco_e.abre": [(0, 0), (18, 0.2), (37, 0.75), (46, 0.65), (58, 0)],
        "braco_e.cotovelo": [(0, 0), (18, 0.7), (37, 0.5), (58, 0)],
    }, {"d": [(0, 4, 0, 0), (13, 58, 0.1, -0.02)], "e": [(0, 9, 0, 0.12), (24, 58, -0.08, -0.25)]},
        {"d": ([(25, (0.42, 0.24, 0.5)), (28, (0.56, 0.06, 0.18), 'l'), (29, (0.52, -0.05, 0.09), 'l'), (30, (0.46, -0.18, 0.06), 'l'), (31, (0.36, -0.35, 0.05), 'l'),
                (32, (0.17, -0.51, 0.05), 'l'), (33, (-0.08, -0.55, 0.05), 'l'), (34, (-0.27, -0.48, 0.06), 'l'), (36, (-0.42, -0.3, 0.16), 'l'),
                (40, (-0.4, -0.18, 0.36), 'f'), (58, (-0.4, -0.18, 0.4))],
               [(25, 0), (28, 1), (36, 1), (42, 0)])},
        anda=V_ECO, sobe=0.05, lados=True, treme=0.0,
        firme=({"d": [(0, 4, 0, 0), (13, 47, 0.1, 0.08), (56, 58, 0, 0)], "e": [(0, 11, 0, 0), (24, 58, -0.07, -0.11)]}, None)),

    # Pisão: abre os braços, o joelho sobe até a barriga, o corpo pende para trás e a perna desce como um bate-estacas.
    "pisar": Golpe(50, 30, {
        "quadril.x": [(0, 0), (12, -0.055), (24, -0.06), (30, -0.005, 'b'), (50, 0)],
        "quadril.y": [(0, 0), (14, 0.04), (24, 0.05), (30, -0.06, 'b'), (40, -0.055), (50, -0.01)],
        "quadril.z": [(0, 0), (8, -0.03), (20, 0.005), (30, -0.11, 'b'), (32, -0.12, 'f'), (39, -0.11), (50, -0.01)],
        "quadril.frente": [(0, 0), (16, -0.16), (24, -0.2), (30, 0.2, 'b'), (40, 0.18), (50, 0)],
        "quadril.lado": [(0, 0), (14, -0.16), (24, -0.2), (30, 0.06, 'b'), (50, 0)],
        "quadril.giro": [(0, 0), (16, -0.14), (24, -0.18), (30, 0.14, 'b'), (50, 0)],
        "coluna.frente": [(0, 0), (14, -0.16), (24, -0.24), (30, 0.42, 'b'), (32, 0.48, 'f'), (40, 0.42), (50, 0)],
        "coluna.lado": [(0, 0), (14, 0.12), (24, 0.15), (30, 0.06), (50, 0)],
        "peito.frente": [(0, 0), (18, -0.12), (24, -0.16), (30, 0.2, 'b'), (40, 0.17), (50, 0)],
        "braco_d.frente": [(0, 0), (16, 0.35), (24, 0.4), (30, -0.45, 'b'), (40, -0.4), (50, 0)],
        "braco_e.frente": [(0, 0), (16, 0.4), (24, 0.45), (30, -0.35, 'b'), (40, -0.3), (50, 0)],
        "braco_d.abre": [(0, 0), (16, 1.45), (24, 1.65), (30, 0.55, 'b'), (40, 0.5), (50, 0)],
        "braco_e.abre": [(0, 0), (16, 1.55), (24, 1.75), (30, 0.6, 'b'), (40, 0.55), (50, 0)],
        "braco_d.cotovelo": [(0, 0), (16, 0.65), (24, 0.7), (30, 0.25, 'b'), (50, 0)],
        "braco_e.cotovelo": [(0, 0), (16, 0.6), (24, 0.65), (30, 0.25, 'b'), (50, 0)],
        "perna_d.joelho": [(4, 0), (16, 1.3), (24, 1.35), (30, 0.2)],
        "perna_d.coxa": [(4, 0), (16, 1.2), (24, 1.4), (30, 0.3)],
        "perna_d.abre": [(4, 0), (16, 0.25), (30, 0.0)],
    }, {"e": [(0, 50, -0.01, -0.05)], "d": [(0, 5, 0, 0.13), (30, 50, 0.03, -0.29)]},
        anda=V_ECO, lados=True, treme=0.022,
        voos={"d": [(5, (0, 0.13, 0)), (15, (0.045, -0.12, 0.2)), (24, (0.05, -0.27, 0.26)), (26, (0.05, -0.3, 0.25)), (30, (0.03, -0.29, 0), 'b')]},
        firme=({"e": [(0, 50, -0.01, 0.06)], "d": [(0, 5, 0, 0.0), (30, 42, 0.03, -0.17), (49, 50, 0, 0)]},
               {"d": [(5, (0, 0, 0)), (15, (0.045, -0.1, 0.2)), (24, (0.05, -0.15, 0.26)), (26, (0.05, -0.17, 0.25)), (30, (0.03, -0.17, 0), 'b'),
                      (42, (0.03, -0.17, 0)), (46, (0.02, -0.08, 0.04)), (49, (0, 0, 0))]})),

    # Palmas: abre os braços até o peito estalar e fecha as duas mãos na frente do rosto.
    "palmas": Golpe(64, 35, {
        "quadril.y": [(0, 0), (18, 0.05), (29, 0.055), (35, -0.06, 'b'), (48, -0.055), (64, 0)],
        "quadril.z": [(0, 0), (10, -0.045), (24, -0.02), (35, -0.075, 'b'), (37, -0.08, 'f'), (48, -0.07), (64, 0)],
        "quadril.frente": [(0, 0), (20, -0.1), (29, -0.12), (35, 0.16, 'b'), (48, 0.14), (64, 0)],
        "coluna.frente": [(0, 0), (20, -0.22), (29, -0.3), (35, 0.26, 'b'), (48, 0.24), (63, 0)],
        "peito.frente": [(0, 0), (20, -0.18), (29, -0.24), (35, 0.2, 'b'), (48, 0.16), (63, 0)],
        "clavicula_d.tras": [(0, 0), (22, 0.5), (30, 0.6), (35, -0.5, 'b'), (48, -0.45), (63, 0)],
        "clavicula_e.tras": [(0, 0), (22, 0.5), (30, 0.6), (35, -0.5, 'b'), (48, -0.45), (63, 0)],
        "braco_d.frente": [(0, 0), (12, 0.5), (24, 0.75), (30, 0.7), (35, 1.35, 'b'), (48, 1.25), (64, 0)],
        "braco_e.frente": [(0, 0), (12, 0.5), (24, 0.75), (30, 0.7), (35, 1.35, 'b'), (48, 1.25), (64, 0)],
        "braco_d.abre": [(0, 0), (12, 0.8), (24, 1.45), (30, 1.55), (35, -0.2, 'b'), (48, -0.1), (64, 0)],
        "braco_e.abre": [(0, 0), (12, 0.8), (24, 1.45), (30, 1.55), (35, -0.2, 'b'), (48, -0.1), (64, 0)],
        "braco_d.cotovelo": [(0, 0), (12, 0.7), (24, 0.25), (35, 0.15), (64, 0)],
        "braco_e.cotovelo": [(0, 0), (12, 0.7), (24, 0.25), (35, 0.15), (64, 0)],
    }, {"d": [(0, 64, 0.05, 0.07)], "e": [(0, 18, -0.02, 0.0), (33, 52, -0.03, -0.13), (62, 64, -0.02, -0.02)]},
        {"d": ([(31, (0.4, -0.05, 0.62)), (35, (0.05, -0.49, 0.5), 'b'), (64, (0.05, -0.49, 0.5))], [(31, 0), (35, 1, 'b'), (48, 1), (56, 0)]),
         "e": ([(31, (-0.4, -0.05, 0.62)), (35, (-0.05, -0.49, 0.5), 'b'), (64, (-0.05, -0.49, 0.5))], [(31, 0), (35, 1, 'b'), (48, 1), (56, 0)])},
        sobe=0.04, treme=0.02),

    # Pedregulho: enfia as mãos no chão, arranca um bloco, ergue acima da cabeça e joga com o corpo inteiro.
    "arremessar": Golpe(82, 47, {
        "quadril.y": [(0, 0), (12, 0.05), (20, 0.05), (34, 0.03), (41, 0.055), (47, -0.06, 'b'), (60, -0.05), (82, 0)],
        "quadril.z": [(0, 0), (12, -0.145), (20, -0.14), (32, -0.01), (41, -0.02), (47, -0.05, 'b'), (52, -0.07), (62, -0.06), (82, 0)],
        "quadril.frente": [(0, 0), (12, 0.45), (20, 0.42), (33, -0.05), (41, -0.12), (47, 0.16, 'b'), (52, 0.26), (62, 0.22), (82, 0)],
        "coluna.frente": [(0, 0), (12, 0.62), (20, 0.6), (33, -0.16), (41, -0.3), (47, 0.2, 'b'), (52, 0.42), (62, 0.36), (81, 0)],
        "peito.frente": [(0, 0), (12, 0.15), (20, 0.1), (33, -0.16), (41, -0.22), (48, 0.2, 'b'), (62, 0.16), (81, 0)],
        "cabeca.frente": [(0, 0), (12, 0.35), (20, 0.3), (32, -0.1), (47, 0), (82, 0)],
        "braco_d.frente": [(0, 0), (12, 1.0), (20, 0.95), (33, 2.7), (41, 2.95), (47, 2.0, 'b'), (53, 0.95), (62, 0.8), (82, 0)],
        "braco_e.frente": [(0, 0), (12, 1.0), (20, 0.95), (33, 2.7), (41, 2.95), (47, 2.0, 'b'), (53, 0.95), (62, 0.8), (82, 0)],
        "braco_d.cotovelo": [(0, 0), (12, 0.25), (20, 0.3), (27, 0.9), (36, 0.5), (41, 0.7), (47, 0.15, 'b'), (82, 0)],
        "braco_e.cotovelo": [(0, 0), (12, 0.25), (20, 0.3), (27, 0.9), (36, 0.5), (41, 0.7), (47, 0.15, 'b'), (82, 0)],
        "braco_d.abre": [(0, 0), (12, 0.05), (33, -0.05), (47, -0.05), (62, 0.1), (82, 0)],
        "braco_e.abre": [(0, 0), (12, 0.05), (33, -0.05), (47, -0.05), (62, 0.1), (82, 0)],
    }, {"d": [(0, 82, 0.05, 0.06)], "e": [(0, 34, -0.05, 0.0), (46, 66, -0.04, -0.14), (78, 82, -0.02, -0.03)]},
        {"d": ([(8, (0.2, -0.3, 0.2)), (12, (0.105, -0.33, 0.02), 'b'), (19, (0.1, -0.31, 0.03)), (26, (0.12, -0.3, 0.38)), (34, (0.12, -0.03, 0.97)),
                (41, (0.12, 0.03, 0.95), 'l'), (47, (0.11, -0.33, 0.84), 'b'), (52, (0.14, -0.42, 0.4), 'f'), (82, (0.2, -0.3, 0.3))],
               [(6, 0), (12, 1), (48, 1), (56, 0)]),
         "e": ([(8, (-0.2, -0.3, 0.2)), (12, (-0.105, -0.33, 0.02), 'b'), (19, (-0.1, -0.31, 0.03)), (26, (-0.12, -0.3, 0.38)), (34, (-0.12, -0.03, 0.97)),
                (41, (-0.12, 0.03, 0.95), 'l'), (47, (-0.11, -0.33, 0.84), 'b'), (52, (-0.14, -0.42, 0.4), 'f'), (82, (-0.2, -0.3, 0.3))],
               [(6, 0), (12, 1), (48, 1), (56, 0)])},
        sobe=0.045),

    # Rugido-Eco: fecha-se como um punho puxando o ar por 2,6 s; no fim abre tudo de uma vez, com a cabeça para o alto.
    "rugido": Golpe(112, 78, {
        "quadril.y": [(0, 0), (18, 0.03), (72, 0.05, 'l'), (78, -0.05, 'b'), (94, -0.045), (112, 0)],
        "quadril.z": [(0, 0), (18, -0.085), (72, -0.12, 'l'), (78, -0.02, 'b'), (80, -0.03, 'f'), (94, -0.03), (112, 0)],
        "quadril.frente": [(0, 0), (18, 0.2), (72, 0.3, 'l'), (78, -0.16, 'b'), (94, -0.14), (112, 0)],
        "coluna.frente": [(0, 0), (18, 0.38), (72, 0.52, 'l'), (78, -0.34, 'b'), (81, -0.4, 'f'), (94, -0.36), (112, 0)],
        "peito.frente": [(0, 0), (18, 0.2), (72, 0.32, 'l'), (78, -0.34, 'b'), (94, -0.3), (112, 0)],
        "cabeca.frente": [(0, 0), (18, 0.1), (72, 0.25, 'l'), (77, 0.1), (80, -0.5, 'b'), (94, -0.45), (112, 0)],
        "clavicula_d.tras": [(0, 0), (20, -0.4), (72, -0.5, 'l'), (78, 0.55, 'b'), (94, 0.5), (112, 0)],
        "clavicula_e.tras": [(0, 0), (20, -0.4), (72, -0.5, 'l'), (78, 0.55, 'b'), (94, 0.5), (112, 0)],
        "braco_d.frente": [(0, 0), (20, 0.95), (72, 1.05, 'l'), (79, 0.0, 'b'), (94, 0.05), (112, 0)],
        "braco_e.frente": [(0, 0), (20, 0.85), (72, 0.95, 'l'), (79, 0.0, 'b'), (94, 0.05), (112, 0)],
        "braco_d.abre": [(0, 0), (10, 0.5), (22, -0.3), (72, -0.42, 'l'), (79, 1.4, 'b'), (94, 1.3), (112, 0)],
        "braco_e.abre": [(0, 0), (10, 0.5), (22, -0.3), (72, -0.42, 'l'), (79, 1.4, 'b'), (94, 1.3), (112, 0)],
        "braco_d.cotovelo": [(0, 0), (20, 1.5), (72, 1.75, 'l'), (79, 0.45, 'b'), (94, 0.5), (112, 0)],
        "braco_e.cotovelo": [(0, 0), (20, 1.6), (72, 1.85, 'l'), (79, 0.45, 'b'), (94, 0.5), (112, 0)],
    }, {"d": [(0, 4, 0, 0.03), (16, 112, 0.075, 0.03)], "e": [(0, 112, -0.06, -0.03)]}, sobe=0.03, extra=_treme_rugido, olha=0.4),
}


def gestos(peso=1.0):
    """Clipes comuns dos colossos de duas pernas, plantados: `rugido` (abre o peito) e `invocar` (chama do chão com as mãos).
    Quem tem o seu próprio passa por cima."""
    dois = lambda canal, pts: {canal % "d": pts, canal % "e": pts}
    rugido = Golpe(72, 32, {
        "quadril.y": [(0, 0), (20, 0.03), (32, -0.045, 'b'), (52, -0.04), (72, 0)],
        "quadril.z": [(0, 0), (20, -0.08 * peso), (32, -0.02, 'b'), (52, -0.025), (72, 0)],
        "quadril.frente": [(0, 0), (20, 0.18), (32, -0.12, 'b'), (52, -0.1), (72, 0)],
        "coluna.frente": [(0, 0), (20, 0.34), (27, 0.38), (32, -0.26, 'b'), (52, -0.22), (72, 0)],
        "peito.frente": [(0, 0), (20, 0.2), (27, 0.24), (32, -0.26, 'b'), (52, -0.22), (72, 0)],
        "cabeca.frente": [(0, 0), (20, 0.15), (33, -0.45, 'b'), (52, -0.4), (72, 0)],
        **dois("clavicula_%s.tras", [(0, 0), (20, -0.35), (32, 0.5, 'b'), (52, 0.45), (72, 0)]),
        **dois("braco_%s.frente", [(0, 0), (20, 0.8), (27, 0.85), (33, 0.05, 'b'), (52, 0.05), (72, 0)]),
        **dois("braco_%s.abre", [(0, 0), (10, 0.35), (22, -0.2), (33, 1.15, 'b'), (52, 1.05), (72, 0)]),
        **dois("braco_%s.cotovelo", [(0, 0), (20, 1.4), (27, 1.5), (33, 0.5, 'b'), (52, 0.5), (72, 0)]),
    }, {"d": [(0, 4, 0, 0), (15, 64, 0.05, 0.03), (71, 72, 0, 0)], "e": [(0, 72, -0.03, -0.03)]}, sobe=0.03)
    invocar = Golpe(76, 36, {
        "quadril.z": [(0, 0), (18, -0.09 * peso), (36, -0.01, 'b'), (54, -0.015), (76, 0)],
        "quadril.y": [(0, 0), (18, 0.03), (36, -0.02), (54, -0.02), (76, 0)],
        "quadril.frente": [(0, 0), (18, 0.18), (36, -0.06, 'b'), (54, -0.05), (76, 0)],
        "coluna.frente": [(0, 0), (18, 0.3), (24, 0.32), (36, -0.16, 'b'), (54, -0.14), (76, 0)],
        "peito.frente": [(0, 0), (18, 0.12), (36, -0.14, 'b'), (54, -0.12), (76, 0)],
        "cabeca.frente": [(0, 0), (18, 0.1), (38, -0.25), (54, -0.22), (76, 0)],
        **dois("clavicula_%s.sobe", [(0, 0), (20, -0.1), (38, 0.4), (54, 0.35), (76, 0)]),
        **dois("braco_%s.frente", [(0, 0), (18, 0.45), (24, 0.5), (38, 2.35), (54, 2.25), (76, 0)]),
        **dois("braco_%s.abre", [(0, 0), (18, 0.55), (24, 0.6), (31, 0.2), (38, -0.5), (54, -0.45), (64, 0.15), (76, 0)]),
        **dois("braco_%s.cotovelo", [(0, 0), (18, 0.35), (24, 0.4), (38, 0.55), (54, 0.5), (76, 0)]),
        **dois("braco_%s.pulso", [(0, 0), (18, -0.3), (38, 0.5), (54, 0.45), (76, 0)]),
    }, {"d": [(0, 4, 0, 0), (15, 68, 0.05, 0.03), (75, 76, 0, 0)], "e": [(0, 76, -0.03, -0.03)]}, sobe=0.03)
    return {"rugido": rugido, "invocar": invocar}


# {arquivo: (golpes, postura de guarda[, molas dos golpes])}; cada colosso entra pelo arquivo dele (golpes_<nome>.py)
GOLPES_NOVOS = {"col_eco": ({"invocar": gestos()["invocar"], **ECO}, BASE_ECO)}
