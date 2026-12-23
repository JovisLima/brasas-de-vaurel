#!/usr/bin/env python3
"""Monta assets/cinematica/abertura.ogg: a trilha única da cinemática de abertura.

Corta e mistura músicas e sons que já estão no jogo (todos CC0, ver CREDITOS.md de assets/musica e
assets/sons) com sinos, graves e estrondos sintetizados aqui, no tempo exato das cenas de
scripts/cinematica.gd. Mudou "dura" de alguma cena lá? Ajuste DURA abaixo e rode de novo:

    python3 tools/cinematica/trilha.py      (precisa de numpy e ffmpeg)
"""
import pathlib
import subprocess
import numpy as np

RAIZ = pathlib.Path(__file__).resolve().parents[2]
SAIDA = RAIZ / "assets/cinematica/abertura.ogg"
TAXA = 44100
DURA = [9.0, 7.0, 8.5, 9.5, 8.5, 8.5, 8.5, 14.0]  # segundos de cada cena, igual a CENAS em cinematica.gd
QUADROS = [0.35, 1.95, 3.55]  # entrada de cada colosso na página em quadrinhos
LOGO = 7.0  # segundo do logotipo dentro da última cena
C = [sum(DURA[:i]) for i in range(len(DURA) + 1)]  # começo de cada cena
FIM = C[-1]
sorte = np.random.default_rng(7)
mesa = np.zeros((int((FIM + 1.5) * TAXA), 2), np.float32)
sala = np.zeros_like(mesa)  # o que vai para a reverberação


def ler(caminho, de=0.0, dura=None, tom=1.0):
    """Trecho em estéreo; tom < 1 toca mais grave e mais lento."""
    cmd = ["ffmpeg", "-v", "error", "-ss", str(de)]
    if dura:
        cmd += ["-t", str(dura)]
    cmd += ["-i", str(RAIZ / "assets" / caminho), "-af", f"asetrate={int(TAXA * tom)},aresample={TAXA}" if tom != 1.0 else "anull",
            "-ac", "2", "-ar", str(TAXA), "-f", "f32le", "-"]
    if tom != 1.0:  # iguala a taxa antes de mudar o tom
        cmd[cmd.index("-af") + 1] = f"aresample={TAXA}," + cmd[cmd.index("-af") + 1]
    return np.frombuffer(subprocess.run(cmd, check=True, capture_output=True).stdout, np.float32).reshape(-1, 2).copy()


def por(som, em, db=0.0, entra=0.0, sai=0.0, eco=0.0):
    if som.ndim == 1:
        som = np.stack([som, som], 1)
    som = som.astype(np.float32) * 10 ** (db / 20)
    n = len(som)
    if entra:
        k = min(n, int(entra * TAXA))
        som[:k] *= (np.linspace(0, 1, k, dtype=np.float32) ** 1.5)[:, None]
    if sai:
        k = min(n, int(sai * TAXA))
        som[-k:] *= (np.linspace(1, 0, k, dtype=np.float32) ** 1.5)[:, None]
    i = int(em * TAXA)
    n = min(n, len(mesa) - i)
    mesa[i:i + n] += som[:n]
    if eco:
        sala[i:i + n] += som[:n] * eco


def tempo(s):
    return np.arange(int(s * TAXA), dtype=np.float32) / TAXA


def filtrar(x, corte, alto=False):
    f = np.fft.rfft(x)
    hz = np.fft.rfftfreq(len(x), 1 / TAXA)
    g = 1 / np.sqrt(1 + (hz / corte) ** 4)
    return np.fft.irfft(f * ((1 - g) if alto else g), len(x)).astype(np.float32)


