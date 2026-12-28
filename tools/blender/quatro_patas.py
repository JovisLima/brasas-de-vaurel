# Gigante de quatro patas, com cada pata cravada no lugar do mundo em que pisou. Entra por antigos.py; quem usa é a Mãe-Lodo
# (golpes_mae_lodo.py). As pernas são resolvidas por conta exata (duas alavancas e o lado para onde o joelho aponta), não por
# aproximação: a pata fica onde foi pedida, no jeito em que foi pedida, em todos os quadros.
#
# Patas: "1_d" e "1_e" na frente, "2_d" e "2_e" atrás.
# Trilhas: {"osso.canal": [(quadro, valor[, modo]), ...]}, lidas por tv(). O caminho de cada pata: Golpe4.
import math
import numpy as np
from mathutils import Matrix, Quaternion, Vector


# ---------------------------------------------------------------- curvas

def _inclina(pts, i):
    """Inclinação da curva ao passar pelo quadro-chave `i`: zero onde ela vira ou onde chega com modo próprio."""
    if i == 0 or i == len(pts) - 1 or len(pts[i]) > 2 or len(pts[i + 1]) > 2:
        return 0.0
    h0, h1 = pts[i][0] - pts[i - 1][0], pts[i + 1][0] - pts[i][0]
    if h0 <= 0 or h1 <= 0:
        return 0.0
    a, b = (pts[i][1] - pts[i - 1][1]) / h0, (pts[i + 1][1] - pts[i][1]) / h1
    if a * b <= 0:
        return 0.0
    w0, w1 = 2 * h1 + h0, h1 + 2 * h0
    return (w0 + w1) / (w0 / a + w1 / b)


def tv(f, pts):
    """Como tr() (golpes_colossos.py), mas passa pelos quadros-chave do meio do caminho sem parar em cada um: só freia onde a
    curva vira. Os modos de tr() ('b' bate, 'f' freia, 'l' reto, 'm' passa do ponto) valem na chegada."""
    if f <= pts[0][0]:
        return pts[0][1]
    for i in range(len(pts) - 1):
        a, b = pts[i], pts[i + 1]
        if f <= b[0]:
            h = b[0] - a[0]
            if h <= 0:
                return b[1]
            k = (f - a[0]) / h
            if len(b) > 2:
                return a[1] + (b[1] - a[1]) * _chega(k, b[2])
            ma, mb = _inclina(pts, i) * h, _inclina(pts, i + 1) * h
            k2, k3 = k * k, k * k * k
            return (2 * k3 - 3 * k2 + 1) * a[1] + (k3 - 2 * k2 + k) * ma + (3 * k2 - 2 * k3) * b[1] + (k3 - k2) * mb
    return pts[-1][1]


def tv3(f, pts):
    return Vector([tv(f, [(p[0], p[1][i], *p[2:]) for p in pts]) for i in range(3)])


# ---------------------------------------------------------------- pernas

def _quadro(a, b):
    """Base (3x3) com `a` no primeiro eixo e `b` o mais perto possível do segundo."""
    x = a.normalized()
    y = (b - x * b.dot(x)).normalized()
    return Matrix((x, y, x.cross(y))).transposed()


