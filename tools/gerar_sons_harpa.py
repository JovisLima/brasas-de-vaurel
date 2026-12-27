"""Sons da harpa do Bardo, feitos por conta (sem gravação): cordas de Karplus-Strong num tampo de madeira, com um pouco
de sala. Sai sempre o mesmo resultado.
  python3 tools/gerar_sons_harpa.py assets/sons        (precisa de numpy e ffmpeg)
harpa_c/d/e_1..2  os acordes C, D e E (maiores), dedilhados de baixo para cima
harpa_ataque, harpa_cura, harpa_defesa  a Harmonia que os três acordes fecham
"""
import subprocess
import sys

import numpy as np

TAXA = 44100
NOTAS = {n: i for i, n in enumerate(["C", "C#", "D", "D#", "E", "F", "F#", "G", "G#", "A", "A#", "B"])}


def hz(nome):
    return 440.0 * 2 ** ((NOTAS[nome[:-1]] + 12 * (int(nome[-1]) + 1) - 69) / 12)


def some(x, dura):
    n = min(len(x), int(dura * TAXA))
    x[-n:] *= 0.5 + 0.5 * np.cos(np.linspace(0, np.pi, n))
    return x


def corda(f, dura, forca, sorte, brilho=0.5):
    """Corda pinçada: ruído curto dando voltas num atraso, cada volta mais abafada."""
    n = int(dura * TAXA)
    atraso = TAXA / f - 0.5
    m = int(atraso)
    frac = atraso - m
    x = sorte.uniform(-1, 1, m + 1)
    # dedo macio: o ataque sem os agudos mais ásperos; pinçada a um quinto da corda
    for _ in range(int(3 + 5 * (1 - brilho))):
        x = 0.5 * (x + np.roll(x, 1))
    x -= np.roll(x, max(1, m // 5))
    x -= x.mean()
    x /= np.abs(x).max() + 1e-9
    cai = 0.5 ** (1.0 / (f * (0.5 * (220.0 / f) ** 0.4)))  # meia-vida em segundos, menor nas agudas
    sai = np.zeros(n + m + 2)
    sai[:m + 1] = x
    bloco = m - 1
    i = m + 1
    while i < len(sai):
        j = min(i + bloco, len(sai))
        k = np.arange(i, j)
        a = sai[k - m]
        b = sai[k - m - 1]
        sai[i:j] = cai * ((1 - frac) * a + frac * b) * 0.5 + cai * 0.5 * ((1 - frac) * sai[k - m - 1] + frac * sai[np.maximum(k - m - 2, 0)])
        i = j
    sai = sai[:n]
    return some(sai, 0.4) * forca


def tampo(x):
    """Caixa de madeira: três ressonâncias largas somadas ao som das cordas."""
    f = np.fft.rfftfreq(len(x) * 2, 1 / TAXA)
    e = np.fft.rfft(x, len(x) * 2)
    g = np.ones_like(f)
    for c, l, q in [(190, 70, 0.9), (430, 130, 0.5), (2600, 1500, 0.35)]:
        g += q * np.exp(-((f - c) / l) ** 2)
    g *= 1 / (1 + (f / 9000) ** 4) * (1 - np.exp(-(f / 70) ** 2))
    return np.fft.irfft(e * g)[:len(x)]


def sala(x, molhado, dura, sorte):
    n = int(dura * TAXA)
    t = np.arange(n) / TAXA
    r = sorte.normal(0, 1, n) * np.exp(-t * 6.0 / dura) * (1 - np.exp(-t / 0.012))
    r = np.convolve(r, np.ones(5) / 5, "same")
    r /= np.sqrt((r ** 2).sum())
    y = np.zeros(len(x) + n)
    y[:len(x)] = x
    m = 1 << (len(y) + n - 1).bit_length()
    c = np.fft.irfft(np.fft.rfft(x, m) * np.fft.rfft(r, m), m)[:len(y)]
    return y + molhado * c


def monta(toques, total, sorte, molhado=0.28, cauda=0.9):
    """toques: [segundo, nota, força, brilho]"""
    y = np.zeros(int(total * TAXA))
    for t, nota, forca, brilho in toques:
        i = int(t * TAXA)
        c = corda(hz(nota), total - t, forca, sorte, brilho)
        y[i:i + len(c)] += c[:len(y) - i]
    return sala(tampo(y), molhado, cauda, sorte)


def dedilha(notas, passo, sorte, t0=0.0, forca=1.0, brilho=0.6):
    return [[t0 + passo * i + sorte.uniform(0, 0.004), n, forca * (0.8 + 0.2 * i / len(notas)), brilho] for i, n in enumerate(notas)]


def soma(y, z, t, v):
    i = int(t * TAXA)
    r = np.zeros(max(len(y), i + len(z)))
    r[:len(y)] = y
    r[i:i + len(z)] += z * v
    return r


def tambor(f, dura):
    t = np.arange(int(dura * TAXA)) / TAXA
    return np.sin(2 * np.pi * (f * t + f * 0.9 * 0.05 * (1 - np.exp(-t / 0.05)))) * np.exp(-t / (dura * 0.22))


def sino(f, dura):
    t = np.arange(int(dura * TAXA)) / TAXA
    y = sum(a * np.sin(2 * np.pi * f * p * t) * np.exp(-t / (dura * d)) for p, a, d in [(1, 1, 0.4), (2.0, 0.6, 0.3), (2.76, 0.4, 0.18), (5.4, 0.2, 0.08)])
    return some(y * (1 - np.exp(-t / 0.004)), 0.6)


def grava(pasta, nome, y, pico):
    y = y / np.abs(y).max() * pico
    fim = np.nonzero(np.abs(y) > 0.0015)[0][-1] + 1
    y = some(y[:fim], 0.25)
    cru = (y * 32767).astype("<i2").tobytes()
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-f", "s16le", "-ar", str(TAXA), "-ac", "1", "-i", "-", "-c:a", "libvorbis", "-q:a", "5",
                    "-map_metadata", "-1", "-fflags", "+bitexact", "-flags:a", "+bitexact", f"{pasta}/{nome}.ogg"], input=cru, check=True)
    print(nome, round(len(y) / TAXA, 2), "s")


