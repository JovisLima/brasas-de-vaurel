# Camada que deixa as animações fluidas, por cima das poses feitas por código (rig_lib.amostrar):
#
#   1. Patas presas no chão: cada pé segue um caminho próprio (no apoio anda para trás em velocidade
#      constante, no ar faz um arco) e a perna é resolvida até ele (cinemática inversa). O corpo pode
#      descer, balançar e torcer que o pé não desliza. A velocidade de cada passada é conhecida
#      (Marcha.velocidade), e o jogo acerta o ritmo por ela.
#   2. Molas: rabo, orelhas, antenas, mãos e cauda de névoa chegam um pouco depois do corpo, passam do
#      ponto e voltam, em vez de girar juntos como uma peça só.
#   3. Um quadro-chave por quadro (30 por segundo).
#
# Eixos: os mesmos de anim_criaturas.py (o bicho olha para -Y; andar para a frente é -Y).
import json
import math
from mathutils import Matrix, Quaternion, Vector


class Esqueleto:
    """Contas do esqueleto fora do Blender: pose -> matrizes, pé -> ângulos da perna."""

    def __init__(self, arm):
        self.arm = arm
        self.ordem = [b.name for b in arm.data.bones]  # o pai sempre vem antes
        self.pai = {b.name: b.parent.name if b.parent else None for b in arm.data.bones}
        self.rep = {b.name: b.matrix_local.copy() for b in arm.data.bones}
        self.loc = {n: (self.rep[self.pai[n]].inverted() @ self.rep[n]) if self.pai[n] else self.rep[n].copy() for n in self.ordem}
        self.comp = {b.name: b.length for b in arm.data.bones}

    def pose(self, dic):
        """Pose por código ({osso: (giros, desloc)}) -> {osso: [quaternion local, deslocamento local]}."""
        r = {}
        for n in self.ordem:
            g, d = dic.get(n, ([], None))
            pb = self.arm.pose.bones[n]
            r[n] = [q_soma(pb, g), l_arm(pb, d) if d is not None else Vector()]
        return r

    def matriz(self, po, n, M):
        base = Matrix.Translation(po[n][1]) @ po[n][0].to_matrix().to_4x4()
        p = self.pai[n]
        return (M[p] @ self.loc[n] @ base) if p else (self.loc[n] @ base)

    def fk(self, po):
        M = {}
        for n in self.ordem:
            M[n] = self.matriz(po, n, M)
        return M

    def ponta(self, M, n):
        return M[n] @ Vector((0, self.comp[n], 0))

    def gira_mundo(self, po, M, n, q):
        """Gira o osso em volta da própria cabeça por q (espaço da armadura)."""
        p = self.pai[n]
        base = ((M[p] @ self.loc[n]) if p else self.loc[n]).to_quaternion()
        po[n][0] = (base.inverted() @ q @ base @ po[n][0]).normalized()

    def alcancar(self, po, M, ossos, alvo, eixos, voltas=30):
        """Leva a ponta do último osso até o alvo, mexendo o mínimo a partir da pose dada."""
        # alvo além do alcance: a perna estica até quase reta e para ali, em vez de tremer em volta do limite
        raiz = M[ossos[0]].translation.copy()
        elos = [M[o].translation for o in ossos] + [self.ponta(M, ossos[-1])]
        cheio = sum((b - a).length for a, b in zip(elos, elos[1:]))
        ate = Vector(alvo) - raiz
        if ate.length > 0.985 * cheio:
            alvo = raiz + ate * (0.985 * cheio / ate.length)
        for _ in range(voltas):
            tip = self.ponta(M, ossos[-1])
            erro = Vector(alvo) - tip
            if erro.length < 4e-4:
                break
            if erro.length > 0.08:
                erro *= 0.08 / erro.length
            cols = [(n, e, e.cross(tip - M[n].translation)) for n in ossos for e in eixos[n]]
            JJ = Matrix(((8e-4, 0, 0), (0, 8e-4, 0), (0, 0, 8e-4)))
            for _n, _e, c in cols:
                for i in range(3):
                    for j in range(3):
                        JJ[i][j] += c[i] * c[j]
            w = JJ.inverted() @ erro
            for n in ossos:
                q = Quaternion()
                for m, e, c in cols:
                    if m == n:
                        q = Quaternion(e, max(-0.35, min(0.35, c.dot(w)))) @ q
                self.gira_mundo(po, M, n, q)
            for n in ossos:
                M[n] = self.matriz(po, n, M)

    def dobrar(self, po, M, ossos, alvo, polo):
        """Perna de duas juntas resolvida de uma vez, com o joelho sempre para o lado do `polo` (sem ficar paralelo a ela). É para quem se
        ajoelha: com a canela dobrada rente à coxa, alcancar() pulava de uma solução para outra e as pernas tremiam."""
        a, b = ossos
        h0, j0, p0 = self.rep[a].translation, self.rep[b].translation, esq_ponta_repouso(self, b)
        la, lb = (j0 - h0).length, (p0 - j0).length

        def base(osso, eixo):
            """O osso e a dobradiça dele como uma base ortonormal."""
            y = osso.normalized()
            x = (eixo - y * eixo.dot(y)).normalized()
            return Matrix((x, y, x.cross(y))).transposed()

        def plano(ate):
            u = ate.normalized()
            return u, (polo - u * polo.dot(u)).normalized()
        u0, lado0 = plano(p0 - h0)
        h = M[a].translation.copy()
        ate = Vector(alvo) - h
        u, lado = plano(ate)
        d = max(abs(la - lb) + 1e-3 * la, min(0.985 * (la + lb), ate.length))
        c = (la * la + d * d - lb * lb) / (2 * la * d)
        j = h + (u * c + lado * math.sqrt(max(0.0, 1 - c * c))) * la
        for n, novo, velho in ((a, j - h, j0 - h0), (b, h + u * d - j, p0 - j0)):
            M[n] = self.matriz(po, n, M)
            quer = (base(novo, u.cross(lado)) @ base(velho, u0.cross(lado0)).transposed()).to_quaternion() @ self.rep[n].to_quaternion()
            self.gira_mundo(po, M, n, quer @ M[n].to_quaternion().inverted())
            M[n] = self.matriz(po, n, M)


class Marcha:
    """Um jeito de andar: quadros do ciclo, fração do ciclo com o pé no chão (apoio), meio passo e
    altura do pé no ar (na escala do arquivo) e a fase de cada pé."""

    def __init__(self, quadros, apoio, meio, sobe, fases):
        self.quadros, self.apoio, self.meio, self.sobe, self.fases = quadros, apoio, meio, sobe, fases

    @property
    def velocidade(self):
        """Quanto o bicho anda por segundo (tamanhos do arquivo) para o pé não patinar."""
        return 2 * self.meio / (self.apoio * self.quadros / FPS)

    def pe(self, nome, t, meio=None):
        """(desvio do pé, quanto está no ar 0..1, fração do voo ou None, fração do apoio ou None)."""
        s_ = self.meio if meio is None else meio
        f = (t + self.fases[nome]) % 1.0
        if f < self.apoio:
            k = f / self.apoio
            return Vector((0, -s_ + 2 * s_ * k, 0)), 0.0, None, k
        u = (f - self.apoio) / (1 - self.apoio)
        # curva que sai e chega na mesma velocidade do apoio: sem tranco ao tirar e ao pôr o pé
        m = 2 * s_ / self.apoio * (1 - self.apoio)
        y = (2 * u ** 3 - 3 * u ** 2 + 1) * s_ + (u ** 3 - 2 * u ** 2 + u) * m + (-2 * u ** 3 + 3 * u ** 2) * -s_ + (u ** 3 - u ** 2) * m
        ar = math.sin(math.pi * u ** 0.85) ** 1.2 if 0 < u < 1 else 0.0
        return Vector((0, y, self.sobe * ar)), ar, u, None


class Mola:
    def __init__(self, ossos, hz=2.2, amortece=0.35, ganho=1.0):
        self.ossos, self.hz, self.amortece, self.ganho = ossos, hz, amortece, ganho


def aplicar_molas(esq, poses, molas, laco):
    """Cada osso da mola persegue a pose com atraso. No laço roda 3 ciclos e guarda o último."""
    n = len(poses)
    for mola in molas:
        w = TAU * mola.hz
        for osso in mola.ossos:
            if osso not in esq.pai:
                continue
            Ms = [esq.fk(po) for po in poses]
            alvos = [esq.ponta(M, osso) for M in Ms]
            x, v = alvos[0].copy(), Vector()
            fim = {}
            sub = 6
            dt = 1.0 / FPS / sub
            for q in range((n - 1) * 3 + 1 if laco else n):
                i = q % (n - 1) if laco else q
                ant = alvos[(i - 1) % (n - 1)] if laco else alvos[max(0, i - 1)]
                for k in range(sub):
                    a = ant.lerp(alvos[i], (k + 1) / sub)
                    v += ((a - x) * w * w - v * 2 * mola.amortece * w) * dt
                    x += v * dt
                fim[i] = x.copy()
            if laco:
                fim[n - 1] = fim[0]
            for i, po in enumerate(poses):
                h = Ms[i][osso].translation
                d = alvos[i] - h
                novo = d + (fim[i] - alvos[i]) * mola.ganho
                if d.length > 1e-5 and novo.length > 1e-5:
                    q = d.rotation_difference(novo)
                    if q.angle > 0.7:
                        q = Quaternion(q.axis, 0.7)
                    esq.gira_mundo(po, Ms[i], osso, q)


