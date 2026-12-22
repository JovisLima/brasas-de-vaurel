#!/usr/bin/env python3
"""Esculpe os bichos pequenos da vila (galinha, galo, cachorro, gato, gato sentado, corvo pousado e
corvo voando) por funções de distância (SDF), pinta a textura no espaço 3D (penas, pelo, listras,
sombra nos vincos) e grava .glb no padrão dos outros modelos: frente em +Z, pés em y = 0 e a maior
medida igual a 1. Sem créditos de IA e sem arquivos de fora.

    pip install numpy scipy scikit-image xatlas trimesh fast-simplification pillow
    python3 tools/gerar_bichos.py [pasta de saída] [nomes...]
"""
import sys
from pathlib import Path

import numpy as np
import trimesh
import xatlas
import fast_simplification
from PIL import Image
from scipy.ndimage import distance_transform_edt
from skimage.measure import marching_cubes

TEX = 1024
V = lambda *a: np.array(a, dtype=np.float32)


# ------------------------------------------------------------------ formas
def capsula(p, a, b, ra, rb):
    """Cone arredondado simples: raio interpolado ao longo do segmento."""
    ab = b - a
    t = np.clip(((p - a) @ ab) / max(float(ab @ ab), 1e-9), 0, 1)
    return np.linalg.norm(p - (a + t[..., None] * ab), axis=-1) - (ra + (rb - ra) * t)


def elipse(p, c, r, giro_x=0.0, giro_y=0.0, giro_z=0.0):
    q = p - c
    for eixo, ang in ((1, -giro_y), (0, -giro_x), (2, -giro_z)):
        if ang:
            s, k = np.sin(ang), np.cos(ang)
            i, j = [(1, 2), (2, 0), (0, 1)][eixo]
            qi, qj = q[..., i] * k - q[..., j] * s, q[..., i] * s + q[..., j] * k
            q = q.copy()
            q[..., i], q[..., j] = qi, qj
    k0 = np.linalg.norm(q / r, axis=-1)
    k1 = np.linalg.norm(q / (r * r), axis=-1)
    return k0 * (k0 - 1.0) / np.maximum(k1, 1e-6)


def une(a, b, k):
    if k <= 0:
        return np.minimum(a, b)
    h = np.clip(0.5 + 0.5 * (b - a) / k, 0, 1)
    return b + (a - b) * h - k * h * (1 - h)


def espelho(p):
    q = p.copy()
    q[..., 0] = np.abs(q[..., 0])
    return q


# ------------------------------------------------------------------ ruído e pintura
def _h(i):
    s = np.sin(i @ np.array([127.1, 311.7, 74.7])) * 43758.5453
    return s - np.floor(s)


def ruido(p):
    i = np.floor(p)
    f = p - i
    f = f * f * (3 - 2 * f)
    r = 0
    for dx in (0, 1):
        for dy in (0, 1):
            for dz in (0, 1):
                w = (f[:, 0] if dx else 1 - f[:, 0]) * (f[:, 1] if dy else 1 - f[:, 1]) * (f[:, 2] if dz else 1 - f[:, 2])
                r = r + w * _h(i + np.array([dx, dy, dz]))
    return r


def fbm(p):
    return 0.55 * ruido(p) + 0.3 * ruido(p * 2.1 + 5.2) + 0.15 * ruido(p * 4.3 + 9.1)


