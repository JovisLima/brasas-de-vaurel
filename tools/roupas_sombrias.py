"""Os dez trajes sombrios (scripts/visuais.gd): couro, chapa, capuz e máscara, para qualquer classe.

Usa os panos de costurar_roupas.py e acrescenta o que é duro: chapas, correias, chifres, gemas, frascos. Cada traje é uma
função (as peças) e um item em ROUPAS (as matérias e o que brilha). A pintura sai daqui também: <id>__enfeites.jpg e, nos
que brilham, <id>__brilho.jpg (preto, com a cor da luz onde acende; Equipamento a põe como emissão).
Uso: pelo costurar_roupas.py, como os trajes das classes.
"""
import os

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

import costurar_roupas as C
from costurar_roupas import TRONCO, alisar, de_grade, lamina, normais, perto, pesos_da_pele, tubo
from pintar_conjuntos import RAMPAS, SAIDA, pinceladas, rampa, suave

RAMPAS.update({
    'couro_marrom': [(16, 11, 9), (40, 28, 21), (66, 48, 36), (96, 73, 55), (138, 110, 86)],
    'fivela': [(30, 29, 32), (74, 73, 80), (122, 122, 130), (170, 170, 176), (222, 222, 226)],
    'osso_dourado': [(38, 28, 20), (92, 73, 50), (146, 122, 86), (192, 168, 126), (232, 214, 176)],
    'sangue_escuro': [(20, 6, 9), (56, 16, 21), (94, 28, 33), (134, 46, 48), (178, 84, 78)],
    'preto_azulado': [(8, 9, 14), (20, 22, 31), (35, 38, 52), (56, 60, 78), (92, 98, 118)],
    'vinho_fundo': [(15, 7, 9), (36, 13, 17), (62, 21, 26), (90, 32, 36), (124, 54, 54)],
    'roxo_escuro': [(16, 9, 28), (38, 23, 64), (64, 41, 102), (94, 65, 140), (138, 108, 184)],
    'trapo': [(12, 11, 13), (31, 29, 33), (51, 48, 53), (74, 70, 75), (106, 101, 104)],
    'osso_velho': [(31, 28, 24), (82, 76, 64), (134, 126, 108), (180, 172, 150), (224, 218, 198)],
    'aco_polido': [(20, 21, 27), (54, 57, 68), (94, 98, 112), (142, 146, 160), (206, 209, 218)],
    'pelo': [(28, 23, 21), (68, 58, 52), (108, 95, 86), (150, 136, 124), (196, 184, 172)],
    'ouro_vivo': [(46, 27, 10), (112, 72, 26), (174, 122, 48), (222, 174, 84), (252, 226, 158)],
    'preto_fosco': [(8, 8, 10), (22, 22, 26), (38, 38, 44), (58, 58, 66), (96, 96, 106)],
    'verde_liquido': [(20, 34, 8), (58, 92, 20), (112, 158, 36), (170, 214, 70), (222, 246, 148)],
})
LUZES = {'roxo': (0.62, 0.36, 1.0), 'ciano': (0.30, 0.86, 1.0), 'verde': (0.26, 1.0, 0.52), 'vermelho': (1.0, 0.22, 0.16),
         'limao': (0.72, 1.0, 0.24), 'brasa': (1.0, 0.52, 0.14), 'gelo': (0.66, 0.74, 1.0)}

# Onde cada peça fica na pintura (a mesma arrumação nos dez).
LUGAR = {'saia': (0, 1, 0.0, 0.30), 'manta': (0, 0.5, 0.31, 0.42), 'colete': (0.52, 1, 0.31, 0.42), 'manga': (0, 0.32, 0.43, 0.55), 'blusa': (0.34, 0.66, 0.43, 0.55),
         'placa': (0.68, 1, 0.43, 0.67), 'cabeca': (0, 0.66, 0.56, 0.68), 'lapela': (0, 0.40, 0.69, 0.80), 'mascara': (0.42, 0.66, 0.69, 0.80),
         'peito': (0.68, 1, 0.68, 0.80), 'painel': (0.0, 0.42, 0.81, 0.995), 'tira': (0.44, 0.60, 0.81, 0.995), 'metal': (0.62, 0.68, 0.82, 0.98),
         'couro': (0.70, 0.76, 0.82, 0.98), 'osso': (0.78, 0.83, 0.82, 0.98), 'gema': (0.85, 0.90, 0.82, 0.98), 'folha': (0.92, 0.985, 0.82, 0.89), 'beira': (0.92, 0.985, 0.91, 0.98)}
OMBROS = ('LeftShoulder', 'RightShoulder', 'Neck')


