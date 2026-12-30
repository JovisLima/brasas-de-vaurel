"""As duas peças das pistas da história (scripts/pistas.gd), feitas na conta, sem gravação nem imagem de fora:
- assets/sons/sino_fundo.ogg: o sino que toca debaixo da névoa, duas badaladas graves e longas, abafadas pela distância;
- assets/interface/vitrine/pedaco_bronze.png e icones/pedaco_bronze.png: o pedaço de bronze que o Tobias vende, no aro
  de cobre das outras figuras da vitrine.
Uso: python3 tools/pistas_dlc.py  (na raiz do projeto; precisa de numpy, Pillow e ffmpeg)"""
import subprocess
import tempfile
import wave

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

TAXA = 44100


def badalada(dur, nota, forca, rng):
    t = np.arange(int(dur * TAXA)) / TAXA
    s = np.zeros_like(t)
    # parciais de um sino de verdade: (vezes a nota, volume, quanto dura); as de cima morrem logo e a névoa já as comeu
    for vezes, vol, cauda in [(0.5, 0.55, 5.2), (1.0, 1.0, 3.6), (1.2, 0.62, 3.0), (1.5, 0.3, 2.0), (2.0, 0.4, 1.7),
                              (2.67, 0.12, 0.9), (3.0, 0.08, 0.7)]:
        for d in (-0.35, 0.35):  # dois tons quase iguais: o bronze torto que ondula
            s += 0.5 * vol * np.exp(-t / cauda) * np.sin(2 * np.pi * (nota * vezes + d) * t + rng.uniform(0, 6.28))
    return forca * s * (1 - np.exp(-t / 0.035))


def sino():
    rng = np.random.default_rng(7)
    total = np.zeros(int(13.0 * TAXA))
    for quando, forca in [(0.1, 1.0), (4.6, 0.6)]:
        i = int(quando * TAXA)
        b = badalada(13.0 - quando - 0.01, 185.0, forca, rng)
        total[i:i + len(b)] += b
    # o vale de névoa: um eco comprido e escuro
    n = int(3.2 * TAXA)
    eco = rng.normal(size=n) * np.exp(-np.arange(n) / TAXA / 0.9)
    f = np.fft.rfftfreq(len(total) + n, 1 / TAXA)
    molhado = np.fft.irfft(np.fft.rfft(total, len(total) + n) * np.fft.rfft(eco, len(total) + n) / (1 + (f / 700.0) ** 2))
    molhado = molhado[:len(total)]
    s = total / np.abs(total).max() * 0.6 + molhado / np.abs(molhado).max() * 0.55
    s *= np.clip((len(s) - np.arange(len(s))) / (2.5 * TAXA), 0, 1)
    s = s / np.abs(s).max() * 0.8
    with tempfile.NamedTemporaryFile(suffix=".wav") as arq:
        with wave.open(arq.name, "wb") as w:
            w.setnchannels(1)
            w.setsampwidth(2)
            w.setframerate(TAXA)
            w.writeframes((s * 32767).astype("<i2").tobytes())
        subprocess.run(["ffmpeg", "-loglevel", "error", "-y", "-i", arq.name, "-c:a", "libvorbis", "-q:a", "4",
                        "-fflags", "+bitexact", "assets/sons/sino_fundo.ogg"], check=True)


def ruido(n, casas, rng):
    m = Image.fromarray(rng.integers(0, 256, (casas, casas), dtype=np.uint8))
    return np.asarray(m.resize((n, n), Image.BICUBIC), dtype=np.float32) / 255.0


def borrar(a, r):
    lo, hi = float(a.min()), float(a.max())
    im = Image.fromarray(np.uint8((a - lo) / (hi - lo + 1e-6) * 255)).filter(ImageFilter.GaussianBlur(r))
    return np.asarray(im, dtype=np.float32) / 255.0 * (hi - lo) + lo