def passo(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def mistura(a, b, t):
    return a + (b - a) * t[:, None]


def penas(p, esc, along=2):
    """Escamas de pena: fileiras deslocadas ao longo do corpo; devolve luz (0 no vão, 1 na ponta)."""
    ang = np.arctan2(p[:, 0], p[:, 1] - 0.45) * 3.2
    fila = p[:, 2] * esc + p[:, 1] * 5 + 2.4 * (fbm(p * 9) - 0.5)
    i = np.floor(fila)
    u = ang * 1.9 + 0.5 * (i % 2) + 1.1 * fbm(p * 13)
    fu = np.abs((u - np.floor(u)) - 0.5) * 2
    fv = fila - i
    borda = passo(0.0, 0.35, fv + 0.35 * (1 - fu * fu) - 0.25)
    return borda, _h(np.stack([i, np.floor(u), i * 0], 1))


def pelo(p, d, esc):
    """Riscos finos de pelo na direção d."""
    d = d / np.linalg.norm(d)
    q = p - np.outer(p @ d, d) * 0.86
    return fbm(q * esc)


# ------------------------------------------------------------------ bichos: (sdf, cor, caixa, triângulos)
def _ave(tam_crista=1.0, cauda_galo=False):
    def sdf(p):
        q = espelho(p)
        d = elipse(p, V(0, .47, -.02), V(.185, .2, .27), giro_x=.12)
        d = une(d, elipse(p, V(0, .43, .13), V(.155, .17, .15)), .08)           # peito
        d = une(d, capsula(p, V(0, .55, .16), V(0, .78, .25), .115, .068), .09)  # pescoço
        d = une(d, elipse(p, V(0, .82, .265), V(.066, .068, .078)), .03)         # cabeça
        if cauda_galo:
            for k, (y, z, r) in enumerate([(.95, -.42, .035), (.86, -.52, .035), (.74, -.56, .034), (.62, -.53, .03)]):
                m = V(.02 * (k % 2), .5 + (y - .5) * .85, -.24 - .1)
                t = une(capsula(q, V(0, .5, -.2), m, .06, .045), capsula(q, m, V(.03 + .012 * k, y - .16, z), .045, .014), .03)
                d = une(d, t, .035)
        else:
            for x, y, z in [(.0, .74, -.36), (.04, .7, -.385), (.075, .64, -.38)]:
                d = une(d, capsula(q, V(.02, .5, -.2), V(x, y, z), .085, .028), .05)
        asa = elipse(q, V(.165, .49, -.05), V(.045, .125, .205), giro_x=.18, giro_z=-.12)
        d = une(d, asa, .014)
        # crista, bico, barbela
        for y, z, r in [(.895, .31, .026), (.915, .27, .032), (.9, .228, .028), (.87, .195, .02)]:
            d = une(d, elipse(p, V(0, .86 + (y - .86) * tam_crista, z), V(.013, r * 1.3 * tam_crista, r * .9)), .012)
        d = une(d, capsula(p, V(0, .815, .325), V(0, .795, .39), .024, .005), .008)
        d = une(d, elipse(q, V(.018, .755, .315), V(.013, .035 * tam_crista, .018)), .01)
        # pernas e dedos
        d = une(d, capsula(q, V(.08, .34, .0), V(.08, .22, .01), .06, .024), .05)
        d = une(d, capsula(q, V(.08, .24, .01), V(.08, .025, .0), .016, .014), .012)
        for x, z in [(.08, .115), (.135, .085), (.03, .085), (.08, -.06)]:
            d = une(d, capsula(q, V(.08, .02, .0), V(x, .012, z), .014, .008), .01)
        return d

    def cor(p, n, ao):
        borda, sorte = penas(p, 17)
        base = mistura(V(.50, .27, .12)[None], V(.68, .42, .2)[None], passo(.35, .7, fbm(p * 5)))
        base = base * (0.76 + 0.24 * borda + 0.16 * (sorte - .5))[:, None]
        base = mistura(base, V(.78, .55, .3)[None], passo(.6, .74, p[:, 1]) * .55 * (p[:, 2] > .05))
        base = mistura(base, V(.8, .63, .42)[None], passo(.42, .3, p[:, 1]) * .5)
        cauda = passo(-.22, -.34, p[:, 2])
        base = mistura(base, (V(.09, .17, .15) if cauda_galo else V(.24, .13, .08))[None], cauda * .85)
        if cauda_galo:
            base = mistura(base, V(.1, .12, .12)[None], passo(.5, .42, p[:, 1]) * .8 * (p[:, 1] > .25))
        asa = (np.abs(p[:, 0]) > .165) & (p[:, 1] > .3) & (p[:, 2] < .16)
        base = mistura(base, base * V(.62, .58, .6), asa * .8)
        perna = passo(.24, .2, p[:, 1])
        base = mistura(base, V(.74, .53, .2)[None] * (0.8 + .3 * ruido(p * V(20, 60, 20)))[:, None], perna)
        fc = p[:, 2]
        verm = ((p[:, 1] > .872) & (np.abs(p[:, 0]) < .03) & (fc > .14)) | ((p[:, 1] < .79) & (p[:, 1] > .68) & (fc > .293))
        rosto = np.exp(-(((np.abs(p[:, 0]) - .055) / .035) ** 2 + ((p[:, 1] - .815) / .035) ** 2 + ((fc - .295) / .03) ** 2))
        base = mistura(base, V(.66, .14, .1)[None] * (0.8 + .35 * ruido(p * 40))[:, None], np.maximum(verm * 1.0, rosto * .85))
        bico = (fc > .335) & (p[:, 1] > .775) & (p[:, 1] < .85)
        base = mistura(base, V(.82, .6, .25)[None], bico * 1.0)
        olho = np.linalg.norm(np.stack([np.abs(p[:, 0]) - .06, p[:, 1] - .833, fc - .29], 1), axis=1)
        base = mistura(base, V(.85, .5, .15)[None], (olho < .019) * 1.0)
        return mistura(base, V(.04, .03, .03)[None], (olho < .013) * 1.0)

    return sdf, cor, ((-.3, .3), (-.02, 1.05), (-.66, .44)), 3600


def _quadrupede(gato, sentado=False):
    """Cachorro caramelo (orelha caída, rabo em curva) ou gato rajado."""
    def sdf(p):
        q = espelho(p)
        if gato and sentado:
            d = elipse(p, V(0, .2, -.07), V(.135, .185, .165))
            d = une(d, capsula(p, V(0, .25, -.05), V(0, .47, .055), .135, .09), .08)
            d = une(d, elipse(q, V(.1, .12, -.02), V(.065, .115, .135)), .05)          # coxas
            d = une(d, capsula(q, V(.05, .4, .09), V(.048, .04, .13), .055, .032), .04)  # patas da frente
            d = une(d, elipse(q, V(.048, .028, .155), V(.036, .028, .05)), .02)
            d = une(d, elipse(q, V(.115, .028, .1), V(.036, .028, .07)), .02)
            cab = V(0, .6, .1)
            rabo = [V(0, .05, -.2), V(.14, .035, -.2), V(.22, .03, -.06), V(.2, .03, .08)]
            r0 = .032
        else:
            alto = .34 if gato else .44
            comp = .26 if gato else .27
            g = .088 if gato else .112
            d = elipse(p, V(0, alto, .0), V(g, g * 1.12, comp))
            d = une(d, elipse(p, V(0, alto + (.0 if gato else .01), comp * .62), V(g * 1.02, g * (1.25 if gato else 1.42), .13)), .06)
            d = une(d, elipse(p, V(0, alto + .015, -comp * .72), V(g * .98, g * 1.18, .13)), .06)
            rp = .03 if gato else .034
            # frente: ombro, antebraço, pata; trás: coxa, jarrete, pata
            f, t = comp * .74, -comp * .8
            x = g * .62
            d = une(d, capsula(q, V(x, alto - .02, f), V(x, alto * .5, f - .015), g * .56, rp * 1.25), .045)
            d = une(d, capsula(q, V(x, alto * .52, f - .015), V(x, .05, f + .005), rp * 1.25, rp * .92), .02)
            d = une(d, elipse(q, V(x, .028, f + .025), V(rp * 1.25, .028, rp * 1.75)), .018)
            d = une(d, capsula(q, V(x, alto - .02, t + .01), V(x, alto * .52, t + .035), g * .74, rp * 1.35), .05)
            d = une(d, capsula(q, V(x, alto * .54, t + .035), V(x, alto * .3, t - .045), rp * 1.35, rp * .95), .025)
            d = une(d, capsula(q, V(x, alto * .3, t - .045), V(x, .05, t - .025), rp * .95, rp * .9), .015)
            d = une(d, elipse(q, V(x, .028, t), V(rp * 1.25, .028, rp * 1.75)), .018)
            if gato:
                cab = V(0, .52, .37)
                d = une(d, capsula(p, V(0, .39, .2), V(0, .49, .33), .085, .062), .06)
                rabo = [V(0, .37, -.27), V(0, .45, -.4), V(0, .6, -.45), V(0, .7, -.4)]
                r0 = .03
            else:
                cab = V(0, .7, .345)
                d = une(d, capsula(p, V(0, .5, .2), V(0, .66, .31), .1, .075), .07)
                rabo = [V(0, .5, -.3), V(0, .6, -.4), V(0, .73, -.4), V(0, .8, -.32)]
                r0 = .032
        for a, b, k in zip(rabo[:-1], rabo[1:], range(3)):
            d = une(d, capsula(p, a, b, r0 * (1 - .12 * k), r0 * (.88 - .14 * k)), .03 if k == 0 else .012)
        if gato:
            d = une(d, elipse(p, cab, V(.098, .085, .09)), .035)
            d = une(d, elipse(q, cab + V(.026, -.03, .075), V(.032, .026, .03)), .02)
            d = une(d, elipse(p, cab + V(0, -.012, .1), V(.012, .01, .012)), .008)
            ore = capsula(q, cab + V(.055, .055, -.005), cab + V(.077, .145, -.012), .04, .006)
            ore = np.maximum(ore, np.abs(q[..., 2] - (cab[2] - .008)) - .02)
            d = une(d, ore, .016)
        else:
            d = une(d, elipse(p, cab, V(.086, .083, .095)), .04)
            d = une(d, capsula(p, cab + V(0, -.026, .07), cab + V(0, -.04, .185), .055, .038), .035)
            d = une(d, elipse(p, cab + V(0, -.022, .215), V(.021, .017, .017)), .008)
            ore = une(capsula(q, cab + V(.06, .055, -.02), cab + V(.098, .055, -.012), .03, .036),
                      capsula(q, cab + V(.098, .055, -.012), cab + V(.118, -.055, .018), .036, .017), .015)
            d = une(d, ore, .01)
        return d

    if gato and sentado:
        cab = V(0, .6, .1)
    else:
        cab = V(0, .52, .37) if gato else V(0, .7, .345)

    def cor(p, n, ao):
        d = V(0, -.55, -1.0)
        f = pelo(p, d, 46)
        m = fbm(p * 4)
        c = p - cab
        ax = np.abs(c[:, 0])
        if gato:
            base = mistura(V(.60, .36, .17)[None], V(.76, .52, .29)[None], passo(.3, .7, m))
            eixo = p[:, 2] * 52 + 4.5 * fbm(p * 7) - p[:, 1] * 3
            if sentado:
                eixo = p[:, 1] * 50 + p[:, 2] * 16 + 4.5 * fbm(p * 7)
            lista = passo(.35, .8, np.sin(eixo))
            lista = lista * passo(.1, .2, p[:, 1])
            testa = (c[:, 1] > .03) & (np.linalg.norm(c, axis=1) < .13)
            lista = np.where(testa, passo(.2, .7, np.sin(ax * 95)), lista)
            base = mistura(base, V(.40, .2, .09)[None], lista * .8)
            claro = np.maximum(passo(.05, .02, ax) * passo(.0, .03, -c[:, 1]) * (c[:, 2] > .03),
                               passo(.05, .015, np.abs(p[:, 0])) * (n[:, 2] > .3) * (p[:, 1] < cab[1] - .08) * (p[:, 1] > .12) * (p[:, 2] > 0))
            claro = np.maximum(claro, passo(.075, .045, p[:, 1]) * (p[:, 2] > (.03 if sentado else -9)))
            base = mistura(base, V(.88, .8, .68)[None], claro * .9)
        else:
            base = mistura(V(.58, .37, .18)[None], V(.76, .54, .3)[None], passo(.3, .7, m))
            costas = passo(.35, .85, n[:, 1])
            base = mistura(base, V(.48, .29, .14)[None], costas * .5)
            claro = np.maximum(passo(-.2, -.8, n[:, 1]) * (p[:, 1] > .25), passo(.13, .06, p[:, 1]))
            claro = np.maximum(claro, passo(.06, .02, np.abs(p[:, 0])) * (n[:, 2] > .35) * (p[:, 1] < .6) * (p[:, 1] > .3) * (p[:, 2] > 0))
            base = mistura(base, V(.87, .77, .61)[None], claro * .85)
            foc = passo(.1, .17, c[:, 2])
            base = mistura(base, V(.3, .2, .14)[None], foc * .7)
            ore = (ax > .085) & (c[:, 1] > -.09)
            base = mistura(base, V(.38, .22, .12)[None], ore * .75)
        base = base * (0.74 + 0.5 * f)[:, None]
        # focinho, olhos
        if gato:
            nz = np.linalg.norm(c - V(0, -.012, .108), axis=1) < .017
            base = mistura(base, V(.62, .32, .28)[None], nz * 1.0)
            o = np.stack([ax - .043, c[:, 1] - .012, c[:, 2] - .078], 1)
            ro = np.linalg.norm(o * V(1, 1.15, .8), axis=1)
            base = mistura(base, V(.16, .1, .07)[None], passo(.028, .023, ro))
            base = mistura(base, V(.7, .68, .25)[None], (ro < .021) * 1.0)
            base = mistura(base, V(.03, .03, .03)[None], ((ro < .02) & (np.abs(o[:, 0]) < .007)) * 1.0)
            dentro = (c[:, 1] > .075) & (n[:, 2] > .55)
            base = mistura(base, V(.72, .45, .38)[None], dentro * .6)
        else:
            nz = np.linalg.norm((c - V(0, -.02, .222)) * V(1, 1.1, 1), axis=1) < .026
            base = mistura(base, V(.05, .045, .045)[None], nz * 1.0)
            boca = np.exp(-((c[:, 1] + .056) / .005) ** 2) * (c[:, 2] > .11)
            base = mistura(base, V(.12, .08, .06)[None], boca * .8)
            o = np.stack([ax - .042, c[:, 1] - .012, c[:, 2] - .08], 1)
            ro = np.linalg.norm(o * V(1, 1.1, .7), axis=1)
            base = mistura(base, V(.06, .04, .03)[None], passo(.022, .017, ro))
            base = mistura(base, V(.8, .76, .7)[None], (np.linalg.norm(c - V(0, .02, .09) - np.stack([np.sign(c[:, 0]) * .037, c[:, 0] * 0, c[:, 0] * 0], 1), axis=1) < .006) * .9)
            col = np.exp(-(((p - V(0, .575, .25)) @ (V(0, .8, .6))) / .017) ** 4) * (np.linalg.norm(p - V(0, .58, .25), axis=1) < .16)
            base = mistura(base, V(.55, .13, .1)[None], col * 1.0)  # coleira
        return base

    caixa = ((-.3, .3), (-.02, .84), (-.52, .66))
    return sdf, cor, caixa, 4200


def _corvo(voando):
    def sdf(p):
        q = espelho(p)
        if voando:
            d = elipse(p, V(0, .3, .0), V(.085, .08, .24))
            d = une(d, capsula(p, V(0, .31, .16), V(0, .33, .27), .07, .055), .05)
            d = une(d, elipse(p, V(0, .335, .3), V(.056, .055, .065)), .03)
            d = une(d, capsula(p, V(0, .325, .345), V(0, .305, .45), .026, .006), .01)
            for x in (0, .035, .07):
                d = une(d, np.maximum(capsula(q, V(.01, .3, -.18), V(x, .3, -.45 + x * .5), .05, .022), np.abs(p[..., 1] - .3) - .013), .02)
            asa = une(capsula(q, V(.05, .33, .08), V(.3, .36, .14), .05, .035), capsula(q, V(.3, .36, .14), V(.56, .34, .02), .035, .016), .03)
            for k in range(7):
                t = k / 6
                a = V(.14 + .38 * t, .35 - .0 * t, .1 - .08 * t * t)
                b = V(.12 + .5 * t, .335, -.2 + .1 * t + (.04 if k == 6 else 0))
                pl = np.maximum(capsula(q, a, b, .055, .026), np.abs(q[..., 1] - .345) - .011)
                asa = une(asa, pl, .012)
            d = une(d, asa, .03)
            d = une(d, capsula(q, V(.03, .24, -.12), V(.035, .235, -.24), .016, .01), .02)
            return d
        d = elipse(p, V(0, .4, -.02), V(.125, .13, .25), giro_x=-.42)
        d = une(d, capsula(p, V(0, .5, .12), V(0, .64, .2), .1, .072), .07)
        d = une(d, elipse(p, V(0, .68, .225), V(.07, .067, .082)), .03)
        d = une(d, capsula(p, V(0, .675, .285), V(0, .65, .41), .033, .006), .012)
        d = une(d, np.maximum(capsula(q, V(.0, .33, -.2), V(.025, .2, -.5), .07, .03), np.abs((p[..., 1] - .27) - (p[..., 2] + .33) * .45) - .03), .04)
        d = une(d, elipse(q, V(.108, .4, -.07), V(.036, .1, .27), giro_x=-.38), .012)
        d = une(d, capsula(q, V(.06, .3, .02), V(.06, .17, .03), .045, .018), .04)
        d = une(d, capsula(q, V(.06, .18, .03), V(.06, .02, .03), .013, .011), .01)
        for x, z in [(.06, .13), (.1, .1), (.02, .1), (.06, -.03)]:
            d = une(d, capsula(q, V(.06, .016, .03), V(x, .01, z), .012, .007), .008)
        return d

    cab = V(0, .335, .3) if voando else V(0, .68, .225)

    def cor(p, n, ao):
        borda, sorte = penas(p, 15)
        if voando:
            u = np.abs(p[:, 0]) * 22 + p[:, 2] * 4
            borda = np.where(np.abs(p[:, 0]) > .1, passo(.0, .4, u - np.floor(u)), borda)
        base = mistura(V(.075, .075, .095)[None], V(.17, .18, .23)[None], np.clip(borda * .75 + .25 * sorte, 0, 1))
        base = mistura(base, V(.2, .24, .33)[None], passo(.5, .95, n[:, 1]) * .35)
        c = p - cab
        bico = c[:, 2] > .072
        base = mistura(base, V(.13, .12, .12)[None] * (0.8 + .4 * ruido(p * 50))[:, None], bico * 1.0)
        if not voando:
            base = mistura(base, V(.12, .11, .11)[None], passo(.19, .16, p[:, 1]))
        o = np.linalg.norm(np.stack([np.abs(c[:, 0]) - .053, c[:, 1] - .012, c[:, 2] - .035], 1), axis=1)
        base = mistura(base, V(.55, .5, .45)[None], (o < .017) * 1.0)
        return mistura(base, V(.02, .02, .02)[None], (o < .0125) * 1.0)

    caixa = ((-.64, .64), (.15, .46), (-.52, .5)) if voando else ((-.2, .2), (-.02, .8), (-.58, .46))
    return sdf, cor, caixa, 3200


BICHOS = {
    "bic_galinha": lambda: _ave(),
    "bic_galo": lambda: _ave(1.35, True),
    "bic_cachorro": lambda: _quadrupede(False),
    "bic_gato": lambda: _quadrupede(True),
    "bic_gato_sentado": lambda: _quadrupede(True, True),
    "bic_corvo": lambda: _corvo(False),
    "bic_corvo_voando": lambda: _corvo(True),
}


# ------------------------------------------------------------------ malha, textura e .glb
def por_partes(f, p, n=400000):
    return np.concatenate([f(p[i:i + n]) for i in range(0, len(p), n)])


def rasterizar(uv, faces, verts, normais, tam):
    pos = np.zeros((tam, tam, 3), np.float32)
    nor = np.zeros((tam, tam, 3), np.float32)
    tem = np.zeros((tam, tam), bool)
    for f in faces:
        t = uv[f] * tam - .5
        x0, y0 = np.floor(t.min(0)).astype(int).clip(0, tam - 1)
        x1, y1 = np.ceil(t.max(0)).astype(int).clip(0, tam - 1)
        xs, ys = np.meshgrid(np.arange(x0, x1 + 1), np.arange(y0, y1 + 1))
        d = (t[1, 1] - t[2, 1]) * (t[0, 0] - t[2, 0]) + (t[2, 0] - t[1, 0]) * (t[0, 1] - t[2, 1])
        if abs(d) < 1e-9:
            continue
        a = ((t[1, 1] - t[2, 1]) * (xs - t[2, 0]) + (t[2, 0] - t[1, 0]) * (ys - t[2, 1])) / d
        b = ((t[2, 1] - t[0, 1]) * (xs - t[2, 0]) + (t[0, 0] - t[2, 0]) * (ys - t[2, 1])) / d
        c = 1 - a - b
        ok = (a > -.02) & (b > -.02) & (c > -.02)
        w = np.stack([a[ok], b[ok], c[ok]], 1)
        pos[ys[ok], xs[ok]] = w @ verts[f]
        nor[ys[ok], xs[ok]] = w @ normais[f]
        tem[ys[ok], xs[ok]] = True
    return pos, nor, tem


def fazer(nome, pasta):
    sdf, cor, caixa, tris = BICHOS[nome]()
    passo_g = max(b - a for a, b in caixa) / 190
    eixos = [np.arange(a, b + passo_g, passo_g, dtype=np.float32) for a, b in caixa]
    grade = np.stack(np.meshgrid(*eixos, indexing="ij"), -1)
    vol = por_partes(sdf, grade.reshape(-1, 3)).reshape(grade.shape[:3])
    v, f, _, _ = marching_cubes(vol, 0.0, spacing=(passo_g,) * 3)
    v = (v + np.array([e[0] for e in eixos])).astype(np.float32)
    partes = trimesh.Trimesh(v, f, process=True)
    v, f = fast_simplification.simplify(partes.vertices.astype(np.float32), partes.faces, target_count=tris)
    m = trimesh.Trimesh(v, f, process=True)
    if m.volume < 0:
        m.invert()
    normais = m.vertex_normals.astype(np.float32)
    vm, idx, uv = xatlas.parametrize(m.vertices.astype(np.float32), m.faces.astype(np.uint32))
    vs, ns = m.vertices[vm].astype(np.float32), normais[vm]
    pos, nor, tem = rasterizar(uv, idx, vs, ns, TEX)
    p = pos[tem]
    n = nor[tem] / np.maximum(np.linalg.norm(nor[tem], axis=1, keepdims=True), 1e-6)
    # sombra pintada nos vincos: o quanto a superfície "se fecha" a poucos centímetros
    ao = np.ones(len(p), np.float32)
    for h, peso in ((.02, .35), (.05, .35), (.1, .3)):
        ao -= peso * np.clip(1 - por_partes(sdf, p + n * h) / h, 0, 1)
    c = cor(p, n, ao)
    c = c * (0.5 + 0.5 * np.clip(ao, 0, 1))[:, None]
    # luz de cima suave e pinceladas largas, como nos outros modelos pintados
    c = c * (0.86 + 0.16 * n[:, 1:2]) * (0.9 + 0.2 * fbm(p * 11))[:, None]
    img = np.zeros((TEX, TEX, 3), np.float32)
    img[tem] = np.clip(c, 0, 1)
    ii = distance_transform_edt(~tem, return_distances=False, return_indices=True)
    img = img[ii[0], ii[1]]
    im = Image.fromarray((img * 255).astype(np.uint8))
    minimo, maximo = vs.min(0), vs.max(0)
    esc = 1.0 / (maximo - minimo).max()
    vs = (vs - V(0, minimo[1], (minimo[2] + maximo[2]) / 2)) * esc
    mat = trimesh.visual.material.PBRMaterial(name=nome, baseColorTexture=im, metallicFactor=0.0, roughnessFactor=0.9)
    uv_g = np.stack([uv[:, 0], 1 - uv[:, 1]], 1)  # trimesh inverte o V ao gravar
    saida = trimesh.Trimesh(vs, idx, vertex_normals=ns, visual=trimesh.visual.TextureVisuals(uv=uv_g, material=mat), process=False)
    trimesh.Scene({nome: saida}).export(Path(pasta) / f"{nome}.glb")
    print(f"{nome}: {len(idx)} tri, caixa {np.round((maximo - minimo) * esc, 3)}")
    return saida, im


if __name__ == "__main__":
    pasta = Path(sys.argv[1] if len(sys.argv) > 1 else "assets/modelos/tripo")
    pasta.mkdir(parents=True, exist_ok=True)
    for nome in (sys.argv[2:] or BICHOS):
        fazer(nome, pasta)