def sino(base, dura=6.0, rachado=False):
    """Sino grande por soma de parciais; rachado = parciais desafinadas que batem entre si."""
    t = tempo(dura)
    s = np.zeros_like(t)
    for r, a, d in [(0.5, .5, 1.0), (1, 1, .85), (1.19, .7, .6), (1.5, .4, .5), (2, .8, .42), (2.51, .3, .3), (2.67, .28, .28), (3.01, .3, .22), (4.17, .2, .14), (5.43, .14, .09), (6.8, .1, .06)]:
        q = r * (1 + sorte.uniform(-.035, .035)) if rachado else r
        for desvio in (0.0, 0.7 if not rachado else 5.0):
            s += a * .5 * np.exp(-t / (d * dura * .35)) * np.sin(2 * np.pi * (base * q + desvio) * t + sorte.uniform(0, 6))
    batida = filtrar(sorte.standard_normal(len(t)).astype(np.float32), 2500) * np.exp(-t / .02)
    return (s * np.minimum(t / .004, 1) + batida * .6) * .28


def estrondo(dura=3.0, grave=48.0):
    t = tempo(dura)
    corpo = np.sin(2 * np.pi * (grave * t + 26 * (1 - np.exp(-t / .09)) * .09 * 10)) * np.exp(-t / (dura * .22))
    p = filtrar(sorte.standard_normal(len(t)).astype(np.float32), 240) * np.exp(-t / (dura * .18)) * 5
    return np.tanh((corpo * 1.2 + p) * 1.3) * .75


def estilhacos(dura=1.6):
    t = tempo(dura)
    x = filtrar(sorte.standard_normal(len(t)).astype(np.float32), 1800, True) * np.exp(-t / .16)
    for _ in range(40):
        i = int(abs(sorte.normal(0, .5)) * TAXA)
        n = min(len(t) - i, int(.25 * TAXA))
        if n > 0:
            tt = t[:n]
            x[i:i + n] += np.sin(2 * np.pi * sorte.uniform(900, 4200) * tt) * np.exp(-tt / .05) * sorte.uniform(.1, .35)
    return x * .5


def zumbido(dura, notas, corte=300):
    t = tempo(dura)
    s = np.zeros_like(t)
    for n in notas:
        for d in (-.35, .0, .4):
            s += np.sin(2 * np.pi * (n + d) * t) + .4 * np.sin(4 * np.pi * (n + d) * t) + .2 * np.sin(6 * np.pi * (n + d) * t)
    s *= .75 + .25 * np.sin(2 * np.pi * .13 * t)
    s += filtrar(sorte.standard_normal(len(t)).astype(np.float32), corte) * 2
    return s / len(notas) * .09


def subida(dura):
    t = tempo(dura)
    x = filtrar(sorte.standard_normal(len(t)).astype(np.float32), 3000)
    return x * (t / dura) ** 3 * .9


# 1. O Sino-Mãe: música calma e duas badaladas inteiras (sol, a nota da música do dia)
por(ler("musica/dia.ogg", 0, C[1]), 0, 9, .3, .08, .25)
por(sino(98.0, 8), .5, -2, eco=.6)
por(sino(98.0, 7), 4.6, -5, eco=.6)
por(ler("sons/amb_passaros.ogg", 0, 9) if (RAIZ / "assets/sons/amb_passaros.ogg").exists() else np.zeros(10, np.float32), 0, -20, 1, 1)

# 2. A rachadura: a música corta no estouro, junto do clarão que abre a cena
b = C[1]
por(subida(1.4), b - 1.4, -6)
por(estrondo(4.5, 40), b, 3, eco=.7)
por(estilhacos(), b, -3, eco=.8)
por(sino(92.0, 6, True), b, 1, eco=.9)
por(ler("sons/estrondo.ogg", tom=.5), b + .05, 3, eco=.5)
for k, d in enumerate([1.5, 2.3, 2.9, 3.9]):  # os pedaços caindo longe
    por(estrondo(1.8, 55 - 4 * k), b + d, -11 - 1.5 * k, eco=.9)
por(zumbido(7.5, [49.0, 58.3]), b + .6, -2, 2.0, 2.5)