ACORDES = {"c": ["C3", "G3", "C4", "E4", "G4", "C5"], "d": ["D3", "A3", "D4", "F#4", "A4", "D5"], "e": ["E3", "B3", "E4", "G#4", "B4", "E5"]}


def main():
    pasta = sys.argv[1]
    for k, (letra, notas) in enumerate(ACORDES.items()):
        for v in (1, 2):
            sorte = np.random.default_rng(100 * k + v)
            t = dedilha(notas if v == 1 else notas[1:] + [notas[2][:-1] + "5"], 0.02, sorte, 0.0, 1.0, 0.62)
            grava(pasta, f"harpa_{letra}_{v}", monta(t, 1.7, sorte), 0.8)
    sorte = np.random.default_rng(7)
    # ataque: subida rápida em mi maior e a pancada do tambor no fim
    sobe = ["E3", "B3", "E4", "G#4", "B4", "E5", "G#5", "B5"]
    y = monta(dedilha(sobe, 0.035, sorte, 0.0, 0.9, 0.85) + dedilha(["E3", "B3", "E4", "B4", "E5"], 0.006, sorte, 0.36, 1.25, 0.95), 2.2, sorte, 0.32, 1.1)
    y = soma(y, tambor(74, 0.9), 0.36, 0.95 * np.abs(y).max())
    grava(pasta, "harpa_ataque_1", y, 0.88)
    # cura: glissando manso em ré com nona, e um sininho
    sobe = ["D4", "E4", "F#4", "A4", "B4", "D5", "E5", "F#5", "A5"]
    y = monta(dedilha(["D3", "A3"], 0.03, sorte, 0.0, 0.8, 0.3) + dedilha(sobe, 0.062, sorte, 0.04, 0.72, 0.4), 2.8, sorte, 0.45, 1.6)
    y = soma(y, sino(hz("D6"), 1.8), 0.62, 0.1 * np.abs(y).max())
    grava(pasta, "harpa_cura_1", y, 0.8)
    # defesa: dó, ré e mi em bloco, como um portão que se fecha, e o sino grave por baixo
    y = monta(dedilha(["C3", "G3", "C4", "E4"], 0.004, sorte, 0.0, 0.7, 0.5) + dedilha(["D3", "A3", "D4", "F#4"], 0.004, sorte, 0.15, 0.8, 0.55)
              + dedilha(["E3", "B3", "E4", "G#4", "B4"], 0.005, sorte, 0.3, 1.25, 0.6), 2.4, sorte, 0.34, 1.3)
    y = soma(y, sino(hz("E4"), 2.2), 0.3, 0.3 * np.abs(y).max())
    grava(pasta, "harpa_defesa_1", y, 0.86)


main()