class Pernas:
    """Os pés de um bicho: ossos de cada perna, onde o pé pisa e em que eixos cada junta dobra."""

    def __init__(self, esq):
        self.esq, self.pes, self.pele, self.garra = esq, {}, None, False
        self.joelho = {}    # {pé: para onde o joelho aponta}: perna resolvida por Esqueleto.dobrar (quem se ajoelha)

    def por(self, nome, ossos, eixos, pisa=None, sola=None):
        p = esq_ponta_repouso(self.esq, ossos[-1])
        self.pes[nome] = dict(ossos=ossos, eixos=eixos, pisa=Vector(pisa) if pisa else p, sola=sola)

    def pousar(self, pele, base, meio):
        """Leva o apoio de cada pata até o chão, com o corpo na pose `base`: na foto do modelo várias vieram no ar. Se a
        perna não alcança ali nas duas pontas do passo (`meio`, o maior meio passo), pisa mais perto do quadril."""
        import numpy as np
        self.pele = pele  # daqui em diante a altura da pata sai da malha (firmar)
        for nome, pe in self.pes.items():
            ossos, solto = pe["ossos"], pe["pisa"]
            quais = pele.de(ossos)
            quadril = self.esq.fk(base)[ossos[0]].translation
            cheio = 0.97 * sum(self.esq.comp[o] for o in ossos)
            z = 0.0
            for _ in range(6):
                def falta(p):
                    return max(0.0, *((p + Vector((0, s_, 0)) - quadril).length - cheio for s_ in (-meio, meio)))
                opcoes = [Vector((solto.x + (quadril.x - solto.x) * a, solto.y + (quadril.y - solto.y) * b, z)) for a in np.linspace(0, 0.8, 17) for b in np.linspace(0, 1, 21)]
                pe["pisa"] = min(opcoes, key=lambda p: (round(falta(p), 3), (p - solto).length))
                baixos = []
                for s_ in (-0.7 * meio, 0.0, 0.7 * meio):
                    po = {o: [q.copy(), d.copy()] for o, (q, d) in base.items()}
                    self.resolver(po, {nome: Vector((0, s_, 0))})
                    baixos.append(np.sort(pele.alturas(self.esq.fk(po), quais))[:3].mean())
                z -= float(np.mean(baixos))
                if abs(np.mean(baixos)) < 1e-3:
                    break

    def firmar(self, pele, poses, alvos, laco):
        """Depois de resolvidas, acerta a altura de cada pata pelo que dela encosta de verdade: a ponta inclina com o passo
        e com o corpo, e furava o chão ou ficava no ar."""
        import numpy as np
        n = len(poses) - 1 if laco else len(poses)
        for nome, pe in self.pes.items():
            ossos = pe["ossos"] + [o for o in [pe["sola"]] if o]
            # a sola fica na altura pedida e a canela, que no ar pode passar mais baixo que ela, só não entra no chão
            sola, canela = pele.de(ossos[-1:] if pe["sola"] else ossos), pele.de(ossos[-2:] if pe["sola"] else ossos)
            acerto = np.zeros(n)
            for _ in range(3):
                for f in range(n):
                    d = alvos[f][0].get(nome)
                    if d is None:
                        continue
                    M = self.esq.fk(poses[f])
                    alto, baixo = (float(np.sort(pele.alturas(M, quais))[:3].mean()) for quais in (sola, canela))
                    acerto[f] = np.clip(acerto[f] + max(d.z - alto, -baixo), -0.06, 0.06)
                    self.resolver(poses[f], {nome: d + Vector((0, 0, float(acerto[f])))}, alvos[f][1])
            if laco:
                for o in ossos:
                    poses[n][o] = [poses[0][o][0].copy(), poses[0][o][1].copy()]

    def calcar(self, pele):
        """A sola de cada pé, medida na malha a partir do tornozelo (rolar)."""
        self.pele = pele
        for pe in self.pes.values():
            junta = self.esq.rep[pe["sola"]].translation
            pe["planta"] = pele.co[pele.de([pe["sola"]])][:, :3] - [*junta]
            pe["alto"] = junta.z

    def rolar(self, nome, ang):
        """Quanto o tornozelo anda para a sola inclinada encostar no chão sem furar: quem fica parado é o dedo (calcanhar no
        alto, ang > 0) ou o calcanhar."""
        import numpy as np
        c = self.pes[nome]["planta"]

        def gira(a):
            return c[:, 1] * math.cos(a) - c[:, 2] * math.sin(a), c[:, 1] * math.sin(a) + c[:, 2] * math.cos(a)
        toca = np.argsort(gira(0.4 if ang > 0 else -0.25)[1])[:3]
        y, z = gira(ang)
        return Vector((0, float((c[:, 1] - y)[toca].mean()), -self.pes[nome]["alto"] - float(np.sort(z)[:3].mean())))

    def resolver(self, po, desvios, solas=None):
        M = self.esq.fk(po)
        for nome, d in desvios.items():
            if d is None:
                continue
            pe = self.pes[nome]
            ang = (solas or {}).get(nome, 0.0)
            if pe["sola"]:
                d = d + self.rolar(nome, ang)
            if nome in self.joelho:
                self.esq.dobrar(po, M, pe["ossos"], pe["pisa"] + d, self.joelho[nome])
            else:
                self.esq.alcancar(po, M, pe["ossos"], pe["pisa"] + d, pe["eixos"])
            if pe["sola"]:  # o pé do bípede fica paralelo ao chão, mais a inclinação pedida
                s_ = pe["sola"]
                M[s_] = self.esq.matriz(po, s_, M)
                quer = Quaternion(X, ang) @ self.esq.rep[s_].to_quaternion()
                self.esq.gira_mundo(po, M, s_, quer @ M[s_].to_quaternion().inverted())
            elif self.garra:
                self.travar(po, M, pe["ossos"][-1])

    def travar(self, po, M, o):
        """Pata apoiada: a perna varre para trás e a garra girava com ela. O último osso torce em volta dele mesmo, sem sair do
        joelho nem da ponta, até a garra ficar virada como no repouso."""
        q = M[o].to_quaternion() @ self.esq.rep[o].to_quaternion().inverted()
        giro = (2 * math.atan2(q.z, q.w) + math.pi) % TAU - math.pi
        eixo = (self.esq.ponta(M, o) - M[o].translation).normalized()
        if abs(eixo.z) > 0.3:
            self.esq.gira_mundo(po, M, o, Quaternion(eixo, max(-0.7, min(0.7, -giro / eixo.z))))

    def ceder(self, arm, poses, alvos, laco):
        """Onde uma perna apoiada não chega ao chão, o corpo desce o que falta (até um vigésimo da altura), com os quadros
        vizinhos começando antes: sem isso o quadril puxava o pé, que escorregava ou saía do chão de repente."""
        import numpy as np
        raiz, n = self.esq.ordem[0], len(poses) - 1 if laco else len(poses)
        falta = np.zeros(n)
        for f in range(n):
            M = self.esq.fk(poses[f])
            chao = {nome: d for nome, d in alvos[f][0].items() if d is not None and d.z < 1e-3}
            if len(chao) <= len(self.pes) // 2 > 1:  # bote, com metade das patas no ar: as outras soltam o chão, não seguram o salto
                continue
            for nome, d in chao.items():
                pe = self.pes[nome]
                elos = [M[o].translation for o in pe["ossos"]] + [self.esq.ponta(M, pe["ossos"][-1])]
                cheio = 0.98 * sum((b - a).length for a, b in zip(elos, elos[1:]))
                ate = pe["pisa"] + d - elos[0]
                if pe["sola"]:
                    ate += self.rolar(nome, alvos[f][1].get(nome, 0.0))
                falta[f] = max(falta[f], min(0.05, -ate.z - math.sqrt(max(0.0, cheio ** 2 - ate.xy.length_squared))))
        for po, dz in zip(poses, sem_tranco(falta, laco)):
            po[raiz][1] = po[raiz][1] + l_arm(arm.pose.bones[raiz], (0, 0, -dz))
        if laco:
            poses[n][raiz] = [poses[0][raiz][0].copy(), poses[0][raiz][1].copy()]

    def resolver_clipe(self, poses, alvos, laco):
        """Prende os pés no clipe inteiro sem o joelho virar de lado entre dois quadros: cada quadro parte da perna
        já resolvida do anterior. No laço, a segunda volta fecha com a primeira. Depois alisa os ângulos e prende de novo."""
        n = len(poses) - 1 if laco else len(poses)
        if len(self.joelho) == len(self.pes):     # a solução é uma só: nada a alisar
            for f in range(n):
                self.resolver(poses[f], *alvos[f])
            return
        soltas = [{o: po[o][0].copy() for pe in self.pes.values() for o in pe["ossos"]} for po in poses]
        ant = {}

        def prende(f, partida):
            desv, solas = alvos[f]
            for nome, d in desv.items():
                if d is not None:
                    for o in self.pes[nome]["ossos"]:
                        if o in partida:
                            poses[f][o][0] = partida[o].copy()
            self.resolver(poses[f], desv, solas)

        for f in list(range(n)) * (2 if laco else 1):
            prende(f, {o: mistura_q(soltas[f][o], q, 0.75) for o, q in ant.items()} or soltas[f])
            ant = {o: poses[f][o][0].copy() for o in soltas[f]}
        for volta in range(24):
            feito = [{o: poses[f][o][0].copy() for o in soltas[f]} for f in range(n)]
            pior = max(2 * math.acos(min(1.0, abs(feito[f][o].dot(feito[f - 1][o])))) for f in range(0 if laco else 1, n) for o in feito[f])
            if volta >= 8 and pior < 0.5:  # 30 graus num quadro
                break
            for f in range(n):
                a, b = (f - 1) % n if laco else max(0, f - 1), (f + 1) % n if laco else min(n - 1, f + 1)
                prende(f, {o: mistura_q(mistura_q(feito[a][o], feito[b][o], 0.5), q, 0.5) for o, q in feito[f].items()})
        if laco:
            for o in poses[0]:
                poses[n][o] = [poses[0][o][0].copy(), poses[0][o][1].copy()]