class Armeiro(C.Alfaiate):
    """O alfaiate que também sabe fazer couro grosso, chapa e fivela."""

    # ---------------------------------------------------------- chapa
    def chapa(self, X, W, lugar='placa', esp=0.008, aro=0.003, tom=1.0, nl=5, nc=7, dentro=None, nome_sup='roupa', solido=False):
        """Chapa dura com a forma da grade X [linhas, colunas, 3]: beira em relevo (`aro`) e virada para dentro (`esp`).
        `dentro`: um ponto do lado de dentro, para a face sair virada para fora."""
        W = np.broadcast_to(W, X.shape[:2] + (len(self.c.nomes),))
        N = normais(X, False)
        if dentro is not None and (N * (X - dentro)).sum() < 0:
            X, W = X[:, ::-1], W[:, ::-1]
            N = normais(X, False)
        if solido:
            self.rasas.add(len(self.solidos))
            self.solidos.append((X.reshape(-1, 3), N.reshape(-1, 3)))
        L, K = X.shape[:2]
        k = lambda n: np.concatenate([[0, 0, 0.06], np.linspace(0.085, 0.915, n), [0.94, 1, 1]])  # noqa: E731
        a, b = np.meshgrid(k(nl) * (L - 1), k(nc) * (K - 1), indexing='ij')
        i, j = np.minimum(a.astype(int), L - 2), np.minimum(b.astype(int), K - 2)
        fa, fb = (a - i)[..., None], (b - j)[..., None]
        P, n, w = ((G[i, j] * (1 - fa) + G[i + 1, j] * fa) * (1 - fb) + (G[i, j + 1] * (1 - fa) + G[i + 1, j + 1] * fa) * fb for G in (X, N, W))
        l, c = np.arange(P.shape[0]), np.arange(P.shape[1])
        borda = np.minimum(np.minimum(l, l[::-1])[:, None], np.minimum(c, c[::-1])[None])
        alto = np.where(borda == 0, -esp, np.where(borda <= 2, aro, 0.0))
        p = de_grade('', P + n * alto[..., None], w, False, lugar, grosso=False, nome_sup=nome_sup, u=b / (K - 1), v=a / (L - 1))
        p.tom = (tom * np.where(borda == 0, 0.45, np.where(borda <= 2, 1.12, 0.96))).ravel()
        self.pecas.append(p)
        return P, n, w

    def pano(self, *nomes):
        """Os pontos das peças de pano já feitas."""
        return [self.grades[n][0].reshape(-1, 3) for n in nomes if n in self.grades]

    def volta(self, C_, d, n, ossos, ang, folga, extra=(), longe=0.17, janela=0.025):
        """Arcos em volta de um caminho: em cada linha, o centro C_, o rumo `d` e o lado de cima `n` (ângulo 0). O raio é
        até onde vai o que está vestido ali, mais a `folga` [linhas, colunas]."""
        P = np.concatenate([self.c.P[self.c.de(*ossos)]] + list(extra))
        ang = np.broadcast_to(ang, (len(C_),) + np.shape(ang)[-1:])
        X = np.zeros(ang.shape + (3,))
        for i in range(len(C_)):
            u = d[i] / np.linalg.norm(d[i])
            x = n[i] - u * (n[i] @ u)
            x = x / np.linalg.norm(x)
            z = np.cross(u, x)
            z = z * (np.sign(z[2]) if abs(z[2]) > 0.3 else 1)
            q = P - C_[i]
            ao = q @ u
            q = q - ao[:, None] * u
            m = (np.abs(ao) < janela) & (np.linalg.norm(q, axis=1) < longe)
            rumo = x[None] * np.cos(ang[i])[:, None] + z[None] * np.sin(ang[i])[:, None]
            X[i] = C_[i] + rumo * ((q[m] @ rumo.T).max(0) + np.broadcast_to(folga, ang.shape)[i])[:, None]
        return X

    def frontal(self, linhas, bojo=0.0, folga=0.008, colunas=9, n=8, lugar='peito', ossos=TRONCO + OMBROS, dx=0.0, alisa=2, **k):
        """Chapa na frente do tronco: `linhas` [(altura, meia largura, quanto o meio desce)], de cima para baixo."""
        y, w, b = (np.interp(np.linspace(0, 1, n), np.linspace(0, 1, len(linhas)), [q[e] for q in linhas]) for e in range(3))
        t = np.linspace(-1, 1, colunas)[None]
        x = dx + w[:, None] * t
        Y = y[:, None] - b[:, None] * (1 - np.abs(t))
        z = alisar(self.na_frente(x, Y)[..., None], False, alisa)[..., 0]
        X = np.stack([x, Y, z + folga + bojo * (1 - np.abs(t) ** 1.3)], -1)
        return self.chapa(X, pesos_da_pele(self.c, X, False, ossos, 3), lugar, nl=k.pop('nl', n), nc=k.pop('nc', colunas), dentro=np.array([dx, y.mean(), -0.2]), **k)

    def sobre(self, grade, u, v0, v1, larg, folga=0.012, bojo=0.006, linhas=6, colunas=5, ponta=1.0, lugar='placa', desce=0.0, **k):
        """Chapa pousada numa grade (a aba do quadril, a escama). `u`: o meio; `larg`: meia largura [em cada linha]; `ponta`:
        largura da última linha; `desce`: quanto o meio passa das beiras embaixo."""
        X, N, W = self.grades[grade]
        L, K = X.shape[:2]
        t, s = np.meshgrid(np.linspace(0, 1, linhas), np.linspace(-1, 1, colunas), indexing='ij')
        w = larg * (1 - (1 - ponta) * np.clip((t - 0.55) / 0.45, 0, 1))
        a = np.clip((v0 + (v1 - v0) * t + desce * (1 - np.abs(s)) * t) * (L - 1), 0, L - 1.001)
        b = (u + s * w) * K
        i, j = np.floor(a).astype(int), np.floor(b).astype(int)
        fa, fb = (a - i)[..., None], (b - j)[..., None]
        P, n, q = ((G[i, j % K] * (1 - fa) + G[i + 1, j % K] * fa) * (1 - fb) + (G[i, (j + 1) % K] * (1 - fa) + G[i + 1, (j + 1) % K] * fa) * fb for G in (X, N, W))
        n = alisar(n, False, 4)
        P = alisar(P, False, 2) + n * (folga + bojo * (1 - s ** 2))[..., None]
        return self.chapa(P, q, lugar, dentro=P.mean((0, 1)) - n.mean((0, 1)) * 0.1, nl=linhas, nc=colunas, **k)

    def chifre(self, p, d, comp, raio, curva=(0, 0, 0), w=None, lugar='osso', n=7, voltas=6, nome_sup='roupa', fundo=0.012):
        """Espinho ou chifre: de `p` no rumo `d`, puxado por `curva`, afinando até a ponta."""
        d = np.asarray(d, float) / np.linalg.norm(d)
        t = np.linspace(0, 1, n)[:, None]
        cam = p - d * fundo + d * (comp + fundo) * t + np.asarray(curva) * comp * t ** 2
        self.pecas.append(tubo(cam, raio * (1 - t[:, 0]) ** 0.75 + 0.0008, np.repeat(w[None], n, 0), lugar, voltas, 1.05, nome_sup=nome_sup))
        return cam[-1]

    def gema(self, p, n, w, l=0.014, a=0.022, alto=0.010, aro=True, x=None, nome_sup='roupa'):
        """Losango lapidado, com engaste de metal."""
        n = n / np.linalg.norm(n)
        x = np.cross([0, 1.0, 0], n) if x is None else x - n * (x @ n)
        x /= np.linalg.norm(x)
        y = np.cross(n, x)
        g = 2 * np.pi * np.arange(9) / 8
        r = np.where(np.arange(9) % 2, 0.62, 1.0)
        e = (x * np.cos(g)[:, None] * l + y * np.sin(g)[:, None] * a) * r[:, None]
        W = lambda k: np.repeat(np.repeat(w[None, None], k, 0), 9, 1)  # noqa: E731
        X = np.stack([p + n * alto + e * 0.02, p + n * alto * 0.92 + e * 0.42, p + n * alto * 0.25 + e])
        self.pecas.append(de_grade('', X, W(3), False, 'gema', grosso=False, nome_sup=nome_sup))
        if aro:
            X = np.stack([p + n * alto * 0.30 + e * 0.98, p + n * alto * 0.45 + e * 1.16, p - n * 0.004 + e * 1.42])
            self.pecas.append(de_grade('', X, W(3), False, 'metal', grosso=False, nome_sup=nome_sup))

    # ---------------------------------------------------------- couro
    def correia(self, P, W, larg=0.014, grossa=0.0045, fora=None, fecha=False, lugar='couro', rep=8.0):
        """Tira de couro chata ao longo de P, com as beiras viradas. `larg`: meia largura; `fora`: para onde ela olha."""
        if fecha:
            P, W = np.concatenate([P, P[:1]]), np.concatenate([W, W[:1]])
            fora = np.concatenate([fora, fora[:1]])
        t = np.gradient(P, axis=0)
        if fecha:
            t[0] = t[-1] = P[1] - P[-2]
        t /= np.linalg.norm(t, axis=1, keepdims=True)
        n = fora - t * (fora * t).sum(1, keepdims=True)
        n /= np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-9)
        x = np.cross(n, t)
        X = np.stack([P + x * a * larg + n * b * grossa for a, b in ((1.0, -0.4), (1.0, 0.8), (0.86, 1.05), (-0.86, 1.05), (-1.0, 0.8), (-1.0, -0.4))], 1)
        s = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(P, axis=0), axis=1))])
        v = np.abs((s / 0.16) % 2 - 1)
        p = de_grade('', X, np.repeat(W[:, None], 6, 1), False, lugar, grosso=False, u=np.repeat([[0.0, 0.05, 0.12, 0.88, 0.95, 1.0]], len(P), 0), v=np.repeat(v[:, None], 6, 1))
        p.tom = np.repeat([[0.45, 1.0, 1.08, 1.08, 1.0, 0.45]], len(P), 0).ravel()
        self.pecas.append(p)
        return P, W, n

    def cintos(self, y, larg=0.017, folga=0.006, colunas=44, inclina=0.0, a0=0.0, grossa=0.0045):
        """Correia em volta do tronco, na altura `y`; `inclina`: mais alta no ângulo `a0` (0 = frente)."""
        todos = np.concatenate([self.c.P[self.c.de(*TRONCO, *(OMBROS[:2] if abs(inclina) > 0.1 else ()))]] + self.tronco)
        cz = self.c.J['Spine'][2] + 0.01
        a = 2 * np.pi * np.arange(colunas) / colunas
        yy = y + inclina * np.cos(a - a0)
        r = np.zeros(colunas)
        for i in range(colunas):
            q = todos[np.abs(todos[:, 1] - yy[i]) < 0.03][:, [0, 2]] - [0, cz]
            q = q[np.hypot(*q.T) < 0.30]
            r[i] = (q @ [np.sin(a[i]), np.cos(a[i])]).max() + folga
        r = np.convolve(np.pad(r, 2, 'wrap'), np.ones(5) / 5, 'valid')
        d = np.stack([np.sin(a), a * 0, np.cos(a)], 1)
        P = d * r[:, None] + np.stack([a * 0, yy, a * 0 + cz], 1)
        if abs(inclina) > 0.1:
            P, W = self.encosta(P, folga)
        else:
            W = pesos_da_pele(self.c, P[:, None], False, TRONCO, 0)[:, 0]
        W = (W + np.roll(W, 1, 0) + np.roll(W, -1, 0)) / 3
        return self.correia(P, W, larg, grossa, d, True)

    def fivela(self, c, i, l=0.020, a=0.022, r=0.004):  # noqa: E741
        """Fivela no ponto `i` de uma correia (o que `correia` devolve)."""
        P, W, n = c
        self.aro_quadrado(P[i], n[i], W[i], l, a, r, 0.006, P[(i + 1) % len(P)] - P[i - 1])

    def aro_quadrado(self, p, n, w, l=0.026, a=0.024, r=0.0045, fora=0.010, x=None, voltas=4):
        n = n / np.linalg.norm(n)
        x = np.cross([0, 1.0, 0], n) if x is None else x - n * (x @ n)
        x = x / np.linalg.norm(x)
        y = np.cross(n, x)
        c = p + n * fora
        cam = np.array([c + x * l * u + y * a * v for u, v in ((-1, -0.7), (-1, 0.7), (-0.7, 1), (0.7, 1), (1, 0.7), (1, -0.7), (0.7, -1), (-0.7, -1))])
        self.pecas.append(tubo(cam, r, np.repeat(w[None], 8, 0), 'metal', voltas, 1.08, 0, True))
        self.pecas.append(tubo(np.array([c, c + x * l]), r * 0.8, np.repeat(w[None], 2, 0), 'metal', 3, 1.08))

    @C.presa
    def aro_no_membro(self, lado, de, ate, t, ossos, folga=0.005, larg=0.012, grossa=0.004, w=None, inclina=0.0, n=16, extra=(), lugar='couro', de_lado=0.0):
        """Correia em volta de um braço ou de uma perna, na fração `t`; devolve a correia e o ponto da fivela (na frente)."""
        J = self.c.J
        o, f = J[lado + de], J[lado + ate]
        d = (f - o) / np.linalg.norm(f - o)
        a = 2 * np.pi * np.arange(n) / n
        cima = np.array([0, 0, 1.0])
        P = self.volta(np.array([o + (f - o) * t]), d[None], cima[None], ossos, a, folga, extra)[0]
        P = P + d * (inclina * np.cos(a))[:, None]
        W = pesos_da_pele(self.c, P[:, None], False, ossos, 0)[:, 0] if w is None else np.repeat(w[None], n, 0)
        fora = P - P.mean(0)
        c = self.correia(P, W, larg, grossa, fora, True, lugar)
        return c, int(np.argmax(fora[:, 2] + de_lado * fora[:, 0] * (1 if lado == 'Left' else -1)))

    # ---------------------------------------------------------- ombro, braço, perna
    def ombreira(self, lado, laminas=3, folga=0.014, gola=0.030, abre=0.018, bico=0.022, tamanho=1.0, lugar='placa', dentro=0.0):
        """A cúpula, que vem de perto do pescoço e cobre o ombro, e as lâminas do braço em telhado. Devolve pontos da
        cúpula para prender chifres: função (de 0 perto do pescoço a 1 na ponta, ângulo) -> ponto, normal, peso."""
        J = self.c.J
        s_ = 1.0 if lado == 'Left' else -1.0
        o, f = J[lado + 'Arm'], J[lado + 'ForeArm']
        braco = (f - o) / np.linalg.norm(f - o)
        g1 = np.arctan2(braco[1], braco[0] * s_)
        ossos = (lado + 'Arm', lado + 'Shoulder', 'Spine2')
        panos = self.pano('manga' + lado, 'manta', 'blusa', 'colete')
        # o caminho: entra reto pelo ombro e dobra para o braço
        n = 26
        s = np.linspace(-0.105 + dentro, 0.205, n)
        g = np.interp(s, [-0.10, -0.03, 0.05, 0.12], [0.06, -0.10, g1 * 0.72, g1])
        rumo = np.stack([np.cos(g) * s_, np.sin(g), g * 0], 1)
        cam = np.zeros((n, 3))
        i0 = int(np.argmin(np.abs(s)))
        for i in range(i0 + 1, n):
            cam[i] = cam[i - 1] + rumo[i] * (s[i] - s[i - 1])
        for i in range(i0 - 1, -1, -1):
            cam[i] = cam[i + 1] - rumo[i] * (s[i + 1] - s[i])
        cam = cam + o + [0, -0.012, 0]
        cima = np.stack([-np.sin(g) * s_, np.cos(g), g * 0], 1)
        def faixa(a, b, linhas, meia, fol, bic):  # noqa: E306
            q = np.linspace(a, b, linhas)
            at = lambda G: np.stack([np.interp(q, s, G[:, e]) for e in range(3)], 1)  # noqa: E731
            t = np.linspace(0, 1, 11)
            ang = (t * 2 - 1)[None] * np.linspace(meia[0], meia[1], linhas)[:, None]
            X = self.volta(at(cam), at(rumo), at(cima), ossos, ang, fol(np.linspace(0, 1, linhas))[:, None], panos, 0.19, 0.03)
            k = np.abs(t * 2 - 1)
            empurra = bic * (np.clip(1 - k / 0.5, 0, 1) + 0.5 * np.clip((k - 0.7) / 0.3, 0, 1))
            return alisar(X + at(rumo)[:, None] * (np.linspace(0, 1, linhas)[:, None] ** 2 * empurra[None])[..., None], False, 1), q, at
        osso, ombro = self.osso(lado + 'Arm'), self.osso(lado + 'Shoulder')
        X, q, at = faixa(-0.098 + dentro, 0.075 * tamanho, 8, (1.05, 1.75), lambda t: folga + gola * np.clip(1 - t / 0.22, 0, 1) ** 1.4 + abre * t ** 2 + 0.010 * np.sin(np.pi * t), bico)
        k = np.linspace(0, 1, 8)[:, None, None]
        w = ombro * (0.75 - 0.45 * k) + osso * (0.25 + 0.45 * k)
        meio = o + [0, -0.05, 0]
        P, N, _ = self.chapa(X, w, lugar, nl=6, nc=9, dentro=meio, aro=0.004)
        for i in range(laminas):
            a = 0.055 * tamanho + 0.043 * i * tamanho
            Y, _, _ = faixa(a, a + 0.066 * tamanho, 5, (1.72, 1.72), lambda t: folga - 0.003 * i + 0.010 + abre * 0.75 * t, bico * 0.85)
            self.chapa(Y, osso * 0.85 + ombro * 0.15 if i == 0 else osso, lugar, nl=4, nc=9, dentro=o + braco * a, tom=0.97 - 0.04 * i)
        def ponto(t, a):  # noqa: E306
            i, j = t * (P.shape[0] - 5) + 2, (a * 0.5 + 0.5) * (P.shape[1] - 5) + 2
            i, j = int(round(i)), int(round(j if (N[2, 2, 2] < 0) == (P[2, 2, 2] < P[2, -3, 2]) else j))
            return P[i, j], N[i, j], ombro * (0.75 - 0.45 * t) + osso * (0.25 + 0.45 * t)
        for a in (-0.72, 0.72):
            p, nn, ww = ponto(0.80, a)
            self.botao(p + nn * 0.002, nn, ww, 0.0075)
        return ponto

    @C.presa
    def bracadeira(self, lado, t0=-0.10, t1=0.92, meia=1.30, folga=0.010, abre=0.026, couro=True, fivelas=True, lugar='placa', linhas=8):
        """Couro no antebraço, a chapa por fora, que abre em ponta no cotovelo, e as correias. Devolve a chapa."""
        J = self.c.J
        o, f = J[lado + 'ForeArm'], J[lado + 'Hand']
        s_ = 1.0 if lado == 'Left' else -1.0
        ossos = (lado + 'ForeArm', lado + 'Hand')
        w = self.osso(lado + 'ForeArm')
        panos = self.pano('manga' + lado)
        d = f - o
        fora = np.array([s_, 0.35, 0.25])
        if couro:
            T = np.linspace(0.22, 1.04, 6)
            a = 2 * np.pi * np.arange(14) / 14
            X = self.volta(o + d * T[:, None], np.repeat(d[None], 6, 0), np.repeat(fora[None], 6, 0), ossos, a, 0.005, panos)
            if (normais(X, True) * (X - X.mean(1, keepdims=True))).sum() < 0:
                X = X[:, ::-1]
            self.pecas.append(de_grade('', X, np.broadcast_to(w, X.shape[:2] + (len(w),)), True, 'colete', grosso=False))
        ang = np.linspace(-meia, meia, 11)
        k = np.abs(ang) / meia
        T = np.linspace(0, 1, linhas)
        X = self.volta(o + d * np.maximum(t0 + (t1 - t0) * T, 0.18)[:, None], np.repeat(d[None], linhas, 0), np.repeat(fora[None], linhas, 0), ossos, ang,
                       folga + abre * (1 - T[:, None]) ** 2.2 * (1 - 0.5 * k) + 0.006 * (1 - k), panos)
        corre = (np.minimum(t0 + (t1 - t0) * T - 0.18, 0)[:, None] + (1 - T[:, None]) ** 2 * 0.34 * k ** 1.3 - T[:, None] ** 3 * 0.10 * k ** 2)
        X = X + d * corre[..., None]
        r = self.chapa(X, w, lugar, dentro=o + d * 0.5, esp=0.007, nl=linhas - 1, nc=7, aro=0.004)
        if fivelas:
            for t in (0.40, 0.76):
                c, _ = self.aro_no_membro(lado, 'ForeArm', 'Hand', t, ossos, 0.003, 0.011, 0.0035, w=w, extra=panos + [r[0].reshape(-1, 3)])
                i = int(np.argmin((c[0] - c[0].mean(0)) @ fora))
                self.fivela(c, i, 0.012, 0.014, 0.0028)
        return r

    @C.presa
    def joelheira(self, lado, alto=0.090, baixo=0.110, meia=1.10, folga=0.012, quilha=0.020, lugar='placa', redonda=False):
        """Escudo facetado (ou redondo) no joelho."""
        j = self.c.J[lado + 'Leg']
        ossos = (lado + 'UpLeg', lado + 'Leg')
        w = self.osso(lado + 'UpLeg') * 0.45 + self.osso(lado + 'Leg') * 0.55
        T = np.linspace(0, 1, 7)
        if redonda:
            alto = baixo = 0.072
        larg = np.sqrt(np.clip(1 - (2 * T - 1) ** 2, 0.03, 1)) if redonda else np.interp(T, [0, 0.12, 0.45, 0.70, 1], [0.34, 0.78, 1.0, 0.86, 0.10])
        s = -alto + (alto + baixo) * T
        ang = np.linspace(-meia, meia, 9)[None] * larg[:, None]
        k = np.abs(ang) / meia
        perto_ = np.clip(s, -0.07, 0.07)
        X = self.volta(j + np.stack([s * 0, -perto_, s * 0], 1), np.repeat([[0, -1.0, 0]], 7, 0), np.repeat([[0, 0, 1.0]], 7, 0), ossos, ang,
                       folga + quilha * (1 - k ** (2 if redonda else 1)) * np.sin(np.pi * np.minimum(0.18 + 0.75 * T, 1))[:, None], (), 0.15, 0.03)
        X[..., 1] -= (s - perto_)[:, None]
        return self.chapa(X, w, lugar, nl=6, nc=7, dentro=j, solido=True)

    @C.presa
    def bota(self, lado, topo=0.22, cor='lapela', dobra=0.0, greva=True, correias=2, folga=0.007, lugar='placa', biqueira=False):
        """O cano da bota (o pé é pintado na pele): `topo`: fração da canela onde começa; `dobra`: altura da virada do cano;
        `greva`: chapa na frente; `correias`: quantas; `biqueira`: lâminas de aço no peito do pé."""
        J = self.c.J
        o, f = J[lado + 'Leg'], J[lado + 'Foot']
        d = f - o
        ossos = (lado + 'Leg', lado + 'Foot')
        w = self.osso(lado + 'Leg')
        a = 2 * np.pi * np.arange(16) / 16
        T = np.linspace(topo, 0.96, 6)
        lin = lambda T_: (o + d * T_[:, None], np.repeat(d[None], len(T_), 0), np.repeat([[0, 0, 1.0]], len(T_), 0))  # noqa: E731
        X = self.volta(*lin(T), ossos, a, folga + 0.010 * (1 - (T[:, None] - topo) / (0.96 - topo)) ** 3 * (0.5 + 0.5 * np.cos(a))
                       + 0.016 * np.exp(-((T[:, None] - 0.30) / 0.26) ** 2) * (0.5 - 0.5 * np.cos(a)))  # a batata da perna incha quando o joelho dobra
        if (normais(X, True) * (X - X.mean(1, keepdims=True))).sum() < 0:
            X, a = X[:, ::-1], a[::-1]
        N = normais(X, True)
        self.solidos.append(((X + N * 0.012).reshape(-1, 3), N.reshape(-1, 3)))
        self.desce = 0.05
        self.pecas.append(de_grade('', X, np.broadcast_to(w, X.shape[:2] + (len(w),)), True, cor, grosso=False))
        if dobra:
            m = np.linalg.norm(d)
            t = np.array([0.0, 0.0, 0.5, 1.0])
            fol = np.array([0.012, 0.024, 0.026, 0.034])[:, None] + 0.004 * np.sin(a * 3)[None]
            Y = self.volta(*lin(topo - 0.01 + t * dobra / m), ossos, a, fol)
            self.pecas.append(de_grade('', Y, np.broadcast_to(w, Y.shape[:2] + (len(w),)), True, cor, grosso=True))
            self.solidos.append((Y.reshape(-1, 3), normais(Y, True).reshape(-1, 3)))
        else:
            self.pecas.append(tubo(X[0], 0.0055, np.repeat(w[None], 16, 0), 'beira', 5, 1.05, 0, True))
        por_cima = [X.reshape(-1, 3)]
        if greva:
            T = np.linspace(0, 1, 7)
            larg = np.interp(T, [0, 0.15, 0.4, 1], [0.25, 0.8, 1.0, 0.72])
            ang = np.linspace(-1.15, 1.15, 9)[None] * larg[:, None]
            Y = self.volta(*lin(np.maximum(topo - 0.12 + (1.06 - topo) * T, topo)), ossos, ang, folga + 0.008 + 0.012 * (1 - np.abs(ang) / 1.15))
            Y = Y + d * np.minimum(topo - 0.12 + (1.06 - topo) * T - topo, 0)[:, None, None]
            por_cima.append(self.chapa(Y, w, lugar, dentro=o + d * 0.5, nl=6, nc=7, solido=True)[0].reshape(-1, 3))
        for t in np.linspace(topo + 0.16, 0.86, correias) if correias else ():
            c, i = self.aro_no_membro(lado, 'Leg', 'Foot', t, ossos, 0.003, 0.012, 0.0035, w=w, de_lado=0.8, extra=por_cima)
            self.fivela(c, i, 0.012, 0.014, 0.0028)
        if biqueira:
            p, b = J[lado + 'Foot'], J[lado + 'ToeBase']
            rumo = (b - p) * [1, 0, 1]
            rumo /= np.linalg.norm(rumo)
            pe = (lado + 'Foot', lado + 'ToeBase')
            for i, (s0, s1) in enumerate(((0.155, 0.225), (0.110, 0.172), (0.062, 0.126), (0.018, 0.080))):
                q = np.linspace(s0, s1, 4)
                cc = p * [1, 0, 1] + rumo * q[:, None] + [0, 0.028, 0]
                ang = np.linspace(-1.35, 1.35, 9)
                try:
                    Y = self.volta(cc, np.repeat(rumo[None], 4, 0), np.repeat([[0, 1.0, 0]], 4, 0), pe, ang, 0.006 + 0.0025 * i + 0.004 * np.linspace(0, 1, 4)[:, None], (), 0.16, 0.022)
                except ValueError:
                    continue
                self.chapa(Y, self.osso(lado + 'ToeBase') if s0 > 0.13 else self.osso(lado + 'Foot'), lugar, dentro=cc.mean(0), nl=3, nc=7, esp=0.005, tom=0.95)

    # ---------------------------------------------------------- rosto e peito
    def mascara(self, topo=1.722, lado=1.728, funda=-0.012, baixo=1.500, meia=1.62, folga=0.007, colunas=26, linhas=14, inteira=False, beira=True):
        """Pano justo do nariz ao pescoço. `topo`: a altura no nariz; `funda`: quanto a beira desce na maçã do rosto;
        `inteira`: cobre o rosto todo, da testa ao queixo."""
        c = self.c
        if inteira:
            topo, lado, funda, linhas, meia, beira = 1.835, 1.800, 0.0, 20, 1.22, False
            folga = min(folga, 0.006)
        topo, lado, baixo, funda = c.alt(topo), c.alt(lado), c.alt(baixo), funda * C.CABECA
        m = c.de('Head', 'HeadTop_End', 'Neck')
        P = c.P[m] - [0, 0, c.J['Head'][2] + 0.03]
        raio, giro = np.hypot(P[:, 0], P[:, 2]), np.arctan2(P[:, 0], P[:, 2])
        ang = np.linspace(-meia, meia, colunas)
        k = np.abs(ang) / meia
        cima = topo + funda * np.sin(np.pi * np.clip(k / 0.62, 0, 1)) + (lado - topo) * k
        X = np.zeros((linhas, colunas, 3))
        for i, t in enumerate(np.linspace(0, 1, linhas)):
            for j, a in enumerate(ang):
                y = cima[j] + (baixo - cima[j]) * t
                q = (np.abs(P[:, 1] - y) < 0.016) & (np.abs(giro - a) < 0.16)
                X[i, j] = [a, y, raio[q].max() if q.any() else np.nan]
        r = X[..., 2]
        for i in range(linhas):
            ok = ~np.isnan(r[i])
            r[i] = np.interp(ang, ang[ok], r[i][ok]) if ok.any() else r[i - 1]  # abaixo da pele do pescoço
        r = np.maximum(r, alisar(r[..., None], False, 3)[..., 0]) + folga  # estica por cima dos vãos do rosto
        r = alisar(r[..., None], False, 2)[..., 0] + 0.002
        X = np.stack([np.sin(ang) * r, X[..., 1], c.J['Head'][2] + 0.03 + np.cos(ang) * r], -1)
        W = pesos_da_pele(c, X, False, ('Head', 'HeadTop_End', 'Neck'), 3)
        self._guarda('mascara', X, W, False, 'mascara', solido=False, grosso=False, nome_sup='elmo', escuro=0.85)
        if beira:
            self.pecas.append(tubo(X[0], 0.0035, W[0], 'beira', 4, 1.0, nome_sup='elmo'))
        return X

    def olhos(self, y=1.742, x=0.036, l=0.021, a=0.0075, sobe=0.007, folga=0.004, lugar='gema'):
        """Dois talhos de luz no lugar dos olhos."""
        y, x, l, a, sobe = self.c.alt(y), x * C.CABECA, l * C.CABECA, a * C.CABECA, sobe * C.CABECA
        w = self.osso('Head')
        P = np.concatenate([self.c.P[self.c.de('Head', 'HeadTop_End')]] + (self.pano('mascara')))
        P = P[P[:, 2] > 0]
        for s in (-1, 1):
            t, k = np.meshgrid(np.linspace(-1, 1, 7), np.linspace(1, -1, 3))
            X = np.stack([s * (x + t * l), y + sobe * t + k * a * np.sqrt(np.clip(1 - t ** 2, 0, 1)) * (1 - 0.25 * t), 0 * t], -1)
            for i in np.ndindex(7, 3):
                q = X[i[1], i[0]]
                q[2] = P[np.hypot(P[:, 0] - q[0], P[:, 1] - q[1]) < 0.010][:, 2].max(initial=0.1)
            X[..., 2] = X[..., 2].max(0) + folga
            self.pecas.append(de_grade('', X if s > 0 else X[:, ::-1], np.broadcast_to(w, (3, 7, len(w))), False, lugar, grosso=False, nome_sup='elmo', escuro=0.98))

    def na_frente(self, x, y, perto_=0.030):
        """A profundidade do que já está vestido na frente do corpo, em (x, y)."""
        P = np.concatenate([self.c.P[self.c.de(*TRONCO, *OMBROS)]] + self.tronco)
        P = P[P[:, 2] > -0.02]
        fora = np.full(x.shape, np.nan)
        for i in np.ndindex(x.shape):
            m = (np.abs(P[:, 0] - x[i]) < perto_) & (np.abs(P[:, 1] - y[i]) < perto_)
            if m.any():
                fora[i] = P[m, 2].max()
        return np.where(np.isnan(fora), np.nanmin(fora), fora)

    def lapela(self, contorno, linhas=10, colunas=5, folga=0.010):
        """As dobras da frente do casaco. `contorno`: [(altura, x de dentro, x de fora)] de cima para baixo."""
        y, a, b = (np.interp(np.linspace(0, 1, linhas), np.linspace(0, 1, len(contorno)), [q[k] for q in contorno]) for k in range(3))
        t = np.linspace(0, 1, colunas)[None]
        Y = np.repeat(y[:, None], colunas, 1)
        for l in (-1, 1):  # noqa: E741
            x = l * (a[:, None] * (1 - t) + b[:, None] * t)
            z = alisar(self.na_frente(x, Y)[..., None], False, 2)[..., 0]
            X = np.stack([x, Y, z + folga + 0.007 * t], -1)
            self.chapa(X, pesos_da_pele(self.c, X, False, TRONCO + OMBROS, 3), 'lapela', 0.006, 0.0015, nl=linhas, nc=colunas, dentro=np.array([0, 1.3, -0.2]))

    def presilhas(self, alturas, lu=0.040, lv=0.040):
        """Correias curtas com fivela, atravessadas na frente da blusa."""
        for v in alturas:
            p, n, w = self.aplique('blusa', 0.0, v, lu, lv, 0.007, 'couro', 2, 5)
            self.aro_quadrado(p, n, w, 0.015, 0.015, 0.003, 0.002)

    def costelas(self, y0, y1, quantas=5, larg=0.105, raio=0.0085, lugar='osso', espinha=True):
        """Costelas por cima do peito: do esterno para os lados, caindo."""
        for i in range(quantas):
            y = y0 + (y1 - y0) * i / (quantas - 1)
            l = larg * (1 - 0.10 * i)  # noqa: E741
            t = np.linspace(0, 1, 8)
            for s in (-1, 1):
                x = s * (0.006 + l * t)
                yy = y + 0.014 * np.sin(np.pi * t * 0.8) - 0.050 * t ** 2.2
                z = self.na_frente(x[None], yy[None], 0.022)[0] + raio * 0.7
                X = np.stack([x, yy, z], 1)
                W = pesos_da_pele(self.c, X[:, None], False, TRONCO + OMBROS, 0)[:, 0]
                self.pecas.append(tubo(X, raio * (1 - 0.75 * t ** 2), W, lugar, 5, 1.05))
        if espinha:
            y = np.linspace(y0 + 0.030, y1 - 0.040, 8)
            z = self.na_frente((y * 0)[None], y[None], 0.022)[0] + raio * 0.8
            X = np.stack([y * 0, y, z], 1)
            W = pesos_da_pele(self.c, X[:, None], False, TRONCO + OMBROS, 0)[:, 0]
            self.pecas.append(tubo(X, raio * 1.25 * (1 - 0.6 * np.linspace(0, 1, 8) ** 3), W, lugar, 6, 1.05, 0.30))

    def adaga(self, p, rumo, w, comp=0.26, larg=0.017, n=None):
        """Punhal na bainha: a boca em `p`, a lâmina no `rumo`; `n`: para onde a face olha."""
        d = rumo / np.linalg.norm(rumo)
        n = self.fora(p[None])[0] if n is None else n
        n = n - d * (n @ d)
        n = n / np.linalg.norm(n)
        x = np.cross(d, n)
        cam = p + d * np.linspace(0, comp, 6)[:, None]
        if 'saia' in self.grades:  # a bainha inteira sai do pano
            X, N, _ = self.grades['saia']
            i = perto(cam, X.reshape(-1, 3))
            cam = cam + n * max(0, (0.014 - ((cam - X.reshape(-1, 3)[i]) * N.reshape(-1, 3)[i]).sum(1)).max())
        W = np.repeat(w[None], 6, 0)
        f = larg * 2 * np.array([1, 1, 0.95, 0.88, 0.70, 0.10])
        self.pecas.append(lamina(cam + n * 0.008, f, x, W, 'couro', 0.12, 4, 0.9))
        self.pecas.append(lamina(cam - n * 0.002, f, -x, W, 'couro', 0.12, 4, 0.6))
        for t in (0.02, 0.45):
            q = cam[0] + d * comp * t + n * 0.003
            self.pecas.append(tubo(np.array([q - x * larg * 1.05, q + x * larg * 1.05]), 0.007, W[:2], 'metal', 5, 1.0, raio2=0.010))
        g = cam[0] - d * 0.012 + n * 0.003
        self.pecas.append(tubo(np.array([g - x * 0.036 - d * 0.008, g, g + x * 0.036 - d * 0.008]), [0.004, 0.008, 0.004], W[:3], 'metal', 5, 1.05))
        self.pecas.append(tubo(g - d * np.linspace(0.004, 0.090, 4)[:, None], [0.0085, 0.0095, 0.009, 0.008], W[:4], 'couro', 6, 1.05, 0.10))
        self.pecas.append(tubo(g - d * np.array([[0.086], [0.098], [0.112]]), [0.007, 0.013, 0.004], W[:3], 'metal', 6, 1.08))

    def frasco(self, p, w, alto=0.075, raio=0.026, d=(0, 1.0, 0), nome_sup='roupa', redondo=True):
        """Vidro com líquido aceso, gargalo de metal e rolha; `p`: o fundo."""
        d = np.asarray(d, float) / np.linalg.norm(d)
        k = ([0.0, 0.06, 0.25, 0.48, 0.66, 0.76], [0.25, 0.70, 1.0, 0.92, 0.50, 0.34]) if redondo else ([0.0, 0.03, 0.10, 0.62, 0.74, 0.78], [0.6, 0.92, 1.0, 1.0, 0.72, 0.5])
        W = np.repeat(w[None], 6, 0)
        self.pecas.append(tubo(p + d * alto * np.array(k[0])[:, None], raio * np.array(k[1]), W, 'gema', 8, 0.62, nome_sup=nome_sup))
        self.pecas.append(tubo(p + d * alto * np.array([[0.70], [0.74], [0.84], [0.86]]), raio * np.array([0.3, 0.60, 0.52, 0.2]), W[:4], 'metal', 7, 1.0, nome_sup=nome_sup))
        self.pecas.append(tubo(p + d * alto * np.array([[0.84], [1.0], [1.01]]), raio * np.array([0.38, 0.34, 0.05]), W[:3], 'couro', 6, 1.1, nome_sup=nome_sup))

    def aljava(self, boca=(-0.150, 1.555), fundo=(0.045, 1.115), raio=0.050, flechas=8, lugar='couro'):
        """Aljava atravessada nas costas, com as flechas para fora."""
        w = self.osso('Spine2')
        p = [np.array([x, y, self.nas_costas(x, y) - raio * 0.80]) for x, y in ((q[0], self.c.alt(q[1])) for q in (fundo, boca))]
        p[0][2] = p[1][2] = min(p[0][2], p[1][2])
        d = (p[1] - p[0]) / np.linalg.norm(p[1] - p[0])
        t = np.linspace(0, 1, 5)[:, None]
        self.pecas.append(tubo(p[0] + (p[1] - p[0]) * t, raio * np.array([0.70, 0.84, 0.90, 0.96, 1.0]), np.repeat(w[None], 5, 0), lugar, 10, 1.0))
        for q in (0.10, 0.62, 0.99):
            c = p[0] + (p[1] - p[0]) * q
            self.pecas.append(tubo(np.array([c - d * 0.012, c, c + d * 0.012]), raio * (0.80 + 0.24 * q) * np.array([0.98, 1.05, 0.98]), np.repeat(w[None], 3, 0), 'metal' if q > 0.9 else lugar, 10, 0.8))
        rng = np.random.default_rng(5)
        x = np.cross(d, [0, 0, 1.0])
        for i in range(flechas):
            a = 2 * np.pi * i / flechas
            o = p[1] + (x * np.cos(a) + np.array([0, 0, 1.0]) * np.sin(a)) * raio * 0.55
            r = d + (x * np.cos(a) + np.array([0, 0, 1.0]) * np.sin(a)) * 0.10
            c = rng.uniform(0.10, 0.15)
            self.pecas.append(tubo(np.array([o - r * 0.03, o + r * c]), 0.0032, np.repeat(w[None], 2, 0), 'couro', 3, 0.9))
            for g in (0.0, np.pi / 2):
                self.pecas.append(lamina(o + r * np.array([[c - 0.062], [c - 0.045], [c + 0.004], [c + 0.010]]), np.array([0.008, 0.030, 0.026, 0.004]), x * np.cos(g + a) + np.array([0, 0, 1.0]) * np.sin(g + a), np.repeat(w[None], 4, 0), 'folha', 0.0, 2, 1.0))

    def disco(self, p, n, w, r=0.030):
        """Botão grande de metal (o broche que prende a pele, a tampa da joelheira)."""
        n = n / np.linalg.norm(n)
        self.pecas.append(tubo(p + n * np.array([[-0.004], [0.006], [0.010], [0.0105]]), r * np.array([1.0, 1.0, 0.66, 0.60]), np.repeat(w[None], 4, 0), 'metal', 10, 1.05))
        self.pecas.append(tubo(p + n * np.array([[0.008], [0.016], [0.018]]), r * np.array([0.46, 0.34, 0.03]), np.repeat(w[None], 3, 0), 'metal', 8, 1.15))

    def tacetas(self, us, larg=0.055, v0=0.02, desce=0.34, fileiras=3, lugar='placa'):
        """Abas de aço no quadril, em telhado, pousadas na saia."""
        for u in us:
            for i in range(fileiras):
                a = v0 + (desce - v0) * i / fileiras
                self.sobre('saia', u, a, a + (desce - v0) / fileiras * 1.35, larg * (1 + 0.10 * i), 0.030 - 0.007 * i, 0.010, 4, 5, 0.55 if i == fileiras - 1 else 1.0, lugar, desce=0.03)

    def nas_costas(self, x, y):
        P = np.concatenate([self.c.P[self.c.de(*TRONCO, *OMBROS)]] + self.tronco)
        m = (np.abs(P[:, 0] - x) < 0.03) & (np.abs(P[:, 1] - y) < 0.03)
        return P[m, 2].min()

    def pelos(self, a0=0.55, linhas=3, quantas=22, comp=0.075, larg=0.030, y=None, raio=0.052):
        """Gola de pelo em volta do pescoço, aberta na frente: tufos deitados para fora."""
        c = self.c
        rng = np.random.default_rng(8)
        y = y or c.J['Neck'][1] + 0.015
        aro = C.anel(c, y, ('Neck', 'Head'), 256, raio, 0.03)
        for l in range(linhas):  # noqa: E741
            for k in range(quantas):
                a = a0 + (2 * np.pi - 2 * a0) * (k + 0.5 * (l % 2) + rng.uniform(-0.2, 0.2)) / quantas
                d = np.array([np.sin(a), 0, np.cos(a)])
                p = aro[int(a / (2 * np.pi) * 256) % 256] + d * (0.028 * l) + [0, 0.012 - 0.018 * l, 0]
                t = np.linspace(0, 1, 4)[:, None]
                q = comp * rng.uniform(0.8, 1.2)
                cam = p + (d * (0.55 + 0.25 * l) + [0, 0.75 - 0.35 * l, 0] + np.cross(d, [0, 1.0, 0]) * rng.uniform(-0.3, 0.3)) * q * t + np.array([0, -1.0, 0]) * q * 0.55 * t ** 2
                cam, W = self.encosta(cam, 0.006 + 0.010 * (linhas - l))
                self.pecas.append(lamina(cam, larg * np.array([0.8, 1.0, 0.7, 0.05]), np.cross(d, [0, 1.0, 0]), W, 'folha', 0.25, 3, 0.85 + 0.12 * l))