class Patas4:
    """As quatro pernas. alvos de um quadro: {pata: dict(d=Vector, inclina, vira, rola, abre)}: `d` é o quanto ela está fora do lugar
    de descanso (x, y) e a altura do ponto mais baixo da sola (z); `inclina` > 0 levanta o calcanhar, `vira` e `rola` > 0 giram
    para fora, `abre` leva o joelho para fora."""
    OSSOS = {"1_d": ("braco_d_a", "braco_d_b", "mao_d"), "1_e": ("braco_e_a", "braco_e_b", "mao_e"),
             "2_d": ("perna_d_a", "perna_d_b", "pe_d"), "2_e": ("perna_e_a", "perna_e_b", "pe_e")}
    RETA = 0.997

    def __init__(self, esq, pele):
        self.esq, self.p = esq, {}
        for nome, (a, b, c) in self.OSSOS.items():
            pa, pb, pc = (esq.rep[o].translation.copy() for o in (a, b, c))
            v, w = pb - pa, pc - pb
            u = (v + w).normalized()
            sola = pele.co[pele.de([c])][:, :3] - np.array(pc)
            sola = sola[sola[:, 2] < np.quantile(sola[:, 2], 0.5)]
            gira = lambda k: sola[:, 1] * math.sin(k) + sola[:, 2] * math.cos(k)
            ponta, salto = (sola[np.argsort(gira(k))[:6]].mean(0) for k in (0.5, -0.3))
            self.p[nome] = dict(ossos=(a, b, c), pai=esq.pai[a], v=v, w=w, n=v.cross(w).normalized(), polo=(v - u * v.dot(u)).normalized(), junta=pc,
                                sola=sola, ponta=Vector(ponta), salto=Vector(salto), sg=1 if nome.endswith("d") else -1)

    def tornozelo(self, nome, alvo):
        """(onde fica o tornozelo, giro da pata) para a sola pedida: quem fica parado é a ponta dos dedos, ou o calcanhar."""
        pe = self.p[nome]
        inc = alvo.get("inclina", 0.0)
        Q = Quaternion(Z, pe["sg"] * alvo.get("vira", 0.0)) @ Quaternion(X, inc) @ Quaternion(Y, -pe["sg"] * alvo.get("rola", 0.0))
        k = suave(inc / 0.12 + 0.5)
        c = pe["salto"].lerp(pe["ponta"], k)
        fora = c - Q @ c
        baixo = float(np.sort(pe["sola"] @ np.array(Q.to_matrix())[2])[:4].mean())
        d = alvo["d"]
        return Vector((pe["junta"].x + d.x + fora.x, pe["junta"].y + d.y + fora.y, d.z - baixo)), Q

    def _por(self, po, M, o, quer):
        """Põe o osso com o giro `quer` (do repouso para a pose, no espaço da armadura)."""
        e = self.esq
        base = (M[e.pai[o]] @ e.loc[o]).to_quaternion()
        po[o][0] = (base.inverted() @ quer @ e.rep[o].to_quaternion()).normalized()
        M[o] = e.matriz(po, o, M)

    def resolver(self, po, alvos):
        """Dobra cada perna até o alvo; devolve quanto faltou para chegar."""
        M, falta = self.esq.fk(po), {}
        for nome, alvo in alvos.items():
            pe = self.p[nome]
            a, b, c = pe["ossos"]
            onde, Q = self.tornozelo(nome, alvo)
            raiz = M[a].translation
            l1, l2 = pe["v"].length, pe["w"].length
            u = onde - raiz
            longe = u.length
            falta[nome] = longe - self.RETA * (l1 + l2)
            dist = max(abs(l1 - l2) * 1.05, min(self.RETA * (l1 + l2), longe))
            u.normalize()
            pai = (M[pe["pai"]] @ self.esq.rep[pe["pai"]].inverted()).to_3x3()
            polo = pai @ (Quaternion(Z, (1 if pe["polo"].y < 0 else -1) * pe["sg"] * alvo.get("abre", 0.0)) @ pe["polo"])
            p = (polo - u * polo.dot(u)).normalized()
            n = p.cross(u)
            cos = (l1 * l1 + dist * dist - l2 * l2) / (2 * l1 * dist)
            v = u * (l1 * cos) + p * (l1 * math.sqrt(max(0.0, 1 - cos * cos)))
            w = u * dist - v
            self._por(po, M, a, (_quadro(v, n) @ _quadro(pe["v"], pe["n"]).transposed()).to_quaternion())
            self._por(po, M, b, (_quadro(w, n) @ _quadro(pe["w"], pe["n"]).transposed()).to_quaternion())
            self._por(po, M, c, Q)
        return falta

    def descer(self, po, alvos):
        """Quanto o corpo precisa descer para toda pata pousada (ou quase) alcançar o lugar dela."""
        M, pior = self.esq.fk(po), 0.0
        for nome, alvo in alvos.items():
            peso = 1 - suave(alvo["d"].z / 0.02)
            if peso <= 0:
                continue
            pe = self.p[nome]
            onde, _ = self.tornozelo(nome, alvo)
            u = onde - M[pe["ossos"][0]].translation
            cheio = self.RETA * (pe["v"].length + pe["w"].length)
            pior = max(pior, peso * (-u.z - math.sqrt(max(0.0, cheio ** 2 - u.xy.length_squared))))
        return pior


# ---------------------------------------------------------------- golpe