def mistura_q(a, b, k):
    return a.slerp(b if a.dot(b) >= 0 else -b, k)


class Pele:
    """Altura de cada vértice da malha numa pose: mostra o que encosta no chão e o que entra nele."""

    def __init__(self, arm, esq):
        import numpy as np
        malha = next(o for o in arm.children if o.type == 'MESH')
        vs = malha.data.vertices
        self.esq, self.grupos = esq, [g.name for g in malha.vertex_groups]
        self.co = np.array([(*v.co, 1.0) for v in vs])
        W = np.zeros((len(vs), len(self.grupos)))
        for v in vs:
            for g in v.groups:
                W[v.index, g.group] = g.weight
        self.W = W / np.maximum(W.sum(1, keepdims=True), 1e-9)

    def de(self, ossos):
        """Vértices que são mais destes ossos que dos outros."""
        import numpy as np
        return np.nonzero(np.isin(np.array(self.grupos)[self.W.argmax(1)], list(ossos)))[0]

    def pontos(self, M, ossos, quais):
        """(posição somada pelo peso, peso somado) destes ossos em cada vértice."""
        import numpy as np
        co, W = self.co[quais], self.W[quais]
        P, w = np.zeros((len(co), 3)), np.zeros(len(co))
        for k in np.nonzero(W.any(0))[0]:
            n = self.grupos[k]
            if n in ossos:
                P += W[:, k, None] * (co @ np.array(M[n] @ self.esq.rep[n].inverted())[:3].T)
                w += W[:, k]
        return P, w

    def alturas(self, M, quais=slice(None)):
        return self.pontos(M, M, quais)[0][:, 2]


def assentar(arm, esq, poses, desde=0.5, fora=()):
    """Queda: o corpo nunca entra no chão e, a partir de `desde`, descansa encostado nele.
    fora: começos de nome dos ossos que não contam (o que deita no chão por conta própria)."""
    import numpy as np
    pele = Pele(arm, esq)
    quais = pele.de([o for o in esq.ordem if not o.startswith(tuple(fora))]) if fora else slice(None)
    raiz = esq.ordem[0]
    sobe = []
    for i, po in enumerate(poses):
        baixo = float(np.sort(pele.alturas(esq.fk(po), quais))[4])
        k = suave((i / (len(poses) - 1) - desde + 0.15) / 0.15)
        sobe.append(max(0.0, -baixo) * (1 - k) - baixo * k)
    for po, dz in zip(poses, sobe):
        po[raiz][1] = po[raiz][1] + l_arm(arm.pose.bones[raiz], (0, 0, dz))


def levantar(esq, pele, poses, membros, laco):
    """Pinça, chifre ou rabo que passaria do chão gira pela raiz do membro só o bastante para ficar acima dele.
    membros: {primeiro osso: folga até o chão (negativa deixa cravar um pouco)}."""
    import numpy as np
    n = len(poses) - 1 if laco else len(poses)
    angulos = np.linspace(0.0, 1.3, 66)
    for raiz, folga in membros.items():
        if raiz not in esq.pai:
            continue
        ramo = [raiz] + [o for o in esq.ordem if raiz in ascendentes(esq, o)]
        quais = pele.de(ramo)
        sg = -1.0 if esq_ponta_repouso(esq, ramo[-1]).y < esq.rep[raiz].translation.y else 1.0
        falta = np.zeros(n)
        for f in range(n):
            M = esq.fk(poses[f])
            h = M[raiz].translation
            P, w = pele.pontos(M, ramo, quais)
            resto = pele.alturas(M, quais) - P[:, 2]
            y, z = P[:, 1] - w * h.y, P[:, 2] - w * h.z
            alto = np.sort(np.cos(angulos)[:, None] * z + sg * np.sin(angulos)[:, None] * y + w * h.z + resto, axis=1)[:, :3].mean(1)
            passa = np.nonzero(alto >= folga)[0]
            falta[f] = angulos[passa[0] if len(passa) else alto.argmax()]
        for f, giro in enumerate(sem_tranco(falta, laco)):
            esq.gira_mundo(poses[f], esq.fk(poses[f]), raiz, Quaternion(X, sg * giro))
        if laco:
            poses[n][raiz] = [poses[0][raiz][0].copy(), poses[0][raiz][1].copy()]


def tronco_de(esq, pele, pernas, membros):
    """Vértices da barriga e dos cotovelos: tudo menos o que se levanta sozinho (`membros`) e a pata, que é para encostar."""
    fora = {*membros, *(pe["ossos"][-1] for pe in pernas.pes.values())}
    return pele.de([o for o in esq.ordem if not {o, *ascendentes(esq, o)} & fora])


def erguer(arm, esq, pele, pernas, poses, alvos, laco, membros):
    """Bicho rente ao chão: o corpo sobe o que falta para barriga e cotovelos não entrarem nele; as patas seguem onde pisam."""
    import numpy as np
    quais = tronco_de(esq, pele, pernas, membros)
    raiz, n = esq.ordem[0], len(poses) - 1 if laco else len(poses)
    for _ in range(4):
        falta = np.array([max(0.0, -np.sort(pele.alturas(esq.fk(po), quais))[:5].mean()) for po in poses[:n]])
        if falta.max() < 0.002:
            break
        for po, alvo, dz in zip(poses, alvos, sem_tranco(falta, laco)):
            po[raiz][1] = po[raiz][1] + l_arm(arm.pose.bones[raiz], (0, 0, dz))
            pernas.resolver(po, *alvo)
    if laco:
        for o in poses[0]:
            poses[n][o] = [poses[0][o][0].copy(), poses[0][o][1].copy()]


def sem_tranco(falta, laco):
    """O acerto de cada quadro, com os vizinhos começando antes e acabando depois."""
    import numpy as np
    n, voltas = len(falta), range(-3, 4)
    viz = lambda v, f: np.array([v[(f + d) % n if laco else min(n - 1, max(0, f + d))] for d in voltas])
    topo = np.array([viz(falta, f).max() for f in range(n)])
    peso = np.exp(-0.5 * (np.array(voltas) / 1.5) ** 2)
    return [float(viz(topo, f) @ peso / peso.sum()) for f in range(n)]


def ascendentes(esq, o):
    while esq.pai[o]:
        o = esq.pai[o]
        yield o


def esq_ponta_repouso(esq, n):
    return esq.rep[n] @ Vector((0, esq.comp[n], 0))


def amostrar_fluido(arm, nome, quadros, fn, laco=True, pernas=None, pes=None, molas=(), esq=None, cai=True, antes=None, chao=None, rente=False, fim=None):
    """Como rig_lib.amostrar, com pés presos e molas.
    pes(t) -> ({pé: desvio ou None (solto)}, {pé: inclinação da sola}); None = todos parados no lugar.
    antes(po, t): acerto na pose pronta, antes de prender os pés (cabeça até o chão).
    chao: {membro: folga}, o que não pode entrar no chão (levantar); rente: nem a barriga e os cotovelos (erguer).
    fim(poses): última palavra sobre o clipe pronto (as pedras do Eco que desabam)."""
    esq = esq or Esqueleto(arm)
    poses = []
    for f in range(quadros + 1):
        t = 0.0 if laco and f == quadros else f / quadros
        po = esq.pose(fn(t))
        if antes:
            antes(po, t)
        poses.append(po)
    if pernas is not None:
        alvos = [pes(0.0 if laco and f == quadros else f / quadros) if pes else ({n: Vector() for n in pernas.pes}, {}) for f in range(quadros + 1)]
        if nome not in ("andar", "correr"):
            pernas.ceder(arm, poses, alvos, laco)
        pernas.resolver_clipe(poses, alvos, laco)
        if rente:
            erguer(arm, esq, Pele(arm, esq), pernas, poses, alvos, laco, chao or ())
        if pernas.pele:
            pernas.firmar(pernas.pele, poses, alvos, laco)
    if molas:
        aplicar_molas(esq, poses, molas, laco)
    if chao:
        levantar(esq, Pele(arm, esq), poses, chao, laco)
    if nome == "morrer" and cai:
        assentar(arm, esq, poses)
    if hasattr(esq, "acabar"):  # o que segue o corpo pronto (o monte do ombro do Eco atrás do braço)
        for po in poses:
            esq.acabar(po)
    if hasattr(esq, "soltar"):  # o que precisa do clipe inteiro: o que pende e o braço atrás da maça (Arauto)
        esq.soltar(poses, laco)
    if fim:
        fim(poses)
    return escrever_clipe(arm, nome, poses)