def bronze():
    n = 896
    rng = np.random.default_rng(21)
    y, x = np.mgrid[0:n, 0:n].astype(np.float32) / n
    # tombado no quadro, como coisa quebrada: (u, v) é o lugar no sino em pé
    giro = np.deg2rad(-24)
    u = 0.5 + (x - 0.5) * np.cos(giro) + (y - 0.5) * np.sin(giro)
    v = 0.5 - (x - 0.5) * np.sin(giro) + (y - 0.5) * np.cos(giro)
    # um pedaço da boca do sino: a borda de baixo é a boca, lisa e curva; o resto é quebrado, sem dois lados iguais
    boca = [(0.14, 0.655), (0.25, 0.715), (0.38, 0.75), (0.52, 0.755), (0.65, 0.73), (0.745, 0.69)]
    quebra = [(0.755, 0.645), (0.725, 0.60), (0.745, 0.54), (0.70, 0.50), (0.715, 0.41), (0.69, 0.33), (0.705, 0.25), (0.665, 0.215),
              (0.62, 0.235), (0.575, 0.205), (0.545, 0.265), (0.49, 0.30), (0.48, 0.355), (0.41, 0.39), (0.365, 0.45), (0.30, 0.465),
              (0.27, 0.53), (0.195, 0.565), (0.185, 0.615)]
    c, s = np.cos(giro), np.sin(giro)
    m = Image.new("L", (n, n), 0)
    ImageDraw.Draw(m).polygon([((0.5 + (a - 0.5) * c - (b - 0.5) * s) * n, (0.5 + (a - 0.5) * s + (b - 0.5) * c) * n)
                               for a, b in boca + quebra], fill=255)
    m = m.filter(ImageFilter.GaussianBlur(3))
    forma = np.clip((np.asarray(m, dtype=np.float32) / 255 - 0.42) * 6, 0, 1)
    # relevo: a curva do sino, a beira grossa da boca, dois filetes e a onda gravada no meio
    fundo = (v - 0.665) + 0.7 * (u - 0.46) ** 2
    alto = 0.16 * np.sqrt(np.clip(1 - ((u - 0.45) / 0.40) ** 2, 0, 1))
    alto += 0.016 * np.exp(-((fundo - 0.045) / 0.035) ** 2)
    for f in (-0.035, -0.06, -0.25):
        alto += 0.007 * np.exp(-((fundo - f) / 0.008) ** 2)
    onda = np.abs(fundo + 0.155 + 0.03 * np.sin(u * 40))
    alto -= 0.008 * np.exp(-(onda / 0.009) ** 2)
    onda2 = np.abs(fundo + 0.105 + 0.015 * np.sin(u * 40 + 0.8))
    alto -= 0.005 * np.exp(-(onda2 / 0.006) ** 2)
    alto += 0.007 * ruido(n, 14, rng) + 0.0016 * ruido(n, 80, rng)
    alto += 0.05 * (borrar(forma, 9) - 1)  # a beira quebrada cai
    gy, gx = np.gradient(alto * n)
    nz = 1 / np.sqrt(gx ** 2 + gy ** 2 + 1)
    nx, ny = -gx * nz, -gy * nz
    luz = np.clip(-0.55 * nx - 0.6 * ny + 0.58 * nz, 0, 1)
    brilho = np.clip(-0.38 * nx - 0.42 * ny + 0.82 * nz, 0, 1) ** 26
    contra = np.clip(0.8 * nx + 0.35 * ny + 0.1, 0, 1) ** 2
    fatia = np.clip(np.roll(forma, (15, 13), (0, 1)) - forma, 0, 1)[..., None]  # a grossura do bronze, na quebra
    # bronze escuro com azinhavre onde a água do fundo parou
    verde = np.clip((0.6 * ruido(n, 9, rng) + 0.4 * ruido(n, 40, rng) + 0.55 * np.exp(-(onda / 0.02) ** 2) - 0.5) * 3.2, 0, 1) * 0.85
    cor = np.array([0.66, 0.40, 0.17]) * (1 - verde[..., None]) + np.array([0.20, 0.45, 0.40]) * verde[..., None]
    img = cor * (0.10 + 1.15 * luz[..., None]) + np.array([1.0, 0.80, 0.48]) * (brilho * (1 - 0.6 * verde))[..., None] * 0.6
    img += np.array([0.22, 0.42, 0.52]) * contra[..., None] * 0.55
    # o quadro das outras figuras: fundo escuro e aro de cobre (o do fragmento de escama)
    aro = Image.open("assets/interface/vitrine/escama.png").convert("RGBA").resize((n, n), Image.LANCZOS)
    a = np.asarray(aro, dtype=np.float32) / 255
    r = np.hypot(x - 0.5, y - 0.5)
    dentro = np.clip((0.437 - r) * 90, 0, 1)[..., None]
    fundo_cor = np.array([0.075, 0.055, 0.045]) + np.array([0.05, 0.09, 0.10]) * np.exp(-(r / 0.24) ** 2)[..., None]
    sombra = borrar(np.roll(forma, (22, 14), (0, 1)), 16)[..., None]
    miolo = fundo_cor * (1 - 0.7 * sombra)
    grossura = np.array([0.30, 0.155, 0.065]) * (0.55 + 0.7 * ruido(n, 60, rng))[..., None]
    miolo = miolo * (1 - fatia) + grossura * fatia
    miolo = miolo * (1 - forma[..., None]) + np.clip(img, 0, 1) * forma[..., None]
    rgb = a[..., :3] * (1 - dentro) + miolo * dentro
    alfa = np.maximum(a[..., 3:], dentro)
    fim = Image.fromarray(np.uint8(np.clip(np.concatenate([rgb, alfa], 2), 0, 1) * 255), "RGBA")
    fim.resize((224, 224), Image.LANCZOS).save("assets/interface/vitrine/pedaco_bronze.png")
    fim.resize((64, 64), Image.LANCZOS).save("assets/interface/icones/pedaco_bronze.png")


if __name__ == "__main__":
    sino()
    bronze()