class Golpe4:
    """trilhas: canais do corpo (quem monta a pose é `corpo`, de cada bicho).
    patas: {"1_d": [(sai, chega, (x, y)[, caminho]), ...]}: a pata fica cravada, sai no quadro `sai` e pousa em `chega`, no lugar (x, y)
    em volta do descanso dela, medido do corpo na hora em que pousa. `caminho` = altura do arco, ou [(quadro, (x, y, z)[, modo]), ...]
    com o modo da chegada no último, que é a própria pousada: [..., (chega, None, 'b')].
    As trilhas "1_d.inclina", ".vira", ".rola" e ".abre" somam ao jeito dela.
    anda: unidades por segundo até a pancada (a pata cravada fica para trás). lados: gera _d e _e. firme: as patas da versão _p, que
    bate sem sair do lugar (sem ele, as mesmas). muda(v, f, sg): o que não cabe em trilha."""

    def __init__(self, quadros, bate, trilhas, patas=None, anda=0.0, lados=False, firme=None, muda=None, olha=0.55, sobe=0.035):
        self.quadros, self.bate, self.trilhas, self.patas, self.anda = quadros, bate, trilhas, patas or {}, anda
        self.lados, self.firme, self.muda, self.olha, self.sobe = lados, firme, muda, olha, sobe
        self.sg = 1

    def plantado(self):
        g = Golpe4(self.quadros, self.bate, self.trilhas, self.firme or self.patas, 0.0, self.lados, None, self.muda, self.olha, self.sobe)
        return g

    def espelho(self):
        def nome(n):
            return n.replace("_d", "_#").replace("_e", "_d").replace("_#", "_e")

        def troca(n, pts):
            vira = n.split(".")[-1] in ("x", "lado", "giro", "vira") and "_d" not in n and "_e" not in n
            return [(p[0], -p[1], *p[2:]) for p in pts] if vira else pts

        def passo(p):
            sai, chega, (x, y), *resto = p
            if resto and isinstance(resto[0], list):
                resto[0] = [(q, o and (-o[0], *o[1:]), *m) for q, o, *m in resto[0]]
            return (sai, chega, (-x, y), *resto)
        g = Golpe4(self.quadros, self.bate, {nome(n): troca(n, p) for n, p in self.trilhas.items()}, {nome(l): [passo(p) for p in v] for l, v in self.patas.items()},
                   self.anda, False, None, self.muda, self.olha, self.sobe)
        g.sg = -self.sg
        return g

    def avanco(self, f):
        return self.anda * min(max(f, 0), self.bate) / 30.0

    def valores(self, base, f):
        v = dict(base)
        for n, pts in self.trilhas.items():
            v[n] = v.get(n, 0.0) + tv(f, pts)
        if self.muda:
            self.muda(v, f, self.sg)
        return v

    def pata(self, l, f):
        """(lugar, inclina) da pata no quadro `f`, no espaço do corpo."""
        onde, inc = Vector((0.0, 0.0, 0.0)), 0.0     # `onde` no mundo (o corpo sai do zero e anda para -Y)
        for sai, chega, (x, y), *resto in self.patas.get(l, []):
            ate = Vector((x, y - self.avanco(chega), 0.0))
            if f <= sai:
                inc = 0.40 * suave(1 - (sai - f) / 5.0)   # o calcanhar descola antes
                break
            if f < chega:
                u = (f - sai) / (chega - sai)
                inc = 0.40 * (1 - suave(u / 0.35))
                if resto and isinstance(resto[0], list):
                    pts = [(sai, (*onde.xy, 0.0))]
                    for q, o, *m in resto[0]:
                        pts.append((q, (*ate.xy, 0.0) if o is None else (o[0], o[1] - self.avanco(q), o[2]), *m))
                    if pts[-1][0] < chega:
                        pts.append((chega, (*ate.xy, 0.0)))
                    onde = tv3(f, pts)
                else:
                    alto = resto[0] if resto else self.sobe
                    s_ = 0.6 * u * u * (3 - 2 * u) + 0.4 * u ** 3 * (u * (6 * u - 15) + 10)
                    onde = onde.lerp(ate, s_)
                    onde.z = alto * math.sin(math.pi * u ** 0.8) ** 1.15
                    inc += 0.18 * suave(u / 0.25) * (1 - suave((u - 0.25) / 0.45)) - 0.13 * pulso(u, 0.86, 0.14)
                break
            onde = ate
        return Vector((onde.x, onde.y + self.avanco(f), onde.z)), inc

    def alvos(self, v, f):
        r = {}
        for l in Patas4.OSSOS:
            d, inc = self.pata(l, f)
            r[l] = dict(d=d, inclina=inc + v.get(l + ".inclina", 0.0), **{k: v.get(f"{l}.{k}", 0.0) for k in ("vira", "rola", "abre")})
        return r


# ---------------------------------------------------------------- o clipe

def gravar4(arm, patas, nome, quadros, pose, alvos, laco=False, soltos=None):
    """Um clipe: pose(f) -> Pose do corpo, alvos(f) -> alvos das patas, soltos(poses, laco) -> o que balança."""
    esq = patas.esq
    n = quadros if laco else quadros + 1
    poses = [esq.pose(pose(f)) for f in range(n)]
    pisa = [alvos(f) for f in range(n)]
    raiz = esq.ordem[0]
    desceu = np.zeros(n)
    for _ in range(3):
        falta = np.array([max(0.0, patas.descer(po, a)) for po, a in zip(poses, pisa)])
        if falta.max() < 5e-4:
            break
        for f, dz in enumerate(sem_tranco(falta, laco)):
            poses[f][raiz][1] = poses[f][raiz][1] + l_arm(arm.pose.bones[raiz], (0, 0, -dz))
            desceu[f] += dz
    curtas = {}
    for f, (po, a) in enumerate(zip(poses, pisa)):
        for l, x in patas.resolver(po, a).items():
            if x > 0.004 and a[l]["d"].z < 0.01:
                curtas.setdefault(l, []).append(f)
    if soltos:
        soltos(poses, laco)
    if laco:
        poses.append(poses[0])
    escrever_clipe(arm, nome, poses)
    print("CLIPE4 %-12s %3d quadros; cedeu ate %.3f%s" % (nome, quadros, desceu.max(), "; PATA CURTA " + str({l: (min(x), max(x)) for l, x in curtas.items()}) if curtas else ""))