def escrever_clipe(arm, nome, poses):
    """Um quadro-chave por quadro. Cada osso da pose é [giro, lugar] ou [giro, lugar, tamanho] (as bolsas da Mãe-Lodo)."""
    act = bpy.data.actions.new(nome)
    if arm.animation_data is None:
        arm.animation_data_create()
    arm.animation_data.action = act
    ant = {}
    for f, po in enumerate(poses):
        for pb in arm.pose.bones:
            q = po[pb.name][0]
            if pb.name in ant and ant[pb.name].dot(q) < 0:
                q = -q  # mesmo lado do quaternion anterior: sem volta completa entre quadros
            ant[pb.name] = q
            pb.rotation_quaternion = q
            pb.location = po[pb.name][1]
            pb.keyframe_insert("rotation_quaternion", frame=f)
            pb.keyframe_insert("location", frame=f)
            if len(po[pb.name]) > 2:
                pb.scale = po[pb.name][2]
                pb.keyframe_insert("scale", frame=f)
    tr = arm.animation_data.nla_tracks.new()
    tr.name = nome
    tr.strips.new(nome, 0, act)
    arm.animation_data.action = None
    for pb in arm.pose.bones:
        pb.rotation_quaternion = Quaternion()
        pb.location = Vector()
        pb.scale = (1, 1, 1)
    return act


# velocidades das passadas de cada criatura (para "marcha" em scripts/inimigo_tripo.gd)
VELOCIDADES = {}


def guardar_velocidade(nome, andar, correr=None):
    VELOCIDADES[nome] = [round(andar.velocidade, 3), round(correr.velocidade, 3) if correr else 0.0]
    print("PASSO", nome, json.dumps(VELOCIDADES[nome]))


# ================================================================ quatro patas
# fases de cada pata (d/e = lados, 1 frente, 2 trás)
FASES_PASSO = {"2_e": 0.0, "1_e": 0.25, "2_d": 0.5, "1_d": 0.75}      # passo de quatro tempos
FASES_GALOPE = {"2_e": 0.0, "2_d": 0.1, "1_e": 0.45, "1_d": 0.57}     # galope: atrás, atrás, frente, frente
FASES_TROTE = {"2_e": 0.0, "1_d": 0.03, "2_d": 0.5, "1_e": 0.53}      # trote: pares cruzados


def pernas_quatro(esq, pele, abertas=None):
    """abertas: pernas para os lados (jacaré), com o maior meio passo. O ombro gira de lado, com o cotovelo na mesma altura, e
    a pata pisa mais perto do corpo se a perna não chega às duas pontas do passo."""
    pn = Pernas(esq)
    pontas = {fl: esq_ponta_repouso(esq, f"pata{fl}_c") for fl in FASES_PASSO}
    for fl in pontas:
        o = [f"pata{fl}_{s_}" for s_ in "abc"]
        # a perna leva o tornozelo; o pé tem osso próprio e fica deitado no chão
        pn.por(fl, o, {n: (X, Y, Z) for n in o} if abertas else {o[0]: (X, Y), o[1]: (X,), o[2]: (X,)}, sola=f"pe{fl}")
    pn.calcar(pele)
    # para andar, o meio do passo é o meio do par (as patas vêm da foto uma na frente da outra)
    pn.meio = {}
    for fr in "12":
        y = (pontas[fr + "_d"].y + pontas[fr + "_e"].y) / 2
        # e nunca muito adiante do ombro, senão a perna só estica e não empurra o corpo
        y = max(y, (esq.rep[f"pata{fr}_d_a"].translation.y + esq.rep[f"pata{fr}_e_a"].translation.y) / 2 - 0.025)
        for l in "de":
            fl = f"{fr}_{l}"
            pn.meio[fl] = Vector((0, y - pontas[fl].y, 0))
            if abertas:
                quadril, pe = esq.rep[f"pata{fl}_a"].translation, pontas[fl] + pn.meio[fl]
                longe = (0.94 * sum(esq.comp[o] for o in pn.pes[fl]["ossos"])) ** 2 - (pe.z - quadril.z) ** 2 - (abs(pe.y - quadril.y) + abertas) ** 2
                pn.meio[fl].x = min(0.0, math.sqrt(max(0.0, longe)) - abs(pe.x - quadril.x)) * (1 if pe.x > quadril.x else -1)
    return pn