# 3. A névoa: tema da noite, vento e sussurros
por(ler("musica/noite.ogg", 53.5, DURA[2] + 1.4), C[2] - .4, 1, 1.2, 1.2, .1)
por(ler("sons/amb_vento.ogg", 2, 18), C[1] + 1.6, -5, 2, 3)
for k, d in enumerate([1.4, 3.1, 4.4, 5.9, 7.0]):
    por(ler("sons/sombra_%d.ogg" % (k % 2 + 1), tom=.6 - .04 * k), C[2] + d, -5, eco=.9)

# 4. Os colossos: tambores e uma pancada por quadro
por(np.concatenate([ler("musica/tambores.ogg")] * 2)[:int((DURA[3] + .2) * TAXA)], C[3], 0, .05, 1.0, .1)
por(zumbido(DURA[3] + .5, [43.65, 49.0]), C[3], 0, .3, 1)
for k, q in enumerate(QUADROS):
    q += .26
    por(estrondo(2.6, 50 - 5 * k), C[3] + q, 2, eco=.6)
    por(ler("sons/colosso_%d.ogg" % (k + 1), tom=.62), C[3] + q + .12, 5, eco=.8)
por(subida(1.3), C[4] - 1.7, -12, sai=.3)

# 5 e 6. O estilhaço e a vila: a música da primeira cena volta, agora mais cheia
por(ler("musica/dia.ogg", 54, DURA[4] + DURA[5] + .5), C[4], 6.5, 1.5, 1.2, .25)
por(ler("sons/amb_fogo.ogg", 3, 9), C[4], -12, 1.5, 2)
for d in [1.2, 1.9, 2.6, 4.2, 4.9, 5.6]:
    por(ler("sons/forja.ogg", tom=1.0 - .02 * (d % 1)), C[5] + d, -13, eco=.5)
por(sino(196.0, 6), C[5] + 6.6, -8, eco=.6)

# 7. O Silêncio: quase nada. Um grave, um coração e o vento
por(zumbido(DURA[6] + .8, [36.7, 38.9]), C[6] - .3, 3, 1.5, .5)
por(ler("sons/amb_vento.ogg", 20, 9), C[6], -11, 1.5, 1)
for d in np.arange(1.0, 7.6, 1.35):
    por(estrondo(.7, 42), C[6] + d, -9)
    por(estrondo(.6, 38), C[6] + d + .28, -13)
por(ler("sons/monstro_1.ogg", tom=.35), C[6] + 5.0, -4, eco=1)

# 8. O viajante: orquestra, e a parte forte dela entra com o logotipo e a badalada
por(ler("musica/colosso_eco.ogg", 18 - LOGO, DURA[7] + 1.0), C[7], 6, 1.5, 3.2, .12)
m = C[7] + LOGO
por(subida(1.6), m - 1.6, -9)
por(estrondo(4, 44), m, 0, eco=.6)
por(sino(130.8, 8), m, 1, eco=.7)
por(sino(130.8, 5), m + 4.2, -4, eco=.7)

# reverberação de vale: ruído que some, por convolução
t = tempo(3.2)
resposta = np.stack([filtrar(sorte.standard_normal(len(t)).astype(np.float32), 3500) * np.exp(-t / .75) for _ in range(2)], 1) * .02
n = len(sala) + len(resposta)
for lado in range(2):
    mesa[:, lado] += np.fft.irfft(np.fft.rfft(sala[:, lado], n) * np.fft.rfft(resposta[:, lado], n), n)[:len(mesa)].astype(np.float32) * .5
mesa = np.tanh(mesa / max(1.0, np.abs(mesa).max() / 1.6))
k = int(1.2 * TAXA)
mesa[-k:] *= np.linspace(1, 0, k, dtype=np.float32)[:, None]
SAIDA.parent.mkdir(parents=True, exist_ok=True)
subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "f32le", "-ar", str(TAXA), "-ac", "2", "-i", "-", "-af", "loudnorm=I=-16:TP=-1.5:LRA=14",
                "-ar", str(TAXA), "-c:a", "libvorbis", "-q:a", "4", str(SAIDA)], input=mesa.astype(np.float32).tobytes(), check=True)
print("trilha: %.1f s em %s" % (FIM, SAIDA))