# ------------------------------------------------------------------ o casaco, que quase todos usam
def farrapos(n, semente, base=0.955, rasgos=13, fundo=(0.08, 0.24)):
    """Quanto do pano sobra em cada coluna: a barra ondulada, com rasgões aqui e ali e as beiras da frente inteiras."""
    rng = np.random.default_rng(semente)
    j = np.arange(n)
    r = base + 0.030 * np.sin(j * 0.23 + 1) - 0.035 * rng.random(n)
    for q in rng.choice(np.arange(min(5, n // 4), n - min(5, n // 4)), rasgos, replace=False):
        r[q] -= rng.uniform(*fundo)
        r[q + rng.choice([-1, 1])] -= rng.uniform(0.02, 0.10)
    r[:3], r[-3:] = [1.0, 0.985, 0.96], [0.96, 0.985, 1.0]
    return np.clip(r, 0.3, 1)


def corpo_do_casaco(al, barra=0.19, roda=2.05, rasgo=None, abre=0.88, manga=(0.42, 0.33), pala=0.205, abas=True, colete=True, botas=None, joelhos=None, coxas=(0.36, 0.56), colunas=84):
    """Mangas, blusa, abas, saia do casaco, colete e pala; antes dele, as pernas, para o pano cair por fora delas."""
    J = al.c.J
    cint = J['Spine'][1] + 0.005
    for lado in ('Left', 'Right'):
        al.bota(lado, **(botas or {}))
        if joelhos is not None:
            al.joelheira(lado, **joelhos)
        for t in coxas:
            c, i = al.aro_no_membro(lado, 'UpLeg', 'Leg', t, (lado + 'UpLeg',), 0.005, 0.013, inclina=0.010)
            al.solidos.append((c[0], c[2]))
            al.fivela(c, i, 0.014, 0.016, 0.003)
    if manga:
        al.mangas(0.10, 0.80, manga[0], manga[1], curva=1.0, colunas=16, linhas=12)
    al.blusa(J['Spine2'][1] - 0.02, cint + 0.004, sobra=1.03, roda=1.04, colunas=40, linhas=8)
    if abas:
        for l in (-1, 1):  # noqa: E741
            al.painel(cint + 0.01, cint - 0.22, 0.100, 0.118, colunas=5, linhas=9, nome='aba%d' % l, dx=l * 0.058, ponta=0.26)
    al.saia(cint, barra, roda, 1.06, colunas=colunas, linhas=16, folga=0.020, abre=abre, rasgo=rasgo)
    if colete:
        al.colete(0.46, esp=0.012)
    if pala:
        al.manta(lambda a: pala + 0.03 * np.cos(a) ** 2, 1.62, linhas=8, abre=0.40, colunas=44, folga=0.014)
    return cint


def cabeca(al, mascara=None, capuz=None, cachecol=True, olhos=False):
    if cachecol:
        al.cachecol(0.025, 0.036, y=al.c.J['Neck'][1] + 0.036, voltas=2, lugar='cabeca' if (mascara or {}).get('inteira') else 'mascara', folga=0.012)
    al.mascara(**(mascara or {}))
    al.capuz(**dict(dict(fundo=0.050, bico=0.055, larga=0.030, base=0.030, rosto=(0.108, 1.705, 0.146), rolo=0.007, colunas=34, linhas=22, testa=True), **(capuz or {})))
    if olhos:
        al.olhos()


def lapela_longa(al, cint, larga=1.0):
    y1 = al.c.J['Neck'][1]
    al.lapela([(y1 - 0.020, 0.050, 0.050 + 0.110 * larga), (y1 - 0.075, 0.054, 0.054 + 0.120 * larga), (y1 - 0.130, 0.058, 0.058 + 0.100 * larga), (y1 - 0.200, 0.062, 0.062 + 0.056 * larga), (cint + 0.09, 0.066, 0.078)])


def cintura(al, cint, bolsos=(0.10, 0.90), cruzados=True):
    c = al.cintos(cint + 0.006, 0.026, 0.007, grossa=0.006)
    al.fivela(c, 0, 0.036, 0.034, 0.006)
    if cruzados:
        for a0, amp, dy in ((1.35, 0.050, -0.050), (-1.35, 0.044, -0.058)):
            c = al.cintos(cint + dy, 0.015, 0.008, inclina=amp, a0=a0)
            al.fivela(c, 3 if a0 > 0 else 41, 0.017, 0.019, 0.0035)
    for u in bolsos:
        al.bolso('saia', u, 0.10, 0.030, 0.070, 0.030)


# ------------------------------------------------------------------ os dez
def assassino(al):
    """Casaco de couro com a barra em farrapos, chapas gravadas, correias e duas adagas na cintura."""
    cint = corpo_do_casaco(al, rasgo=farrapos(84, 11), botas=dict(dobra=0.05, correias=2), joelhos={})
    al.presilhas((0.12, 0.38, 0.64, 0.90))
    lapela_longa(al, cint)
    bandoleira(al, -1)
    cintura(al, cint, (0.90,))
    adagas(al)
    for lado in ('Left', 'Right'):
        al.bracadeira(lado)
    al.ombreira('Left', 3, tamanho=1.08)
    al.ombreira('Right', 2, gola=0.018, bico=0.016)
    al.gola(0.090, 0.040, 1.15, folga=0.058, bico=0.010, lugar='colete', colunas=24)
    cabeca(al)


def bandoleira(al, lado, y=1.245, larg=0.021):
    """Correia atravessada no peito; `lado` -1: sobe para o ombro direito."""
    c = al.cintos(al.c.alt(y), larg, 0.008, 48, 0.215, 0.85 * lado)
    al.fivela(c, 3 if lado < 0 else 45, larg + 0.001, larg * 1.25, 0.0045)
    return c


def adagas(al, us=(0.165, 0.215), comp=0.30):
    Xs, Ns, Ws = al.grades['saia']
    n = Xs.shape[1]
    for k, u in enumerate(us):
        j = int(u * n)
        al.adaga(Xs[1, j] + Ns[1, j] * (0.030 + 0.012 * k), np.array([0.10 - 0.04 * k, -1.0, 0.30 - 0.14 * k]), Ws[5, j], comp + 0.03 * k, 0.020, n=Ns[1, j])


def cacador_noturno(al):
    """Couro marrom sobre pano escuro: aljava cheia, duas bandoleiras, bolsas no cinto e botas de cano dobrado."""
    cint = corpo_do_casaco(al, barra=0.24, rasgo=farrapos(84, 21, 0.985, 4, (0.02, 0.06)), botas=dict(topo=0.26, cor='painel', dobra=0.080, greva=False, correias=3), joelhos=dict(quilha=0.012))
    al.presilhas((0.38, 0.64, 0.90), 0.034, 0.034)
    for k in (-1, 1):
        c = bandoleira(al, k, 1.225, 0.023)
        if k < 0:
            for i in (1, 45, 42):  # bolsinhas na correia
                al.correia(np.array([c[0][i] + [0, 0.028, 0], c[0][i] - [0, 0.030, 0]]) + c[2][i] * 0.012, np.repeat(c[1][i][None], 2, 0), 0.020, 0.013, np.repeat(c[2][i][None], 2, 0))
    cintura(al, cint, (0.86, 0.92, 0.10))
    for lado in ('Left', 'Right'):
        al.bracadeira(lado, abre=0.012)
        al.ombreira(lado, 2, folga=0.010, gola=0.014, abre=0.012, bico=0.012)
    al.aljava()
    cabeca(al, dict(inteira=True), dict(fundo=0.060), olhos=True)


def algoz(al):
    """Preto e vermelho: gola alta, costelas de osso dourado no peito, faixa rasgada e chifres nos ombros."""
    J = al.c.J
    cint = corpo_do_casaco(al, rasgo=farrapos(84, 31), botas=dict(cor='manga', correias=1, biqueira=True), joelhos=dict(quilha=0.028, alto=0.105, baixo=0.13), abas=False)
    al.painel(cint + 0.01, cint - 0.50, 0.17, 0.15, colunas=9, linhas=14, nome='faixa', rasgo=farrapos(9, 5, 0.88, 3, (0.10, 0.28)), lugar='painel')
    al.costelas(J['Neck'][1] - 0.085, al.c.alt(1.175), 5, 0.105)
    for y in al.c.alt((1.150, 1.105, 1.065)):  # escamas na barriga
        al.frontal([(y, 0.070, 0.022), (y - 0.052, 0.050, 0.030)], 0.006, 0.006, 5, 3, 'tira')
    lapela_longa(al, cint, 0.95)
    cintura(al, cint, (0.88,))
    adagas(al, (0.185,), 0.32)
    for lado in ('Left', 'Right'):
        s = 1.0 if lado == 'Left' else -1.0
        X, N, W = al.bracadeira(lado, abre=0.040)
        for i, c in ((3, 0.050), (5, 0.036)):
            al.chifre(X[i, 5], np.array([s, 0.9, -0.15]), c, 0.011, (0, 0.5, 0), W[i, 5], 'placa', 5, 5)
        f = al.ombreira(lado, 3, tamanho=1.05, bico=0.030)
        for t, a, c in ((0.42, -0.25, 0.105), (0.72, 0.30, 0.080), (0.80, -0.62, 0.060)):
            p, n, w = f(t, a)
            al.chifre(p, n + [s * 0.5, 0.25, 0], c, 0.017, (-s * 0.35, 0.45, 0), w)
    al.gola(0.125, 0.075, 0.95, folga=0.058, bico=0.020, lugar='lapela', colunas=24)
    cabeca(al)


def tecno(al):
    """Couro negro com runas e veios acesos, lapela roxa, máscara de placa e chapas nas pernas."""
    J = al.c.J
    cint = corpo_do_casaco(al, barra=0.22, botas=dict(cor='manga', topo=0.16, correias=0, biqueira=True), joelhos=dict(quilha=0.026, meia=1.2), abas=False, pala=0.19)
    al.frontal([(J['Neck'][1] - 0.065, 0.080, 0.0), (al.c.alt(1.30), 0.112, 0.0), (al.c.alt(1.215), 0.092, 0.040)], 0.016, 0.010, 9, 7)
    x, y = np.array([0.0]), al.c.alt([1.335])
    p = np.array([0, y[0], al.na_frente(x, y)[0] + 0.022])
    al.gema(p, np.array([0, 0.1, 1.0]), al.osso('Spine2'), 0.022, 0.042, 0.012)
    lapela_longa(al, cint, 1.05)
    c = al.cintos(cint + 0.006, 0.026, 0.008, grossa=0.007)
    al.fivela(c, 0, 0.034, 0.030, 0.006)
    for u in (0.87, 0.925):
        al.bolso('saia', u, 0.085, 0.024, 0.060, 0.030)
    for lado in ('Left', 'Right'):
        s = 1.0 if lado == 'Left' else -1.0
        X, N, W = al.bracadeira(lado, abre=0.030, meia=1.2)
        al.gema(X[3, 5] + N[3, 5] * 0.004, N[3, 5], W[3, 5], 0.014, 0.034, 0.008)
        f = al.ombreira(lado, 2, folga=0.018, gola=0.016, abre=0.010, bico=0.008)
        p, n, w = f(0.62, -0.05)
        al.disco(p, n + [s * 0.3, 0, 0], w, 0.026)
        j = J[lado + 'Leg']
        al.gema(np.array([j[0], j[1] - 0.045, al_frente_da_perna(al, lado, j[1] - 0.045) + 0.036]), np.array([0, -0.1, 1.0]), al.osso(lado + 'Leg'), 0.010, 0.020, 0.008, False)
    al.gola(0.120, 0.055, 0.85, folga=0.066, bico=0.025, lugar='lapela', colunas=24)
    cabeca(al, dict(inteira=True, folga=0.011), olhos=False)
    al.olhos(l=0.025, a=0.010, lugar='osso')


def al_frente_da_perna(al, lado, y):
    P = al.c.P[al.c.de(lado + 'UpLeg', lado + 'Leg')]
    return P[np.abs(P[:, 1] - y) < 0.02][:, 2].max()


def ceifador(al):
    """A morte de capuz: caveira de olhos acesos, costelas que brilham, osso com espinhos e o pano todo em tiras."""
    J = al.c.J
    cint = corpo_do_casaco(al, barra=0.20, roda=2.25, rasgo=farrapos(84, 51, 0.86, 26, (0.10, 0.36)), botas=dict(correias=0, biqueira=True), joelhos=dict(quilha=0.030, alto=0.11, baixo=0.14), abas=False, colete=False, pala=0, coxas=(0.42,))
    al.costelas(J['Neck'][1] - 0.110, al.c.alt(1.165), 5, 0.100, 0.0085, 'gema')
    c = al.cintos(cint + 0.006, 0.026, 0.008, grossa=0.006)
    al.frontal([(cint + 0.060, 0.030, 0.0), (cint + 0.010, 0.085, 0.0), (cint - 0.065, 0.012, 0.030)], 0.022, 0.014, 9, 7, 'placa')
    al.tacetas((0.17, 0.83), 0.050, 0.03, 0.36)
    rng = np.random.default_rng(6)
    corte = rng.uniform(0.58, 1.0, 45)
    al.manta(lambda a: 0.42 - 0.12 * np.cos(a) ** 2, 2.0, linhas=10, abre=0.25, colunas=44, folga=0.016, recorte=lambda a: corte[int(a / (2 * np.pi) * 44) % 45])
    for lado in ('Left', 'Right'):
        s = 1.0 if lado == 'Left' else -1.0
        X, N, W = al.bracadeira(lado, abre=0.036, couro=True, fivelas=False)
        for i, c in ((2, 0.050), (4, 0.040), (6, 0.028)):
            al.chifre(X[i, 5], np.array([s, 0.9, -0.1]), c, 0.011, (0, 0.5, 0), W[i, 5], 'placa', 5, 5)
        f = al.ombreira(lado, 1, folga=0.026, gola=0.012, bico=0.030)
        for t, a, c in ((0.30, 0.10, 0.090), (0.52, -0.30, 0.115), (0.60, 0.42, 0.095), (0.80, 0.05, 0.110), (0.84, -0.66, 0.070)):
            p, n, w = f(t, a)
            al.chifre(p, n + [s * 0.45, 0.2, 0], c, 0.016, (0, 0.4, 0), w, 'placa')
    al.cachecol(0.036, 0.055, y=J['Neck'][1] + 0.022, voltas=2, lugar='manta', folga=0.020)
    cabeca(al, dict(inteira=True, folga=0.009), dict(fundo=0.066), cachecol=False)
    al.olhos(l=0.024, a=0.0125)


def cavaleiro(al):
    """Aço polido por cima do casaco gasto: couraça, ombros de quatro lâminas, gola de pele, malha e abas no quadril."""
    J = al.c.J
    cint = corpo_do_casaco(al, rasgo=farrapos(84, 61), botas=dict(cor='manga', topo=0.14, correias=0, biqueira=True), joelhos=dict(quilha=0.026, alto=0.10, baixo=0.12, meia=1.25), abas=False, pala=0.20)
    al.painel(cint + 0.01, cint - 0.30, 0.150, 0.150, colunas=7, linhas=10, nome='malha', lugar='tira', ponta=0.35)
    al.painel(cint + 0.01, cint - 0.46, 0.130, 0.120, colunas=9, linhas=12, nome='trapo', rasgo=farrapos(9, 8, 0.85, 3, (0.08, 0.25)))
    al.frontal([(al.c.alt(1.215), 0.128, 0.0), (al.c.alt(1.120), 0.118, 0.0), (cint + 0.030, 0.108, 0.020)], 0.018, 0.012, 9, 7)
    al.frontal([(J['Neck'][1] - 0.050, 0.070, -0.030), (al.c.alt(1.345), 0.150, 0.0), (al.c.alt(1.250), 0.138, 0.012), (al.c.alt(1.185), 0.060, 0.050)], 0.034, 0.018, 11, 9, 'peito')
    cintura(al, cint, (0.10,))
    al.tacetas((0.135, 0.20, 0.80, 0.865), 0.034, 0.05, 0.34)
    for lado in ('Left', 'Right'):
        s = 1.0 if lado == 'Left' else -1.0
        al.bracadeira(lado, abre=0.036, meia=1.6)
        f = al.ombreira(lado, 4, folga=0.022, gola=0.012, tamanho=1.10, bico=0.012)
        p, n, w = f(0.22, 0.86 if s > 0 else 0.86)
        P = al.c.P[al.c.de(*TRONCO, *OMBROS)]
        x, y = s * 0.118, al.c.alt(1.415)
        al.disco(np.array([x, y, al.na_frente(np.array([x]), np.array([y]))[0] + 0.020]), np.array([s * 0.35, 0.25, 1.0]), al.osso('Spine2'), 0.030)
    al.pelos(0.62, 4, 40, 0.078, 0.036, J['Neck'][1] + 0.024, 0.060)
    cabeca(al)


def espreitador(al):
    """Couro da cor da noite, com o olho do vazio no peito e cristal roxo nos ombros, nos braços e nas pernas."""
    cint = corpo_do_casaco(al, barra=0.21, rasgo=farrapos(84, 71, 0.975, 7, (0.05, 0.14)), botas=dict(cor='manga', topo=0.16, correias=0), joelhos=dict(quilha=0.034, alto=0.11, baixo=0.13), pala=0.19)
    y = al.c.alt([1.330])
    z = al.na_frente(np.array([0.0]), y)[0]
    w = al.osso('Spine2')
    al.gema(np.array([0, y[0], z + 0.010]), np.array([0, 0.1, 1.0]), w, 0.024, 0.040, 0.016)
    for a in np.linspace(0, 2 * np.pi, 9)[:-1]:  # os raios em volta do olho
        d = np.array([np.sin(a), np.cos(a), 0])
        al.chifre(np.array([0, y[0], z + 0.008]) + d * [0.030, 0.046, 0], d + [0, 0, 0.18], 0.030 if abs(np.cos(a)) < 0.9 else 0.042, 0.007, w=w, lugar='metal', n=4, voltas=4, fundo=0.004)
    lapela_longa(al, cint, 0.90)
    cintura(al, cint, (0.86, 0.92))
    for lado in ('Left', 'Right'):
        s = 1.0 if lado == 'Left' else -1.0
        X, N, W = al.bracadeira(lado, abre=0.040)
        for i, k, c in ((1, 5, 0.075), (3, 4, 0.055), (3, 7, 0.045)):
            al.chifre(X[i, k], N[i, k] * 0.5 + [s * 0.4, 1.0, 0], c, 0.012, (0, 0.3, 0), W[i, k], 'gema', 5, 5)
        f = al.ombreira(lado, 2, bico=0.026, gola=0.020)
        for t, a, c in ((0.50, -0.05, 0.150), (0.76, 0.40, 0.075), (0.78, -0.50, 0.075)):
            p, n, wo = f(t, a)
            al.chifre(p, n + [s * 0.9, 0, 0], c, 0.017, (-s * 0.75, 0.75, 0), wo, 'gema')
        j = al.c.J[lado + 'Leg']
        al.gema(np.array([j[0], j[1] + 0.010, al_frente_da_perna(al, lado, j[1]) + 0.040]), np.array([0, 0.1, 1.0]), al.osso(lado + 'Leg') * 0.5 + al.osso(lado + 'UpLeg') * 0.5, 0.013, 0.030, 0.010)
    al.gola(0.105, 0.055, 1.0, folga=0.058, bico=0.015, lugar='lapela', colunas=24)
    cabeca(al, dict(inteira=True), dict(fundo=0.060), olhos=True)


def alquimista(al):
    """Couro remendado e vidro: frascos no cinto, tubos na bandoleira e dois botijões às costas."""
    J = al.c.J
    cint = corpo_do_casaco(al, barra=0.21, botas=dict(topo=0.30, cor='painel', dobra=0.085, greva=False, correias=4), joelhos=dict(redonda=True, quilha=0.028), pala=0.27)
    al.presilhas((0.60, 0.85), 0.046, 0.045)
    c = bandoleira(al, -1, 1.225, 0.024)
    for i in (46, 44, 42, 1, 3):  # tubos presos na correia
        p, n, w = c[0][i] + c[2][i] * 0.014, c[2][i], c[1][i]
        t = c[0][(i + 1) % 48] - c[0][i - 1]
        d = np.cross(n, t)
        d = d * np.sign(d[1])
        al.frasco(p - d / np.linalg.norm(d) * 0.034, w, 0.072, 0.0115, d, redondo=False)
    for x in (-0.095, 0.095):  # suspensórios
        y = np.linspace(cint + 0.02, al.c.alt(1.47), 9)
        P = np.stack([y * 0 + x, y, al.na_frente(y * 0 + x, y, 0.025) + 0.007], 1)
        k = al.correia(P, pesos_da_pele(al.c, P[:, None], False, TRONCO + OMBROS, 0)[:, 0], 0.014, 0.0045, np.repeat([[0, 0, 1.0]], 9, 0))
        al.fivela(k, 6, 0.015, 0.019, 0.0035)
    cintura(al, cint, (0.86,), False)
    Xs, Ns, Ws = al.grades['saia']
    for u, r in ((0.90, 0.028), (0.155, 0.036), (0.195, 0.026), (0.80, 0.024)):  # frascos pendurados
        j = int(u * Xs.shape[1])
        p = Xs[2, j] + Ns[2, j] * (r + 0.012)
        al.frasco(p - [0, 0.050 + r, 0], Ws[6, j], r * 2.6, r)
    w = al.osso('Spine2')
    for x in (-0.115, 0.115):  # os botijões
        z = al.nas_costas(x, al.c.alt(1.42))
        al.frasco(np.array([x, al.c.alt(1.375), z - 0.050]), w, 0.205, 0.046, (x * 0.8, 1.0, 0), redondo=False)
        for y in al.c.alt((1.40, 1.47)):
            q = np.array([x + (y - al.c.alt(1.375)) * x * 0.8, y, z - 0.050])
            a = 2 * np.pi * np.arange(12) / 12
            al.pecas.append(tubo(q + np.stack([np.cos(a), a * 0, np.sin(a)], 1) * 0.048, 0.005, np.repeat(w[None], 12, 0), 'metal', 4, 1.0, 0, True))
    for lado in ('Left', 'Right'):
        al.bracadeira(lado, abre=0.012, meia=1.6)
        al.ombreira(lado, 1, folga=0.012, gola=0.010, abre=0.022, bico=0.012, lugar='placa')
    cabeca(al)


def feiticeiro(al):
    """Manto bordado de roxo, pelerine em pontas, mangas largas, gemas no peito e na cintura e as runas acesas na estola."""
    J = al.c.J
    cint = J['Spine'][1] + 0.005
    for lado in ('Left', 'Right'):
        al.bota(lado, topo=0.30, cor='manga', correias=1, greva=True)
    al.mangas(0.08, 0.94, 0.46, 0.98, curva=2.2, colunas=24, linhas=14)
    al.blusa(J['Spine2'][1] - 0.02, cint + 0.004, sobra=1.05, roda=1.06, colunas=40, linhas=8)
    al.saia(cint, 0.15, 2.35, 1.12, colunas=84, linhas=16, folga=0.020, abre=0.30, rasgo=farrapos(84, 91, 0.98, 6, (0.03, 0.10)))
    al.painel(cint + 0.36, 0.22, 0.130, 0.215, colunas=9, linhas=22, nome='estola', lugar='painel', cola=9, bico=0.0, ponta=0.12)
    c = al.cintos(cint + 0.012, 0.034, 0.008, grossa=0.006)
    al.cintos(cint - 0.035, 0.014, 0.012, inclina=0.040, a0=-1.3)
    for l in (-1, 1):  # noqa: E741
        al.painel(cint - 0.01, cint - 0.46, 0.045, 0.060, colunas=5, linhas=12, nome='ponta%d' % l, lugar='tira', dx=l * 0.135, solido=False)
    w = al.osso('Spine2')
    al.gema(c[0][0] + c[2][0] * 0.014, c[2][0], c[1][0], 0.034, 0.052, 0.020)
    al.bolso('saia', 0.86, 0.12, 0.030, 0.075, 0.030)
    pontas = lambda a: 0.255 + 0.075 * np.abs(((a / (2 * np.pi) * 6 + 0.5) % 1) * 2 - 1) ** 1.5  # noqa: E731
    al.manta(pontas, 1.72, linhas=10, colunas=60, folga=0.018)
    z = al.na_frente(np.array([0.0]), al.c.alt([1.375]))[0]
    al.gema(np.array([0, al.c.alt(1.375), z + 0.006]), np.array([0, 0.25, 1.0]), w, 0.028, 0.044, 0.018)
    al.gola(0.060, 0.070, 0.0, folga=0.050, lugar='lapela', colunas=32)
    cabeca(al, dict(inteira=True), dict(fundo=0.062), olhos=True)


def mitico(al):
    """O mais raro: armadura preta de veios de ouro, ombros com asas, diadema, capa vinho e olhos em brasa."""
    J = al.c.J
    cint = corpo_do_casaco(al, barra=0.30, rasgo=farrapos(84, 101, 0.97, 8, (0.05, 0.16)), botas=dict(cor='manga', topo=0.12, correias=0, biqueira=True), joelhos=dict(quilha=0.036, alto=0.125, baixo=0.14, meia=1.25), abas=False, pala=0, colete=False, coxas=())
    al.painel(al.c.alt(1.44), 0.20, 0.40, 0.92, lado=-1, colunas=19, linhas=20, nome='capa', lugar='lapela', cola=1, saia=True, rasgo=farrapos(19, 12, 0.94, 6, (0.05, 0.18)))
    al.painel(cint + 0.01, 0.34, 0.170, 0.150, colunas=9, linhas=16, nome='faixa', lugar='painel', ponta=0.16)
    for i, y in enumerate(al.c.alt((1.175, 1.125, 1.078))):
        al.frontal([(y, 0.122 - 0.004 * i, 0.012), (y - 0.062, 0.112 - 0.004 * i, 0.034)], 0.016, 0.010 + 0.002 * i, 9, 4)
    al.frontal([(J['Neck'][1] - 0.045, 0.075, -0.030), (al.c.alt(1.350), 0.156, 0.0), (al.c.alt(1.255), 0.142, 0.014), (al.c.alt(1.165), 0.050, 0.060)], 0.040, 0.020, 13, 10, 'peito')
    c = al.cintos(cint + 0.006, 0.024, 0.010, grossa=0.007, colunas=40)
    al.frontal([(cint + 0.060, 0.026, 0.0), (cint + 0.012, 0.078, 0.0), (cint - 0.075, 0.010, 0.036)], 0.026, 0.018, 9, 7, 'placa')
    al.gema(c[0][0] + [0, 0.004, 0.036], np.array([0, 0, 1.0]), c[1][0], 0.013, 0.024, 0.010)
    al.tacetas((0.115, 0.185, 0.815, 0.885), 0.040, 0.03, 0.42)
    for lado in ('Left', 'Right'):
        s = 1.0 if lado == 'Left' else -1.0
        X, N, W = al.bracadeira(lado, abre=0.044, meia=1.5, fivelas=False)
        for i, c_ in ((2, 0.070), (4, 0.050)):
            al.chifre(X[i, 5], np.array([s, 1.1, -0.15]), c_, 0.012, (0, 0.5, 0), W[i, 5], 'metal', 5, 5)
        f = al.ombreira(lado, 3, folga=0.022, gola=0.016, tamanho=1.12, bico=0.034)
        for t, a, c_ in ((0.30, 0.0, 0.150), (0.52, -0.22, 0.190), (0.72, 0.16, 0.150), (0.80, -0.60, 0.090), (0.82, 0.60, 0.090)):
            p, n, w = f(t, a)
            al.chifre(p, n * 0.8 + [s * 0.75, 0.35, 0], c_, 0.019, (-s * 0.35, 0.65, 0), w, 'metal', 6, 6)
        j = J[lado + 'Leg']
        al.gema(np.array([j[0], j[1] + 0.012, al_frente_da_perna(al, lado, j[1]) + 0.042]), np.array([0, 0.1, 1.0]), al.osso(lado + 'Leg') * 0.5 + al.osso(lado + 'UpLeg') * 0.5, 0.010, 0.022, 0.009)
    cabeca(al, dict(inteira=True, folga=0.010), dict(fundo=0.058))
    al.olhos(l=0.024, a=0.0085)
    diadema(al)


def diadema(al):
    """Coroa baixa na beira do capuz: uma gema e folhas de ouro que sobem da testa."""
    X, _, _ = al.grades['capuz']
    w = al.osso('Head')
    alto = al.c.alt(1.862)
    p = X[np.argmax(np.where(np.abs(X[..., 0]) < 0.03, X[..., 2], -9).max(1))]
    P = X.reshape(-1, 3)
    for a, c, r in ((0.0, 0.085, 0.012), (0.42, 0.062, 0.010), (-0.42, 0.062, 0.010), (0.80, 0.045, 0.008), (-0.80, 0.045, 0.008)):
        d = np.array([np.sin(a), 0, np.cos(a)])
        m = np.abs(P[:, 1] - alto) < 0.022
        q = P[m]
        k = np.argmax((q - [0, 0, al.eixo]) @ d)
        o = np.array([0, alto, al.eixo]) + d * (((q[k] - [0, 0, al.eixo]) @ d) + 0.004)
        al.chifre(o - [0, 0.012, 0], d * 0.35 + [0, 1.0, 0], c, r, -d * 0.35, w, 'metal', 5, 5, 'elmo')
        if a == 0:
            al.gema(o + d * 0.010, d, w, 0.011, 0.020, 0.010, True, nome_sup='elmo')


# ------------------------------------------------------------------ pintura
def onde(U, V, l, borda=0.004):
    u0, u1, v0, v1 = LUGAR[l]
    m = (U >= u0 - borda) & (U <= u1 + borda) & (V >= v0 - borda) & (V <= v1 + borda)
    a, b = np.clip((U - u0) / (u1 - u0), 0, 1), np.clip((V - v0) / (v1 - v0), 0, 1)
    return (m, b, a) if l in C.DEITADO else (m, a, b)


def risco(d, l):  # noqa: E741
    """Linha de meia largura `l` onde a distância `d` é zero."""
    return 1 - suave(l, l * 1.9, np.abs(d))


def gravura(x, v, l=0.030):  # noqa: E741
    """Metade de um ornato de metal gravado: ramos que se enrolam. x: 0 no meio, 1 na beira; v: 0 em cima, 1 embaixo."""
    fora = np.zeros_like(x)
    for cx, cv, r, a0, giro in ((0.42, 0.24, 0.26, 2.6, 1), (0.52, 0.60, 0.22, -2.4, -1), (0.26, 0.84, 0.15, 2.2, 1)):
        dx, dv = x - cx, (v - cv) * 1.5
        q, a = np.hypot(dx, dv), np.arctan2(dv, dx) * giro
        passo = ((a - a0) / (2 * np.pi)) % 1
        for volta in (0, 1):  # espiral de volta e meia
            raio = r * (1.05 - 0.55 * (passo + volta))
            fora = np.maximum(fora, risco(q - raio, l) * (raio > r * 0.16) * (passo + volta < 1.6))
    return np.maximum(fora, risco(x - 0.10 - 0.55 * np.abs(v - 0.42) ** 1.4, l) * (v > 0.03) * (v < 0.97))


class Traco:
    """Desenho a traço numa peça, em frações dela: runas, circuitos, garras, dentes."""

    def __init__(self, lado):
        self.im = Image.new('L', (lado, lado), 0)
        self.d, self.lado = ImageDraw.Draw(self.im), lado

    def px(self, l, u, v):  # noqa: E741
        u0, u1, v0, v1 = LUGAR[l]
        if l in C.DEITADO:
            u, v = v, u
        return (u0 + (u1 - u0) * u) * self.lado, (v0 + (v1 - v0) * v) * self.lado

    def linha(self, l, pontos, larg=3, cor=255):  # noqa: E741
        self.d.line([self.px(l, *p) for p in pontos], cor, larg, 'curve')

    def area(self, l, pontos, cor=255):  # noqa: E741
        self.d.polygon([self.px(l, *p) for p in pontos], cor)

    def runa(self, l, u, v, a, b, rng, larg=3):  # noqa: E741
        """Uma runa: uma haste e dois ou três talhos retos, numa caixa de meia largura `a` e meia altura `b`."""
        x = rng.choice([-0.6, 0.0, 0.6])
        t = [((x, -1), (x, 1))]
        for _ in range(rng.integers(2, 4)):
            y = rng.choice([-1, -0.4, 0.1, 0.6])
            s = rng.choice([-1, 1]) if x == 0 else -np.sign(x)
            t.append(((x, y), (x + s * rng.choice([0.8, 1.2]), y + rng.choice([-0.5, 0.45, 0.7]))))
        for p, q in t:
            self.linha(l, [(u + p[0] * a, v + p[1] * b), (u + q[0] * a, v + q[1] * b)], larg)

    def pega(self, grossura=0):
        im = self.im if not grossura else self.im.filter(ImageFilter.GaussianBlur(grossura))
        return np.asarray(im).astype(np.float32) / 255


def pintar(id_, r):
    """A pintura de um traje. `r`: couro (o casaco), pano (máscara e panos), placa (a chapa), fio (o ornato e as beiras dela),
    lapela, correia, metal, forro; `gravado`: o ornato da chapa; `tracos(traco, rng)`: o que é desenhado por cima; `luz`: a cor
    do que brilha."""
    L = 2048
    rng = np.random.default_rng(sum(map(ord, id_)))
    V, U = np.mgrid[0:L, 0:L].astype(np.float32) / L
    miudo = 0.6 * pinceladas(rng, L, 92, 18) + 0.4 * pinceladas(rng, L, 220, 44)
    largo = pinceladas(rng, L, 180, 120)
    base = 0.50 + 0.26 * (miudo - 0.5) + 0.26 * (largo - 0.5)
    gasto = 0.78 + 0.22 * suave(0.25, 0.5, miudo)
    fora = np.zeros((L, L, 3), np.float32)
    luz = np.zeros((L, L, 3), np.float32)

    def por(m, cor, k=1.0):
        kk = np.broadcast_to(np.asarray(k, np.float32), m.shape)[m][:, None]
        fora[m] = fora[m] * (1 - kk) + cor[m] * kk
    R = lambda n, t: rampa(n, np.clip(t, 0.03, 0.97))  # noqa: E731
    couro, fio = r['couro'], r.get('fio', r['placa'])
    cores = {'saia': couro, 'manta': couro, 'manga': couro, 'blusa': couro, 'colete': couro, 'cabeca': couro, 'mascara': 'pano_sombra', **r.get('cores', {})}
    claro = {'saia': -0.02, 'manta': 0.03, 'manga': 0.02, 'blusa': -0.06, 'colete': 0.05, 'cabeca': 0.03, 'mascara': 0.0, **r.get('claro', {})}
    gomos = {'saia': 9, 'manta': 6, 'manga': 2, 'blusa': 8, 'colete': 8, 'cabeca': 4, 'mascara': 0, **r.get('gomos', {})}
    for l, cor in cores.items():  # noqa: E741
        m, u, v = onde(U, V, l)
        por(m, R(cor, base + claro[l] - (0.10 * v if l == 'saia' else 0)))
        if l == 'saia':  # a barra esfola e perde a cor
            por(m, R(r.get('barra', 'correia'), base), suave(0.62, 1.05, v + 0.55 * (largo - 0.5)) * r.get('gasta', 0.42))
        if gomos[l]:  # os gomos do couro: o vinco e, ao lado, os pontos
            d = np.abs(((u * gomos[l] + 0.5) % 1) - 0.5) / gomos[l] * (LUGAR[l][1] - LUGAR[l][0])
            por(m, R(cor, base - 0.30), (1 - suave(0.0008, 0.0022, d)) * 0.85)
            por(m, R(fio, base + 0.04), (1 - suave(0.0006, 0.0014, np.abs(d - 0.0045))) * (((V * L / 2) % 9) < 5) * 0.28)
    # a beira da frente do casaco e a da pala
    m, u, v = onde(U, V, 'saia')
    t = np.minimum(u, 1 - u) / 0.052
    enfeite = r.get('beira', fio)
    por(m, R(r.get('lado', couro), base + 0.08), 1 - suave(0.97, 1.03, t))
    if r.get('ornato', True):
        por(m, R(enfeite, base + 0.02), np.maximum(gravura(np.abs(t * 2 - 1), (v * 5) % 1, 0.045) * (t < 0.92) * 0.70, np.maximum(risco(t - 0.97, 0.03), risco(t - 0.04, 0.03))) * gasto)
    por(m, R(enfeite, base), risco(v - 0.985, 0.006) * 0.6)
    m, u, v = onde(U, V, 'manta')
    por(m, R(enfeite, base + 0.02), np.maximum(risco(v - 0.93, 0.012), risco(v - 0.82, 0.007)) * 0.75 * gasto)
    # a chapa: escura no meio, a beira polida pelo uso, dois filetes e o ornato
    for l, rep in (('placa', 1), ('peito', 1)):  # noqa: E741
        m, u, v = onde(U, V, l, 0.002)
        x, e = np.abs(u * 2 - 1), np.minimum.reduce([u, 1 - u, v, 1 - v])
        p = r['placa'] if l == 'placa' else r.get('peito', r['placa'])
        por(m, R(p, base - 0.04 + 0.16 * (1 - v) - 0.10 * x + 0.10 * np.sin(u * 5 + 0.8)))
        g = r.get('gravado', 'ramos')
        vv = np.clip((v - 0.10) / 0.80, 0, 1)
        dentro = (x < 0.86) & (v > 0.10) & (v < 0.90)
        if g == 'ramos':
            d, s = gravura(x / 0.86, vv, 0.026) * dentro, gravura(x / 0.86, np.clip((v - 0.118) / 0.80, 0, 1), 0.030) * dentro
        elif g == 'garras':  # talhos em ponta que saem do meio, como folhas de aço
            d = np.maximum.reduce([risco(x - 0.06 - 0.95 * np.abs(vv - c) ** 0.75, 0.034) * (vv < c) * (vv > c - 0.42) for c in (0.46, 0.72, 0.98)]) * dentro
            s = np.roll(d, 5, 0)
        elif g == 'couro':  # placa de couro cozido: só a costura
            d, s = np.zeros_like(u), np.zeros_like(u)
            por(m, R('correia', base + 0.16), risco(e - 0.135, 0.008) * (((U + V) * L / 2 % 12) < 7) * 0.9)
        else:
            d, s = np.zeros_like(u), np.zeros_like(u)
        por(m, R(p, base - 0.34), np.maximum(s, risco(e - 0.128, 0.008)) * 0.8)
        por(m, R(fio, base + 0.16), np.maximum(d, risco(e - 0.115, 0.007) * (g != 'couro')) * gasto * 0.88)
        por(m, R(fio, base + 0.22), (1 - suave(0.055, 0.075, e)) * gasto * r.get('polido', 1.0))
        por(m, R(p, base - 0.34), risco(e - 0.085, 0.010) * 0.85)
    m, u, v = onde(U, V, 'lapela', 0.002)
    e = np.minimum.reduce([u, 1 - u, v, 1 - v])
    por(m, R(r.get('lapela', couro), base + 0.08))
    if r.get('ornato_lapela', r.get('ornato', True)):
        por(m, R(enfeite, base + 0.02), np.maximum(gravura(np.abs(u * 2 - 1) / 0.8, (v * 2) % 1, 0.040) * (np.abs(u * 2 - 1) < 0.8) * 0.7, risco(e - 0.055, 0.012)) * gasto)
    if 'capa' in r:  # a capa lisa, só com o filete e a barra
        por(m, R(r['capa'], base + 0.02 - 0.10 * v))
        por(m, R(enfeite, base + 0.02), np.maximum(risco(np.minimum(u, 1 - u) - 0.030, 0.007), risco(v - 0.93, 0.010)) * gasto * 0.85)
    # abas e estandartes
    m, u, v = onde(U, V, 'painel')
    por(m, R(r.get('painel', couro), base + 0.04 - 0.08 * v))
    por(m, R(enfeite, base + 0.04), np.maximum(risco(np.abs(u * 2 - 1) - 0.86, 0.030), risco(v - 0.955, 0.008)) * gasto * 0.8)
    m, u, v = onde(U, V, 'tira')
    por(m, R(r.get('tira', cores['mascara']), base + 0.04))
    m, u, v = onde(U, V, 'metal', 0.01)
    por(m, R(r.get('metal', 'fivela'), base + 0.06 + 0.10 * np.sin(u * 12)))
    m, u, v = onde(U, V, 'couro', 0.01)
    e = np.minimum(u, 1 - u)
    por(m, R(r.get('correia', 'correia'), base + 0.04))
    por(m, R(r.get('correia', 'correia'), base - 0.26), np.maximum(1 - suave(0.02, 0.06, e), risco(e - 0.17, 0.014)) * 0.8)
    por(m, R(r.get('correia', 'correia'), base + 0.34), risco(e - 0.205, 0.016) * ((v * 14 % 1) < 0.6) * 0.8)
    cor_luz = [np.array(LUZES[r.get(k) or r.get('luz') or 'roxo'], np.float32) for k in ('luz', 'luz2')]
    for l, cor in (('gema', cor_luz[0]), ('osso', cor_luz[1])):  # noqa: E741
        m, u, v = onde(U, V, l, 0.01)
        if l == 'osso' and not r.get('luz2'):
            por(m, R(r.get('osso', 'osso_dourado'), base + 0.30 * (v - 0.5) + 0.12 * np.sin(v * 46 + 3 * miudo)))
            continue
        gema = 0.34 + 0.52 * suave(0.2, 0.9, 1 - np.abs(u * 2 - 1)) + 0.30 * (miudo - 0.5)
        por(m, np.clip(cor * gema[..., None] + np.clip(gema - 0.72, 0, 1)[..., None] * 1.4, 0, 1))
        luz = np.maximum(luz, (m * np.clip(gema + 0.15, 0, 1))[..., None] * cor)
    m, u, v = onde(U, V, 'folha', 0.006)
    por(m, R(r.get('pelo', 'pelo'), base + 0.10 - 0.26 * (1 - v) + 0.30 * (pinceladas(rng, L, 60, 6) - 0.5)))
    m, u, v = onde(U, V, 'beira', 0.01)
    por(m, R(r.get('debrum', 'pano_sombra'), base + 0.05))
    # o que é desenhado a traço: [(rampa ou o número da luz, quanto acende, traço)]
    tudo = np.ones((L, L), bool)
    for cor, acende, t in r['tracos'](L, rng) if 'tracos' in r else ():
        k = t.pega()
        if acende:
            c, halo = cor_luz[cor], t.pega(7) * acende
            por(tudo, np.broadcast_to(c * 0.55, fora.shape), np.clip(halo * 0.9, 0, 0.55))
            por(tudo, np.broadcast_to(np.clip(c * 0.8 + 0.32 * acende, 0, 1), fora.shape), k * min(1, 0.4 + acende))
            luz = np.maximum(luz, np.maximum(k * acende, halo * 0.45)[..., None] * c)
        else:
            por(tudo, R(cor, base + 0.12), k * gasto)
    im = Image.fromarray((np.clip(fora, 0, 1) * 255).astype(np.uint8)).filter(ImageFilter.MedianFilter(3))
    im.save(os.path.join(SAIDA, id_ + '__enfeites.jpg'), quality=88, subsampling=0)
    if r.get('luz'):
        im = Image.fromarray((np.clip(luz * r.get('acende', 1.0), 0, 1) * 255).astype(np.uint8)).resize((L // 2, L // 2), Image.BOX)
        im.save(os.path.join(SAIDA, id_ + '__brilho.jpg'), quality=86)


# ------------------------------------------------------------------ os desenhos a traço
def runas(t, l, us, vs, a, b, rng, larg=3):  # noqa: E741
    for u in us:
        for v in vs:
            t.runa(l, u, v, a, b, rng, larg)


def veio(t, l, u, v0, v1, rng, passo=0.10, joga=0.02, larg=3):  # noqa: E741
    """Linha que desce aos degraus, como veio de magia no couro, e acaba num losango."""
    p = [(u, v0)]
    v = v0
    while v < v1 - passo:
        v += passo * rng.uniform(0.6, 1.2)
        p.append((p[-1][0], v))
        q = rng.choice([-1, 0, 1]) * joga
        if q:
            v += passo * 0.35
            p.append((p[-1][0] + q, v))
    t.linha(l, p, larg)
    x, y = p[-1]
    t.area(l, [(x, y - 0.03), (x + 0.004, y), (x, y + 0.03), (x - 0.004, y)])


def tracos_tecno(L, rng):
    t, r = Traco(L), Traco(L)
    for u in (0.030, 0.970):  # as runas na beira da frente do casaco
        runas(t, 'saia', (u,), np.arange(0.07, 0.96, 0.105), 0.008, 0.034, rng)
    for u in (0.12, 0.23, 0.34, 0.45, 0.55, 0.66, 0.77, 0.88):
        veio(t, 'saia', u, 0.12, 0.92, rng, 0.14, 0.018)
    for u in (0.2, 0.5, 0.8):
        veio(t, 'manga', u, 0.10, 0.9, rng, 0.16, 0.05)
    for u in (0.12, 0.26, 0.74, 0.88):
        veio(t, 'colete', u, 0.10, 0.92, rng, 0.16, 0.03)
    for u in (0.03, 0.97):
        runas(r, 'blusa', (u,), (0.3, 0.55, 0.8), 0.012, 0.06, rng)
    runas(t, 'placa', (0.36, 0.64), (0.34, 0.66), 0.045, 0.085, rng, 4)
    runas(t, 'peito', (0.24, 0.76), (0.40,), 0.040, 0.14, rng, 4)
    runas(t, 'cabeca', (0.02, 0.98), (0.30, 0.45, 0.60, 0.75), 0.008, 0.045, rng)
    for s in (-1, 1):  # a máscara: maçãs do rosto e a linha do queixo
        t.linha('mascara', [(0.5 + s * 0.24, 0.36), (0.5 + s * 0.15, 0.48), (0.5 + s * 0.13, 0.62)])
        r.linha('mascara', [(0.5 + s * 0.045, 0.50), (0.5 + s * 0.030, 0.66), (0.5 + s * 0.055, 0.80)])
    t.area('mascara', [(0.5, 0.10), (0.518, 0.16), (0.5, 0.23), (0.482, 0.16)])
    e = Traco(L)
    for s in (-1, 1):
        e.linha('mascara', [(0.5 + s * 0.035, 0.24), (0.5 + s * 0.05, 0.40), (0.5 + s * 0.12, 0.44), (0.5 + s * 0.23, 0.32), (0.5 + s * 0.33, 0.30)], 5)
        e.linha('mascara', [(0.5 + s * 0.06, 0.42), (0.5 + s * 0.09, 0.92)], 4)
    return [('aco_polido', 0, e), (0, 0.95, t), (1, 0.95, r)]


def tracos_caveira(L, rng):
    e, f = Traco(L), Traco(L)
    for s in (-1, 1):
        x = lambda q: 0.5 + s * q  # noqa: B023, E731
        e.area('mascara', [(x(0.035), 0.27), (x(0.075), 0.205), (x(0.150), 0.21), (x(0.185), 0.28), (x(0.160), 0.37), (x(0.090), 0.385), (x(0.045), 0.345)])
        e.area('mascara', [(x(0.004), 0.385), (x(0.030), 0.455), (x(0.012), 0.480), (x(0.004), 0.455)])
        e.area('mascara', [(x(0.150), 0.50), (x(0.245), 0.42), (x(0.300), 0.50), (x(0.220), 0.72), (x(0.170), 0.66)])
        f.linha('mascara', [(x(0.200), 0.18), (x(0.235), 0.28), (x(0.215), 0.40)], 3)
        f.linha('mascara', [(x(0.05), 0.12), (x(0.07), 0.05)], 2)
    for v in (0.535, 0.605):
        f.linha('mascara', [(0.5 + q, v + 0.45 * q * q) for q in np.linspace(-0.135, 0.135, 11)], 4)
    for q in np.linspace(-0.12, 0.12, 9):
        e.linha('mascara', [(0.5 + q, 0.515), (0.5 + q, 0.635)], 4)
    for c in ((0.3, 0.35), (0.70, 0.62), (0.52, 0.72), (0.62, 0.26), (0.36, 0.70)):  # furos no osso das chapas
        e.area('placa', [(c[0] + 0.050 * np.cos(a), c[1] + 0.060 * np.sin(a)) for a in np.linspace(0, 6.0, 9)])
    return [('preto_fosco', 0, e), ('trapo', 0, f)]


def tracos_malha(L, rng):
    t = Traco(L)
    for v in np.arange(0.02, 1.0, 0.030):
        t.linha('tira', [(u, v + 0.013 * ((i % 2) * 2 - 1)) for i, u in enumerate(np.linspace(0, 1, 25))], 4)
    return [('aco_polido', 0, t)]


def tracos_vazio(L, rng):
    t, g = Traco(L), Traco(L)
    for _ in range(150):  # estrelas no couro
        l = rng.choice(['saia', 'saia', 'saia', 'manga', 'colete', 'manta'])  # noqa: E741
        u, v = rng.uniform(0.06, 0.94), rng.uniform(0.05, 0.95)
        x, y = t.px(l, u, v)
        r = rng.choice([1, 1, 1, 2, 3])
        (g if r == 1 else t).d.ellipse([x - r, y - r, x + r, y + r], 255)
    for u in (0.030, 0.970):
        runas(t, 'saia', (u,), np.arange(0.10, 0.96, 0.17), 0.008, 0.040, rng)
    for s in (-1, 1):
        t.linha('placa', [(0.5 + s * 0.05, 0.84), (0.5 + s * 0.20, 0.56), (0.5 + s * 0.12, 0.34), (0.5 + s * 0.28, 0.17)], 4)
    return [(0, 0.55, g), (0, 0.85, t)]


def tracos_remendo(L, rng):
    e = Traco(L)
    for u, v in ((0.18, 0.55), (0.42, 0.76), (0.62, 0.40), (0.83, 0.68)):  # remendos costurados no casaco
        a, b = 0.030, 0.11
        e.linha('saia', [(u - a, v - b), (u + a, v - b), (u + a, v + b), (u - a, v + b), (u - a, v - b)], 4)
        for q in np.linspace(-0.8, 0.8, 6):
            e.linha('saia', [(u + q * a, v - b * 1.12), (u + q * a, v - b * 0.86)], 3)
            e.linha('saia', [(u + q * a, v + b * 0.86), (u + q * a, v + b * 1.12)], 3)
    return [('correia', 0, e)]


def tracos_feiticeiro(L, rng):
    b, t = Traco(L), Traco(L)
    def espinhos(l, v, h, n, larg=3):  # noqa: E741
        """O bordado da barra: espinhos altos e baixos que saem de um filete, cada um com dois ganchos."""
        b.linha(l, [(0, v), (1, v)], larg + 1)
        for i, u in enumerate(np.linspace(0, 1, n + 1)[:-1] + 0.5 / n):
            a, k = 0.5 / n, h * (1.0 if i % 2 else 0.58)
            b.area(l, [(u - a * 0.22, v), (u, v - k), (u + a * 0.22, v)])
            for s in (-1, 1):
                b.linha(l, [(u + s * a * 0.95 * np.sin(q * 2.5), v - k * 0.62 * q) for q in np.linspace(0, 1, 7)], larg)
    espinhos('saia', 0.955, 0.24, 34)
    espinhos('manta', 0.93, 0.46, 20)
    espinhos('manga', 0.955, 0.34, 9)
    for u in (0.03, 0.97):
        b.linha('cabeca', [(u, v) for v in np.linspace(0.1, 0.95, 5)], 3)
    for s in (0.04, 0.96):
        b.linha('saia', [(s + 0.006 * np.sin(v * 34), v) for v in np.linspace(0.02, 0.92, 60)], 3)
    runas(t, 'painel', (0.5,), np.arange(0.07, 0.92, 0.082), 0.20, 0.026, rng, 5)
    for s in (-1, 1):
        b.linha('painel', [(0.5 + s * (0.36 + 0.04 * np.sin(v * 40)), v) for v in np.linspace(0.02, 0.95, 70)], 4)
    return [('roxo_escuro', 0, b), (0, 0.30, b), (0, 0.90, t)]


def tracos_mitico(L, rng):
    o, t = Traco(L), Traco(L)
    for l, k in (('placa', 1.0), ('peito', 1.0)):  # noqa: E741  veios de ouro que sobem do meio, como chama
        for s in (-1, 1):
            for v0, a, h in ((0.86, 0.16, 0.52), (0.88, 0.27, 0.42), (0.86, 0.36, 0.30)):
                o.area(l, [(0.5 + s * a * 0.55, v0), (0.5 + s * a * 1.05, v0 - h * 0.55), (0.5 + s * a * 0.80, v0 - h), (0.5 + s * a * 1.22, v0 - h * 0.50)])
        o.area(l, [(0.5, 0.86), (0.535, 0.52), (0.5, 0.16), (0.465, 0.52)])
        t.linha(l, [(0.5, 0.76), (0.5, 0.30)], 4)
    for u in (0.12, 0.25, 0.38, 0.5, 0.62, 0.75, 0.88):  # o ouro na barra do casaco
        o.area('saia', [(u - 0.030, 0.97), (u, 0.62), (u + 0.030, 0.97), (u, 0.84)])
    for s in (-1, 1):
        o.linha('painel', [(0.5 + s * 0.36, v) for v in np.linspace(0.03, 0.92, 5)], 6)
        o.area('mascara', [(0.5 + s * 0.03, 0.24), (0.5 + s * 0.16, 0.18), (0.5 + s * 0.30, 0.08), (0.5 + s * 0.20, 0.215)])
        o.area('mascara', [(0.5 + s * 0.19, 0.36), (0.5 + s * 0.09, 0.50), (0.5 + s * 0.08, 0.78), (0.5 + s * 0.135, 0.54)])
    o.area('painel', [(0.5, 0.08), (0.62, 0.34), (0.5, 0.62), (0.38, 0.34)])
    o.linha('mascara', [(0.5, 0.05), (0.5, 0.36)], 5)
    t.area('painel', [(0.5, 0.20), (0.55, 0.34), (0.5, 0.50), (0.45, 0.34)])
    return [('ouro_vivo', 0, o), (0, 0.60, t)]


BASE = dict(alfaiate=Armeiro, pinta=pintar, lugar=LUGAR)
ROUPAS = {
    'assassino': dict(BASE, costura=assassino, couro='couro_sombra', placa='aco_sombra', fio='aco_polido'),
    'cacador_noturno': dict(BASE, costura=cacador_noturno, couro='couro_sombra', placa='couro_marrom', fio='correia', gravado='couro', painel='couro_marrom', lapela='couro_marrom', ornato=False, luz='gelo', pelo='pelo',
                            cores={'colete': 'couro_sombra', 'saia': 'couro_sombra', 'cabeca': 'pano_sombra'}),
    'algoz': dict(BASE, costura=algoz, couro='preto_fosco', placa='osso_dourado', fio='osso_dourado', gravado='garras', lapela='sangue_escuro', painel='sangue_escuro', tira='sangue_escuro', beira='sangue_escuro', barra='sangue_escuro', debrum='sangue_escuro',
                  metal='osso_dourado', cores={'mascara': 'sangue_escuro', 'blusa': 'sangue_escuro'}),
    'tecno': dict(BASE, costura=tecno, couro='preto_azulado', placa='preto_azulado', fio='aco_polido', gravado='nada', lapela='roxo_escuro', painel='preto_azulado', beira='roxo_escuro', barra='roxo_escuro', debrum='roxo_escuro', correia='preto_azulado',
                  ornato=False, luz='ciano', luz2='roxo', tracos=tracos_tecno, cores={'mascara': 'preto_azulado'}),
    'ceifador': dict(BASE, costura=ceifador, couro='trapo', placa='osso_velho', fio='osso_velho', gravado='garras', painel='trapo', beira='trapo', ornato=False, metal='osso_velho', luz='verde', acende=0.75, tracos=tracos_caveira, gasta=0.2,
                     cores={'mascara': 'osso_velho', 'cabeca': 'pano_sombra', 'manta': 'trapo'}, gomos={'manta': 0, 'saia': 0, 'cabeca': 0}),
    'cavaleiro': dict(BASE, costura=cavaleiro, couro='couro_sombra', placa='aco_sombra', peito='aco_sombra', fio='aco_polido', gravado='nada', painel='trapo', tira='preto_fosco', ornato=False, tracos=tracos_malha, claro={'placa': 0.1}),
    'espreitador': dict(BASE, costura=espreitador, couro='couro_sombra', placa='preto_azulado', fio='roxo_escuro', gravado='nada', lapela='couro_sombra', beira='roxo_escuro', barra='roxo_escuro', debrum='roxo_escuro', luz='roxo', tracos=tracos_vazio),
    'alquimista': dict(BASE, costura=alquimista, couro='couro_sombra', placa='couro_marrom', fio='correia', gravado='couro', painel='couro_marrom', lapela='couro_marrom', ornato=False, luz='limao', acende=0.38, tracos=tracos_remendo),
    'feiticeiro': dict(BASE, costura=feiticeiro, couro='pano_sombra', placa='preto_azulado', fio='roxo_escuro', gravado='nada', lapela='roxo_escuro', painel='pano_sombra', tira='roxo_escuro', beira='roxo_escuro', barra='roxo_escuro', debrum='roxo_escuro',
                       ornato=False, luz='roxo', tracos=tracos_feiticeiro, gomos={'saia': 0, 'manta': 0, 'manga': 0, 'cabeca': 0, 'blusa': 0}),
    'mitico': dict(BASE, costura=mitico, couro='preto_fosco', placa='preto_fosco', fio='ouro_vivo', gravado='nada', capa='vinho_fundo', painel='preto_fosco', beira='ouro_vivo', barra='preto_fosco', debrum='ouro_vivo', metal='ouro_vivo',
                   luz='brasa', tracos=tracos_mitico, cores={'mascara': 'preto_fosco'}),
}