def anim_quatro_fluida(nome, andar, correr, ataque="mordida", galope=True, peso=0.5, molas=(), extra=None, pasta=1.0, gestos=(), abertas=False):
    """andar e correr: Marcha. peso 0 (leve) a 1 (pesado): menos salto, mais ginga.
    extra(P, acao, t) mexe no que só alguns têm (asas). pasta: quanto abaixa a cabeça parado.
    gestos: clipes de descanso que o bicho tem (pastar, farejar, fucar, uivar, empinar).
    abertas: bicho rente ao chão, de pernas para os lados.
    Fora dos gestos nada entra no chão: rabo e pescoço se levantam sozinhos e, por barriga ou cotovelo, o corpo todo sobe."""
    def fn(arm):
        esq = Esqueleto(arm)
        pele = Pele(arm, esq)
        pn = pernas_quatro(esq, pele, max(andar.meio, correr.meio) if abertas else None)
        rente = dict(chao={"rabo_a": 0.0, "pescoco": 0.0}, rente=True)
        vao = sorted(pele.co[tronco_de(esq, pele, pn, rente["chao"]), 2])[4]
        agacha = min(1.0, vao / 0.08)  # quem já anda com a barriga e os cotovelos rentes quase não agacha
        ossos = arm.pose.bones
        orelhas = [l for l in "de" if f"orelha_{l}" in ossos]

        def fim(P, acao, t):
            if extra:
                extra(P, acao, t)
            if abertas and "quadril" in P and acao != "morrer":
                P["quadril"][1].z *= 0.25  # a barriga já anda quase no chão
            return P

        def orelha(P, lado, frente=0.0, abre=0.0):
            if lado in orelhas:
                sg = 1 if lado == "d" else -1
                P.gira(f"orelha_{lado}", X, frente)
                P.gira(f"orelha_{lado}", Y, sg * abre)

        def marcha(m, acao):
            corre = acao == "correr"

            def pose(t):
                P = Pose()
                for fl in m.fases:
                    _, ar, u, k = m.pe(fl, t)
                    dobra = (0.75 if corre else 0.55) * ar
                    pata_q(P, "pata" + fl, frente=0.12 * ar, dobra=dobra, traseira=fl[0] == "2")
                if corre and galope:
                    # a coluna fecha quando as patas se juntam e abre no salto; o corpo voa uma vez por ciclo
                    c = onda(t, 1, 0.02)
                    P.move("quadril", (0, 0, -0.012 + 0.03 * (1 - 0.6 * peso) * onda(t, 1, -0.55)))
                    P.gira("quadril", X, 0.13 * (1 - 0.4 * peso) * onda(t, 1, -0.3))
                    P.gira("peito", X, -0.16 * (1 - 0.4 * peso) * onda(t, 1, -0.12))
                    P.gira("pescoco", X, 0.16 + 0.12 * onda(t, 1, 0.12))
                    P.gira("cabeca", X, -0.14 - 0.09 * onda(t, 1, 0.05))
                    P.gira("quadril", Z, 0.03 * c)
                    P.gira("rabo_a", X, 0.16 + 0.1 * onda(t, 1, 0.3))
                else:
                    k_ = 1.5 if corre else 1.0
                    P.move("quadril", (0.008 * k_ * onda(t, 1, 0.1), 0, -0.014 + 0.007 * k_ * onda(t, 2, 0.05)))
                    P.gira("quadril", Y, (0.03 + 0.03 * peso) * k_ * onda(t, 1, 0.05))
                    P.gira("quadril", Z, 0.05 * k_ * onda(t, 1, 0.2))
                    P.gira("peito", Z, -0.08 * k_ * onda(t, 1, 0.2))
                    P.gira("peito", Y, -(0.03 + 0.02 * peso) * onda(t, 1, 0.2))
                    P.gira("pescoco", X, (0.12 if corre else 0.05) + 0.05 * k_ * onda(t, 2, 0.3))
                    P.gira("cabeca", X, -0.04 * k_ * onda(t, 2, 0.18))
                    P.gira("pescoco", Z, 0.04 * onda(t, 1, 0.35))
                    P.gira("rabo_a", Z, 0.14 * k_ * onda(t, 1, 0.3))
                for l in orelhas:
                    orelha(P, l, 0.45 if corre else 0.06 * onda(t, 2, 0.1))
                return fim(P, acao, t)

            def pes(t):
                r, so = {}, {}
                for fl in m.fases:
                    d, ar, u, k = m.pe(fl, t)
                    # no fim do apoio rola na ponta dos dedos, no ar o pé pende para trás, e pousa plano
                    empurra = max(0.0, ((k or 0.0) - 0.68) / 0.32) if u is None else 0.0
                    so[fl] = 0.55 * empurra if u is None else 0.55 * (1 - suave(u / 0.85)) + 0.75 * ar * (1 - u) - 0.1 * pulso(u, 0.85, 0.15)
                    r[fl] = d + pn.meio[fl]
                return r, so
            amostrar_fluido(arm, acao, m.quadros, pose, True, pn, pes, molas, esq, **rente)

        def parado(t):
            # respira, troca o peso de lado, olha em volta, abaixa para farejar; as patas não saem do lugar
            P = Pose()
            baixa = curva(t, [(0, 0), (0.5, 0), (0.6, 1), (0.8, 0.9), (0.92, 0), (1, 0)]) * pasta
            olha = curva(t, [(0, 0), (0.08, 0), (0.16, 1), (0.26, 1), (0.36, -0.8), (0.45, -0.8), (0.54, 0), (1, 0)])
            lado = curva(t, [(0, -1), (0.2, -1), (0.42, 1), (0.75, 1), (1, -1)])
            r = onda(t, 4)
            P.move("quadril", (0.012 * lado, 0.006 * baixa, -0.006 + 0.004 * r))
            P.gira("quadril", Y, 0.025 * lado)
            P.gira("peito", X, 0.02 * r + 0.05 * baixa)
            P.gira("peito", Z, 0.05 * olha)
            P.gira("pescoco", Z, 0.28 * olha)
            P.gira("pescoco", X, 0.5 * baixa - 0.02 * r)
            P.gira("cabeca", Z, 0.3 * olha)
            P.gira("cabeca", Y, 0.1 * olha)
            P.gira("cabeca", X, 0.22 * baixa + 0.05 * onda(t, 16) * baixa)
            P.gira("rabo_a", Z, 0.22 * onda(t, 3) * (1 - 0.6 * baixa))
            P.gira("rabo_b", Z, 0.12 * onda(t, 3, -0.12))
            for l, c1, c2 in (("d", 0.13, 0.66), ("e", 0.33, 0.72)):
                treme = pulso(t, c1, 0.03) + pulso(t, c2, 0.025) + 0.6 * pulso(t, c2 + 0.05, 0.02)
                orelha(P, l, 0.3 * treme, 0.35 * treme)
            return fim(P, "parado", t)

        BATE = GOLPE + 0.05
        quadril0 = esq.rep["quadril"].translation
        atras = (esq_ponta_repouso(esq, "pata2_d_c") + esq_ponta_repouso(esq, "pata2_e_c")) / 2
        eixo = Vector((0, atras.y, quadril0.z * 0.8))  # gira em volta da anca

        def ergue_se(t, k, quanto):
            """De pé nas patas de trás, com as da frente remando no ar."""
            P = Pose()
            ang = -quanto * k
            P.gira("quadril", X, ang)
            P.move("quadril", Quaternion(X, ang) @ (quadril0 - eixo) + eixo - quadril0 + Vector((0, 0, -0.03 * max(0, k))))
            P.gira("pescoco", X, 0.3 * k)
            P.gira("cabeca", X, 0.35 * k)
            P.gira("rabo_a", X, 0.35 * k)
            for i, l in enumerate("de"):
                rema = 0.35 * onda(t, 4, 0.5 * i) * max(0, k)
                pata_q(P, f"pata1_{l}", frente=0.55 * max(0, k) + rema, dobra=1.1 * max(0, k) + 0.5 * rema)
                orelha(P, l, 0.4 * max(0, k))
            return P

        def sobe_patada(t):
            return curva(t, [(0, 0), (0.1, -0.12), (0.4, 1), (0.47, 1.04), (BATE, 0), (0.62, -0.1), (0.76, 0), (1, 0)])

        def pose_ataque(t):
            P = Pose()
            prep = curva(t, [(0, 0), (0.38, 1), (0.5, 1.06), (BATE, 0), (1, 0)])
            vai = curva(t, [(0, 0), (0.5, 0), (BATE, 1), (0.7, 0.86), (0.78, 0.9), (1, 0)])
            desce = agacha * prep
            if ataque == "cabecada":
                # abaixa a cabeça, recua o peso e joga galhada ou presas de baixo para cima
                P.move("quadril", (0, 0.07 * desce - 0.13 * vai, -0.035 * desce - 0.005 * vai))
                P.gira("quadril", X, 0.07 * desce - 0.05 * vai)
                P.gira("peito", X, 0.12 * desce - 0.06 * vai)
                P.gira("pescoco", X, 0.5 * prep + 0.12 * vai)
                P.gira("cabeca", X, 0.42 * prep - 0.34 * vai)
                P.gira("pescoco", Z, 0.1 * prep - 0.12 * vai)
            elif ataque == "bote":
                # agacha com o peso atrás, salta com as quatro patas, morde no ar e volta num pulinho
                volta = pulso(t, 0.88, 0.1)
                P.move("quadril", (0, 0.09 * desce - 0.3 * vai, -0.1 * desce + 0.13 * pulso(t, 0.54, 0.09) - 0.03 * pulso(t, 0.67, 0.07) + 0.03 * volta))
                P.gira("quadril", X, 0.1 * desce - 0.32 * pulso(t, 0.52, 0.08) + 0.16 * pulso(t, 0.63, 0.07))
                P.gira("peito", X, 0.1 * desce - 0.1 * pulso(t, 0.52, 0.08) + 0.08 * vai)
                P.gira("pescoco", X, -0.2 * prep + 0.26 * vai)
                P.gira("cabeca", X, -0.14 * prep - 0.32 * pulso(t, 0.54, 0.06) + 0.05 * vai)
                sacode = onda((t - BATE) / 0.14) * pulso(t, 0.7, 0.11)
                P.gira("cabeca", Z, 0.32 * sacode)
                P.gira("pescoco", Z, 0.16 * sacode)
            elif ataque == "patada":
                # ergue-se nas patas de trás e desaba com as duas da frente
                P = ergue_se(t, sobe_patada(t), 0.62)
                P.gira("pescoco", X, 0.2 * vai)
                P.gira("cabeca", X, -0.3 * pulso(t, 0.42, 0.14) + 0.12 * vai)
                P.gira("peito", X, 0.1 * vai)
                P.gira("peito", Z, 0.08 * onda(t, 2) * prep)
                return fim(P, "atacar", t)
            else:
                # agacha para trás, salta com as patas da frente e morde
                P.move("quadril", (0, 0.07 * desce - 0.16 * vai, -0.05 * desce + 0.012 * vai))
                P.gira("quadril", X, 0.06 * desce - 0.1 * pulso(t, 0.53, 0.08))
                P.gira("peito", X, 0.05 * desce + 0.06 * vai)
                P.gira("pescoco", X, -0.18 * prep + 0.3 * vai)
                P.gira("cabeca", X, -0.12 * prep - 0.1 * vai)
                sacode = onda((t - BATE) / 0.2) * pulso(t, 0.7, 0.14)
                P.gira("cabeca", Z, 0.3 * sacode)
                P.gira("pescoco", Z, 0.15 * sacode)
            for l in "de":
                pata_q(P, f"pata1_{l}", dobra=0.7 * pulso(t, 0.53, 0.08))
                pata_q(P, f"pata2_{l}", dobra=0.35 * prep, traseira=True)
                if ataque == "bote":
                    pata_q(P, f"pata1_{l}", frente=0.5 * pulso(t, 0.53, 0.09))
                orelha(P, l, 0.55 * max(prep, vai))
            P.gira("rabo_a", X, -0.35 * prep + 0.2 * vai)
            return fim(P, "atacar", t)

        # quem tem perna curta levanta menos a pata no golpe: a perna dobrava inteira e o cotovelo virava de lado
        ergue = min(0.09, 0.5 * (esq.rep["pata1_d_a"].translation - pn.pes["1_d"]["pisa"]).length)

        def pes_ataque(t):
            r = {}
            if ataque == "patada":
                solto = 0.09 < t < BATE and sobe_patada(t) > 0.02
                return {"1_d": None if solto else Vector(), "1_e": None if solto else Vector(), "2_d": Vector(), "2_e": Vector()}, {}
            if ataque == "bote":
                for i, l in enumerate("de"):
                    for fr, a, b, c in (("1", 0.44, 0.6, 0.8), ("2", 0.5, 0.65, 0.84)):
                        a, b, c = a + 0.012 * i, b + 0.012 * i, c + 0.02 * i
                        vai = curva(t, [(0, 0), (a, 0), (b, 1), (c, 1), (c + 0.12, 0), (1, 0)])
                        alto = (0.15 if fr == "1" else 0.12) * pulso(t, (a + b) / 2, (b - a) / 2) + 0.05 * pulso(t, c + 0.06, 0.06)
                        r[f"{fr}_{l}"] = Vector((0, -0.3 * vai, alto))
                return r, {k: 0.7 * pulso(t, 0.53 if k[0] == "1" else 0.57, 0.09) for k in r}
            for i, l in enumerate("de"):
                a, b = 0.46 + 0.02 * i, 0.58 + 0.02 * i
                fr = curva(t, [(0, 0), (a, 0), (b, 1), (0.8 + 0.06 * i, 1), (0.92 + 0.06 * i, 0), (1, 0)])
                ar = pulso(t, (a + b) / 2, (b - a) / 2) * ergue + pulso(t, 0.86 + 0.06 * i, 0.055) * 0.035
                r[f"1_{l}"] = Vector((0, -0.12 * fr, ar))
                r[f"2_{l}"] = Vector()
            return r, {}

        def dano(t):
            P = Pose()
            k = curva(t, [(0, 0), (0.16, 1), (0.45, -0.18), (0.7, 0.05), (1, 0)])
            P.move("quadril", (0.02 * k, 0.05 * k, -0.03 * abs(k)))
            P.gira("quadril", Y, 0.08 * k)
            P.gira("peito", Z, 0.1 * k)
            P.gira("pescoco", X, -0.28 * k)
            P.gira("pescoco", Z, 0.22 * k)
            P.gira("cabeca", Z, 0.22 * k)
            for l in "de":
                orelha(P, l, 0.6 * max(0, k))
            return fim(P, "dano", t)

        def morrer(t):
            # as patas da frente cedem, o corpo ajoelha, tomba de lado, quica de leve e a cabeça assenta
            P = Pose()
            cede = curva(t, [(0, 0), (0.3, 1), (1, 1)])
            tomba = curva(t, [(0, 0), (0.22, 0), (0.56, 1.04), (0.66, 0.97), (0.76, 1), (1, 1)])
            P.move("raiz", (0, 0, -0.08 * pulso(t, 0.3, 0.25)))
            P.gira("raiz", Y, 1.68 * tomba)  # passa um pouco dos 90 graus: o flanco assenta, não os pés
            P.gira("peito", X, 0.16 * pulso(t, 0.28, 0.2))
            for fl in FASES_PASSO:
                fr = fl[0] == "1"
                atraso = curva(t, [(0, 0), (0.08 if fr else 0.18, 0), (0.42 if fr else 0.55, 1), (1, 1)])
                chuta = 0.12 * onda(t, 3, 0.2 if fr else 0.5) * pulso(t, 0.62, 0.2)
                pata_q(P, "pata" + fl, frente=(0.22 if fr else -0.2) * atraso + chuta, dobra=0.62 * atraso, traseira=not fr)
            cab = curva(t, [(0, 0), (0.3, -0.25), (0.6, 0.35), (0.72, 0.2), (0.85, 0.26), (1, 0.26)])
            P.gira("pescoco", X, cab)
            P.gira("cabeca", X, 0.5 * cab)
            for l in orelhas:
                orelha(P, l, 0.35 * cede)
            return fim(P, "morrer", t)

        # ---- gestos de descanso, de vez em quando no meio do "parado" (inimigo_tripo.gd)
        focinho = esq_ponta_repouso(esq, "cabeca")
        nuca = esq.rep["pescoco"].translation

        def ao_chao(baixa, frente, altura=0.03):
            """Leva o focinho até o chão (pescoço e cabeça), na medida de baixa(t), ou até onde
            o pescoço alcança: o peito só acompanha, senão as patas da frente ajoelham."""
            alcance = (focinho - nuca).length
            longe = max(0.85 * alcance, 0.92 * math.sqrt(max(0.0, alcance ** 2 - (nuca.z - altura) ** 2)))

            def antes(po, t):
                k = baixa(t)
                if k <= 0.0:
                    return
                M = esq.fk(po)
                tip = esq.ponta(M, "cabeca")
                chao = Vector((tip.x, nuca.y - longe - frente(t), altura + 0.008 * onda(t, 14)))
                esq.alcancar(po, M, ["pescoco", "cabeca"], tip.lerp(chao, k), {"pescoco": (X,), "cabeca": (X,)}, voltas=24)
            return antes

        desce = lambda t: curva(t, [(0, 0), (0.16, 1), (0.84, 1), (1, 0)])

        def gesto(jeito):
            def pose(t):
                P = Pose()
                k = desce(t)
                P.move("quadril", (0.01 * onda(t), 0.01 * k, -0.01 * k))
                P.gira("peito", X, 0.13 * k)
                # a cabeça já desce curvada; o acerto fino é do ao_chao
                P.gira("pescoco", X, 0.5 * k)
                P.gira("cabeca", X, 0.1 * k)
                P.gira("pescoco", Z, {"farejar": 0.28, "fucar": 0.12}.get(jeito, 0.16) * k * onda(t, 2 if jeito == "farejar" else 1))
                P.gira("rabo_a", Z, 0.25 * onda(t, 3))
                P.gira("rabo_b", Z, 0.14 * onda(t, 3, -0.12))
                if jeito == "fucar":
                    P.gira("quadril", X, 0.03 * k * onda(t, 5))
                for l, c in (("d", 0.35), ("e", 0.62)):
                    orelha(P, l, 0.35 * pulso(t, c, 0.03), 0.4 * pulso(t, c, 0.03) + 0.3 * pulso(t, c + 0.06, 0.025))
                return fim(P, "parado", t)
            return pose

        def uivar(t):
            # abaixa, joga a cabeça para trás, sustenta tremendo e volta
            P = Pose()
            k = curva(t, [(0, 0), (0.12, -0.35), (0.3, 1), (0.78, 1), (1, 0)])
            c = max(0.0, k)
            P.move("quadril", (0, 0.03 * c, -0.035 * c))
            P.gira("quadril", X, -0.1 * c)
            P.gira("peito", X, -0.1 * k)
            P.gira("pescoco", X, -0.5 * k)
            P.gira("cabeca", X, -0.75 * k + 0.02 * onda(t, 22) * c)
            P.gira("cabeca", Z, 0.08 * onda(t, 2) * c)
            P.gira("rabo_a", X, 0.2 * c)
            for l in orelhas:
                orelha(P, l, 0.6 * c)
            return fim(P, "parado", t)

        def empina(t):
            return curva(t, [(0, 0), (0.12, -0.12), (0.36, 1), (0.46, 1.05), (0.58, 0.95), (0.8, 0), (0.88, -0.05), (1, 0)])

        def empinar(t):
            P = ergue_se(t, empina(t), 0.72)
            P.gira("cabeca", Z, 0.1 * onda(t, 3) * max(0, empina(t)))
            return fim(P, "parado", t)

        def pes_empinar(t):
            solto = empina(t) > 0.02
            return {"1_d": None if solto else Vector(), "1_e": None if solto else Vector(), "2_d": Vector(), "2_e": Vector()}, {}

        GESTOS = {
            "pastar": (170, ao_chao(desce, lambda t: 0.02 * onda(t, 3))),
            "farejar": (120, ao_chao(desce, lambda t: 0.04 * onda(t, 1), 0.06)),
            "fucar": (130, ao_chao(desce, lambda t: 0.05 * abs(onda(t, 2.5)), 0.02)),
        }
        for g in gestos:
            if g == "uivar":
                amostrar_fluido(arm, g, 110, uivar, False, pn, None, molas, esq)
            elif g == "empinar":
                amostrar_fluido(arm, g, 52, empinar, False, pn, pes_empinar, molas, esq)
            else:
                amostrar_fluido(arm, g, GESTOS[g][0], gesto(g), False, pn, None, molas, esq, antes=GESTOS[g][1])

        amostrar_fluido(arm, "parado", 150, parado, True, pn, None, molas, esq, **rente)
        marcha(andar, "andar")
        marcha(correr, "correr")
        amostrar_fluido(arm, "atacar", 36, pose_ataque, False, pn, pes_ataque, molas, esq, **rente)
        amostrar_fluido(arm, "dano", 18, dano, False, pn, None, molas, esq, **rente)
        amostrar_fluido(arm, "morrer", 54, morrer, False, None, None, molas, esq)
        guardar_velocidade(nome, andar, correr)
    return fn


# ================================================================ seis patas em volta do corpo
def pernas_volta(esq, P_, juntas=2):
    pn = Pernas(esq)
    pn.garra = True
    for p in P_:
        a, *resto = p.ossos[:juntas]
        # os três eixos na raiz: só com erguer e virar, a pata que passa embaixo do corpo dava meia-volta num quadro
        pn.por(a[:-2], [a, *resto], {a: (X, Y, Z), **{b: (p.eixo_ergue,) for b in resto}})
    return pn


def anim_volta_fluida(nome, andar, correr, extras, chifre, molas=(), vira=2.7, n=3, juntas=2, baixa=0.0, empina=0.0, chao=None):
    """andar/correr: (quadros, apoio, meio passo, altura do pé). extras(P, t, prep, vai, acao): garras,
    chifre, antenas e cauda. chifre: abaixa e chifra; senão empina e bate com as garras.
    n: patas de cada lado; juntas: ossos de cada pata.
    baixa e empina: quanto o corpo desce e levanta a frente para todas as patas alcançarem o chão.
    chao: {membro: folga}, o que não entra no chão (levantar); no golpe ele pode encostar."""
    def fn(arm):
        esq = Esqueleto(arm)
        pele = Pele(arm, esq)
        P_ = [p for p in pernas(arm, "pata", n=n) if len(pele.de(p.ossos))]  # pata que a malha não tem não pisa
        fases = {p.ossos[0][:-2]: p.fase for p in P_}

        def assenta(pose, quanto=lambda t: 1.0):
            def com_base(t):
                P = pose(t)
                P.move("raiz", (0, 0, -baixa * quanto(t)))
                return P.gira("corpo", X, -empina * quanto(t))
            return com_base

        def apoio(meio):
            pn = pernas_volta(esq, P_, juntas)
            pn.pousar(pele, esq.pose(assenta(lambda t: Pose())(0.0)), meio)
            return pn
        firme = apoio(0.05)

        def marcha(m, acao):
            k = 1.6 if acao == "correr" else 1.0

            def pose(t):
                P = Pose()
                for p in P_:
                    ar = m.pe(p.ossos[0][:-2], t)[1]
                    p.ergue(P, 0.3 * ar, dobra=0.35 * ar)
                P.move("raiz", (0.006 * k * onda(t), 0, -0.012 + 0.008 * k * onda(t, 2, 0.1)))
                P.gira("corpo", Y, 0.03 * k * onda(t, 1, 0.05))
                P.gira("corpo", Z, 0.035 * k * onda(t, 1, 0.25))
                P.gira("corpo", X, 0.03 * k + 0.02 * k * onda(t, 2, 0.3))
                extras(P, t, 0.0, 0.0, acao)
                return P
            amostrar_fluido(arm, acao, m.quadros, assenta(pose), True, apoio(m.meio), lambda t: ({n: m.pe(n, t)[0] for n in m.fases}, {}), molas, esq, chao=chao)

        def parado(t):
            P = Pose()
            olha = curva(t, [(0, 0), (0.1, 0), (0.22, 1), (0.38, 1), (0.52, -1), (0.68, -1), (0.8, 0), (1, 0)])
            P.move("raiz", (0.012 * olha, 0, -0.008 + 0.007 * onda(t, 3)))
            P.gira("corpo", Z, 0.09 * olha)
            P.gira("corpo", Y, 0.03 * olha)
            P.gira("corpo", X, 0.015 * onda(t, 3, 0.2))
            extras(P, t, 0.0, 0.0, "parado")
            return P

        def pes_parado(t):
            # de vez em quando uma pata tateia o chão
            return {n: Vector((0, 0, 0.05 * pulso(t, 0.08 + 0.9 * i / len(fases), 0.035))) for i, n in enumerate(fases)}, {}

        BATE = GOLPE + 0.05

        def atacar(t):
            P = Pose()
            prep = curva(t, [(0, 0), (0.36, 1), (0.5, 1.07), (BATE, 0), (1, 0)])
            vai = curva(t, [(0, 0), (0.5, 0), (BATE, 1), (0.69, 0.84), (0.78, 0.9), (1, 0)])
            if chifre:
                P.gira("corpo", X, 0.17 * prep - 0.24 * vai)
                P.move("raiz", (0, 0.07 * prep - 0.13 * vai, -0.02 * prep + 0.02 * vai))
            else:
                P.gira("corpo", X, -0.26 * prep + 0.17 * vai)
                P.move("raiz", (0, 0.05 * prep - 0.13 * vai, 0.045 * prep - 0.012 * vai))
            extras(P, t, prep, vai, "atacar")
            return P

        def pes_ataque(t):
            r = {}
            for i, p in enumerate(P_):
                n = p.ossos[0][:-2]
                frente = p.dir.y < 0 and not chifre
                a = 0.12 * curva(t, [(0, 0), (0.3, 1), (0.5, 1), (BATE, 0), (1, 0)]) if frente else 0.0
                passo = curva(t, [(0, 0), (0.48, 0), (BATE, 1), (0.8, 1), (0.95, 0), (1, 0)])
                r[n] = Vector((0, -0.05 * passo, a + 0.03 * (pulso(t, 0.54, 0.05) + pulso(t, 0.87, 0.07)) * (i % 2)))
            return r, {}

        def dano(t):
            P = Pose()
            k = curva(t, [(0, 0), (0.16, 1), (0.45, -0.2), (0.7, 0.06), (1, 0)])
            P.move("raiz", (0, 0.05 * k, -0.03 * abs(k)))
            P.gira("corpo", X, -0.13 * k)
            P.gira("corpo", Y, 0.08 * k)
            extras(P, 0.0, 0.45 * max(0, k), 0.0, "dano")
            return P

        def morrer(t):
            # tenta se firmar, tomba de costas, quica e as patas fecham tremendo; com vira pequeno, desaba no lugar
            desaba = vira < 1.0
            P = Pose()
            k = curva(t, [(0, 0), (0.35, 0.25), (0.95, 1), (1, 1)])
            v = curva(t, [(0, 0), (0.18, -0.03), (0.52, 1.05), (0.64, 0.95), (0.76, 1.0), (1, 1)])
            P.gira("raiz", Y, vira * v)
            P.move("raiz", (0, 0, (0.0 if desaba else 0.5) * max(0, v) + (0.0 if desaba else 0.12) * pulso(t, 0.38, 0.22) + 0.02 * pulso(t, 0.64, 0.08)))
            for i, p in enumerate(P_):
                if desaba:  # as patas abrem para os lados e a barriga assenta no chão
                    p.ergue(P, 1.05 * max(0, v) + 0.06 * onda(t, 6, i / len(P_)) * pulso(t, 0.6, 0.35), dobra=0.15 * v)
                    continue
                p.ergue(P, 0.75 * k + 0.16 * onda(t, 6, i / len(P_)) * pulso(t, 0.6, 0.35), dobra=0.75 * k)
            extras(P, t, 0.3 * k, 0.0, "morrer")
            return P

        ma, mc = Marcha(*andar, fases), Marcha(*correr, fases)
        amostrar_fluido(arm, "parado", 130, assenta(parado), True, firme, pes_parado, molas, esq, chao=chao)
        marcha(ma, "andar")
        marcha(mc, "correr")
        amostrar_fluido(arm, "atacar", 36, assenta(atacar), False, firme, pes_ataque, molas, esq, chao={o: min(f, -0.01) for o, f in (chao or {}).items()}, rente=True)
        amostrar_fluido(arm, "dano", 16, assenta(dano), False, firme, None, molas, esq, chao=chao)
        amostrar_fluido(arm, "morrer", 54, assenta(morrer, lambda t: 1 - suave((t - 0.3) / 0.3)), False, None, None, molas, esq)
        guardar_velocidade(nome, ma, mc)
    return fn


# ================================================================ dois pés
def pernas_dois(esq, pele):
    pn = Pernas(esq)
    for l in "de":
        a, b, pe = f"perna_{l}_a", f"perna_{l}_b", f"pe_{l}"
        pn.por(l, [a, b], {a: (X, Y), b: (X,)}, sola=pe)
    pn.calcar(pele)
    y = (pn.pes["d"]["pisa"].y + pn.pes["e"]["pisa"].y) / 2
    pn.meio = {l: Vector((0, y - pn.pes[l]["pisa"].y, 0)) for l in "de"}
    return pn


def anim_dois_fluida(nome, andar, correr, ataque, peso=0.5, curvado=0.06, bal=0.32, passo_golpe=0.08, molas=(), tomba=-1, especiais=None, pedra=False, pisao=0.0, salto=0.0):
    """andar/correr: (quadros, apoio, meio passo, altura do pé); correr None = só anda (os gigantes).
    tomba: -1 cai de costas, 1 de bruços. especiais: {clipe: (quadros, pose)} com os pés no chão.
    pedra: corpo duro (gigantes de pedra e ferro): perna de apoio esticada, tronco num bloco só, sem gingado.
    pisao: altura do pé no clipe "pisar" (o mesmo ciclo do "andar", com cada pé cravado no chão); 0 = não tem.
    salto: quanto o corpo sobe entre um pé e outro no "correr", para corrida de passo largo (apoio menor que meio ciclo)."""
    def fn(arm):
        esq = Esqueleto(arm)
        pn = pernas_dois(esq, Pele(arm, esq))
        mole = 0.25 if pedra else 1.0  # quanto o corpo cede, ginga e torce

        def duro(P, k=0.3):
            """Pedra não amortece: o quadril quase não desce no golpe."""
            if pedra and "quadril" in P and P["quadril"][1] is not None:
                g, d = P["quadril"]
                P["quadril"] = (g, Vector((d.x * k, d.y * 0.7, d.z * k)))
            return P

        def pisada(m, l, t):
            """(desvio do pé, inclinação da sola): pousa o calcanhar, assenta e no fim rola na ponta, com a perna de trás
            alcançando mais sem o quadril descer. A pedra pousa a sola inteira."""
            d, ar, u, k = m.pe(l, t)
            if pedra:
                return d, 0.45 * (suave((k - 0.6) / 0.4) if u is None else 1 - suave(u / 0.7))
            if u is None:
                return d, -0.22 * max(0.0, 1 - k / 0.18) + 0.4 * max(0.0, (k - 0.72) / 0.28)
            return d, 0.4 * (1 - u) - 0.22 * u + 0.25 * ar * (1 - u)

        def altura_do_quadril(m):
            """Altura do quadril em cada quadro para a perna que está no chão ficar esticada (só pedra)."""
            alto = []
            for f in range(m.quadros):
                z = 0.0
                for l in "de":
                    if m.pe(l, f / m.quadros)[2] is None:
                        d, ang = pisada(m, l, f / m.quadros)
                        junta = esq.rep[f"perna_{l}_a"].translation
                        comp = (junta - pn.pes[l]["pisa"]).length
                        longe = junta - (pn.pes[l]["pisa"] + pn.meio[l] + d + pn.rolar(l, ang))
                        z = min(z, math.sqrt(max(0.0, comp ** 2 - longe.x ** 2 - longe.y ** 2)) - longe.z)
                alto.append(z)
            n, j = len(alto), max(2, m.quadros // 14)
            baixo = [min(alto[(i + k) % n] for k in range(-j, j + 1)) for i in range(n)]
            macio = [sum(baixo[(i + k) % n] for k in range(-j, j + 1)) / (2 * j + 1) for i in range(n)]
            # corpo grande quase não sobe e desce: metade da diferença fica no joelho de apoio, que cede de leve
            fundo = min(macio)
            return [fundo + 0.45 * (z - fundo) for z in macio]

        def marcha(m, acao):
            corre = acao == "correr"
            c = 1.5 if corre else 1.0
            alto = altura_do_quadril(m) if pedra else None

            def pose(t):
                P = Pose()
                for l, sg in LADOS:
                    _, ar, u, k = m.pe(l, t)
                    perna(P, l, coxa=(1.0 if acao == "pisar" else 0.35) * ar, joelho=(1.1 if acao == "pisar" else 0.9 if corre else 0.6) * ar + (0.02 if pedra else 0.12), sg=sg)
                    # o braço vai com a perna do outro lado; o cotovelo dobra mais quando vem à frente
                    f = -math.cos(TAU * ((t + m.fases[l]) - m.apoio / 2 + 0.25) - math.pi / 2)
                    braco(P, l, sg, frente=bal * c * f + 0.08, cotovelo=(0.75 if corre else 0.28) + 0.22 * mole * max(0, f), abre=0.1)
                if acao == "pisar":
                    # os braços abrem com o joelho no alto e o tronco cai por cima do pé que crava
                    no_alto = max(m.pe(l, t)[1] for l in "de")
                    for l, sg in LADOS:
                        braco(P, l, sg, abre=0.45 * no_alto, cotovelo=0.5 * no_alto)
                    P.gira("coluna", X, 0.12 - 0.26 * no_alto)
                if corre and salto:
                    # os dois pés no ar no meio de cada passo: aí o corpo está no alto, inclinado para a frente
                    P.move("quadril", (0, 0, salto * onda(t, 2, 0.25 - (m.apoio + 0.5))))
                    P.gira("quadril", X, 0.1 + 0.03 * onda(t, 2, -(m.apoio + 0.5)))
                    P.gira("cabeca", X, -0.08)
                if pedra:
                    # o peso cai de uma perna para a outra; quadril, tronco e cabeça vão juntos, quase sem torcer
                    P.move("quadril", (0.024 * onda(t, 1, 0.02), 0, alto[round(t * m.quadros) % m.quadros]))
                    P.gira("quadril", Y, 0.022 * onda(t, 1, 0.02))
                    P.gira("quadril", Z, 0.05 * onda(t, 1, 0.27))
                    tronco(P, frente=curvado, giro=-0.07 * onda(t, 1, 0.27))
                    return P
                # desce quando os dois pés se afastam e sobe quando uma perna passa embaixo do corpo
                P.move("quadril", ((0.012 + 0.014 * peso) * onda(t, 1, 0.02), 0, -0.03 - 0.008 * peso + (0.014 + 0.004 * peso) * onda(t, 2, -0.12)))
                P.gira("quadril", Y, (0.04 + 0.05 * peso) * onda(t, 1, 0.02))
                P.gira("quadril", Z, 0.1 * c * onda(t, 1, 0.27))
                tronco(P, frente=curvado + (0.2 if corre else 0.0) + 0.03 * onda(t, 2, 0.1), lado=-(0.05 + 0.05 * peso) * onda(t, 1, 0.0),
                       giro=-0.2 * c * onda(t, 1, 0.27), cabeca=-0.03 * onda(t, 2, 0.25))
                P.gira("cabeca", Z, 0.1 * c * onda(t, 1, 0.27))
                return P

            def pes(t):
                r, so = {}, {}
                for l in "de":
                    d, so[l] = pisada(m, l, t)
                    r[l] = d + pn.meio[l]
                return r, so
            amostrar_fluido(arm, acao, m.quadros, pose, True, pn, pes, molas, esq)

        def parado(t):
            P = Pose()
            lado = curva(t, [(0, -1), (0.2, -1), (0.45, 1), (0.72, 1), (1, -1)])
            olha = curva(t, [(0, 0), (0.12, 0), (0.24, 1), (0.42, 1), (0.56, -1), (0.72, -1), (0.86, 0), (1, 0)])
            r = onda(t, 3)
            P.move("quadril", (0.018 * mole * lado, 0, (-0.004 if pedra else -0.014) - 0.005 * mole * r))
            P.gira("quadril", Y, 0.03 * mole * lado)
            tronco(P, frente=curvado + 0.03 * mole * r, lado=-0.05 * mole * lado, giro=0.12 * olha, cabeca=0.04 * mole * onda(t, 3, 0.2))
            P.gira("cabeca", Z, 0.32 * olha)
            P.gira("cabeca", Y, 0.08 * olha)
            for l, sg in LADOS:
                braco(P, l, sg, frente=(0.07 * onda(t, 3, 0.15) + 0.05 * sg * lado) * mole, abre=0.09 + 0.03 * mole * r, cotovelo=0.22 + 0.05 * mole * r)
                P.gira(f"mao_{l}", X, -0.15 * mole * onda(t, 2, 0.3 * sg))
                perna(P, l, joelho=0.1 * mole, coxa=0.05 * mole, sg=sg)
            return P

        def pes_ataque(t):
            # o pé esquerdo dá um passo à frente com o golpe e volta depois
            f = curva(t, [(0, 0), (0.42, 0), (GOLPE + 0.03, 1), (0.8, 1), (0.95, 0), (1, 0)])
            ar = 0.05 * pulso(t, 0.5, 0.09) + 0.03 * pulso(t, 0.88, 0.08)
            return {"e": Vector((0, -passo_golpe * f, ar)), "d": Vector()}, {"e": -0.2 * pulso(t, 0.5, 0.09)}

        def pose_ataque(t):
            P = ataque(t)
            vai = curva(t, [(0, 0), (0.4, 0), (GOLPE + 0.05, 1), (0.8, 0.9), (1, 0)])
            prep = curva(t, [(0, 0), (0.35, 1), (0.48, 1), (GOLPE + 0.04, 0), (1, 0)])
            P.move("quadril", (0, 0.03 * prep - 0.05 * vai, -0.03 * prep - 0.035 * vai))
            return duro(P)

        def dano(t):
            P = Pose()
            k = curva(t, [(0, 0), (0.16, 0.45), (0.5, 0.0), (1, 0)] if pedra else [(0, 0), (0.16, 1), (0.45, -0.2), (0.7, 0.06), (1, 0)])
            tronco(P, frente=-0.32 * k, giro=0.2 * k, cabeca=-0.3 * k)
            P.move("quadril", (0, 0.04 * k, -0.02 * abs(k)))
            for l, sg in LADOS:
                braco(P, l, sg, frente=0.35 * k, abre=0.3 * k, cotovelo=0.5 * max(0, k))
                perna(P, l, joelho=0.1, sg=sg)
            return P

        def morrer(t):
            # joelhos cedem, cai para trás, quica e os braços chegam depois
            P = Pose()
            cede = curva(t, [(0, 0), (0.28, 1), (1, 1)]) * (0.35 if pedra else 1.0)
            # pedra tomba inteira, como uma estátua, e fica onde bate
            cai = curva(t, [(0, 0), (0.2, 0), (0.45, 0.25), (0.66, 1), (1, 1)] if pedra else [(0, 0), (0.22, 0), (0.6, 1.03), (0.7, 0.97), (0.8, 1), (1, 1)])
            for l, sg in LADOS:
                perna(P, l, coxa=0.5 * cede - (0.15 if tomba < 0 else 0.55) * cai, joelho=1.0 * cede - (0.0 if pedra else 0.65 if tomba < 0 else 0.9) * cai, sg=sg)
                braco(P, l, sg, frente=0.6 * cede - 0.35 * cai, abre=0.75 * cai, cotovelo=0.4 * cede - 0.15 * cai)
            tronco(P, frente=0.3 * cede - 0.25 * cai, cabeca=0.3 * pulso(t, 0.35, 0.2) - 0.3 * cai)
            P.move("quadril", (0, 0, -0.15 * cede))
            P.gira("raiz", X, tomba * 1.45 * cai)
            P.move("raiz", (0, -tomba * 0.1 * cai, 0))
            return P

        fases = {"d": 0.0, "e": 0.5}
        ma = Marcha(*andar, fases)
        mc = Marcha(*correr, fases) if correr else None
        amostrar_fluido(arm, "parado", 140, parado, True, pn, None, molas, esq)
        marcha(ma, "andar")
        if pisao:
            marcha(Marcha(ma.quadros, ma.apoio, ma.meio, pisao, fases), "pisar")
        if mc:
            marcha(mc, "correr")
        amostrar_fluido(arm, "atacar", 42, pose_ataque, False, pn, pes_ataque, molas, esq)
        amostrar_fluido(arm, "dano", 18, dano, False, pn, None, molas, esq)
        amostrar_fluido(arm, "morrer", 64, morrer, False, None, None, molas, esq)
        for n, (q, especial) in (especiais or {}).items():
            amostrar_fluido(arm, n, q, lambda t, especial=especial: duro(especial(t), 0.6), False, pn, None, molas, esq)
        guardar_velocidade(nome, ma, mc)
    return fn
