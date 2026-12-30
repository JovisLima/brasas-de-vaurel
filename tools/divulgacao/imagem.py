"""Quadros dos vídeos curtos: lê as tomadas gravadas no jogo, escreve por cima e devolve cada quadro pronto (1080x1920).
Usado por montar.py."""
import glob
import json
import math
import os

import numpy as np
from PIL import Image, ImageChops, ImageDraw, ImageFilter, ImageFont

RAIZ = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
L, A, FPS = 1080, 1920, 60
MEIO = L // 2
# O texto fica entre y 208 e 1500 e entre x 130 e 950: fora disso os botões do TikTok e do Shorts passam por cima.
TOPO = 208
LARGURA = 820
CREME = ((255, 248, 228), (246, 212, 154))
BRASA = ((255, 226, 150), (242, 112, 44))
NOITE = (24, 10, 16)


class Tomada:
    """Uma pasta gravada por tests/videos_divulgacao.tscn: os quadros e, em `eventos`, o que o jogo tocou e quando."""

    def __init__(self, pasta, nome):
        self.nome = nome
        self.quadros = sorted(glob.glob(os.path.join(pasta, nome, "*.jpg")))
        if not self.quadros:
            raise SystemExit("falta a tomada " + nome)
        d = json.load(open(os.path.join(pasta, nome, "tomada.json"), encoding="utf-8"))
        self.fps, self.dur, self.eventos = d["fps"], d["dur"], d["eventos"]
        self._ultimo = (-1, None)

    def quando(self, nome, n=0):
        """Hora (s) da n-ésima vez em que o jogo tocou o som ou marcou o instante `nome`."""
        ts = [e["t"] for e in self.eventos if e.get("marca", e.get("som", "")).startswith(nome)]
        if len(ts) <= n:
            raise SystemExit("%s: o som %s não tocou %d vezes" % (self.nome, nome, n + 1))
        return ts[n]

    def em(self, t):
        i = min(max(int(t * self.fps + 1e-6), 0), len(self.quadros) - 1)
        if self._ultimo[0] != i:
            im = Image.open(self.quadros[i]).convert("RGB")
            self._ultimo = (i, im if im.size == (L, A) else im.resize((L, A), Image.BICUBIC))
        return self._ultimo[1]


# ------------------------------------------------------------------ letras

def fonte(tam, peso=800):
    f = ImageFont.truetype(os.path.join(RAIZ, "assets/fontes/Cinzel.ttf"), tam)
    f.set_variation_by_axes([peso])
    return f


def _avancos(texto, f, espaco):
    """Onde começa cada letra, com o par ajustado e um respiro a mais entre elas."""
    x, xs = 0.0, []
    for i, c in enumerate(texto):
        xs.append(x)
        par = f.getlength(texto[i:i + 2]) - f.getlength(texto[i + 1:i + 2]) if i + 1 < len(texto) else f.getlength(c)
        x += par + espaco
    return xs, x - espaco


def cabe(texto, tam, largura=LARGURA, peso=800, espaco=0.02):
    while _avancos(texto, fonte(tam, peso), tam * espaco)[1] > largura:
        tam -= 1
    return tam


def letras(texto, tam, cores=CREME, peso=800, espaco=0.02, halo=1.0):
    """Uma linha pronta para colar: degradê de cima para baixo, contorno fino e um halo escuro que a solta do fundo."""
    f = fonte(tam, peso)
    xs, larg = _avancos(texto, f, tam * espaco)
    sobe, desce = f.getmetrics()
    m = int(tam * 0.55) + 8
    w, h = int(larg) + 2 * m, sobe + desce + 2 * m
    w, h = w + w % 2, h + h % 2
    corpo, borda = Image.new("L", (w, h)), Image.new("L", (w, h))
    dc, db = ImageDraw.Draw(corpo), ImageDraw.Draw(borda)
    traco = max(2, round(tam * 0.028))
    for c, x in zip(texto, xs):
        dc.text((m + x, m), c, 255, f)
        db.text((m + x, m), c, 255, f, stroke_width=traco)
    y0, y1 = m + sobe - 0.7 * tam, m + sobe
    k = np.clip((np.arange(h) - y0) / (y1 - y0), 0, 1)[:, None, None]
    cor = np.array(cores[0]) * (1 - k) + np.array(cores[1]) * k
    tinta = Image.fromarray(np.broadcast_to(cor, (h, w, 3)).astype(np.uint8))
    longe = borda.filter(ImageFilter.GaussianBlur(tam * 0.2)).point(lambda v: min(255, int(v * 1.35 * halo)))
    perto = borda.filter(ImageFilter.GaussianBlur(tam * 0.045)).point(lambda v: min(255, int(v * 1.2)))
    fundo = ImageChops.lighter(longe.point(lambda v: int(v * 0.72)), perto.point(lambda v: int(v * 0.86)))
    sai = Image.merge("RGBA", [Image.new("L", (w, h), c) for c in NOITE] + [fundo])
    tinta.putalpha(corpo)
    return Image.alpha_composite(sai, tinta)


def cola(base, camada, cx, cy, escala=1.0, alfa=1.0):
    """Cola `camada` centrada em (cx, cy). Com escala, conta a fração do pixel: sem isso, o que cresce devagar treme."""
    if alfa <= 0.004:
        return
    w, h = camada.size
    x, y = cx - w * escala / 2, cy - h * escala / 2
    canto = (round(x), round(y))
    if escala != 1.0:
        canto = (math.floor(x), math.floor(y))
        camada = camada.transform((math.ceil(w * escala) + 1, math.ceil(h * escala) + 1), Image.AFFINE,
                                  (1 / escala, 0, (canto[0] - x) / escala, 0, 1 / escala, (canto[1] - y) / escala), Image.BICUBIC)
    mascara = camada.getchannel("A")
    if alfa < 0.996:
        mascara = mascara.point(lambda v: int(v * alfa))
    base.paste(camada.convert("RGB"), canto, mascara)


def suave(x):
    x = min(max(x, 0.0), 1.0)
    return x * x * (3 - 2 * x)


class Texto:
    """Linhas centradas que entram com um baque (chegam um pouco maiores e assentam) e somem num sopro.
    `entra`: hora de cada linha; `sai`: hora em que todas começam a sumir."""

    def __init__(self, linhas, entra, sai, y=TOPO, tam=98, cores=CREME, baque=0.16, passo=1.16, halo=1.0):
        self.entra, self.sai, self.baque = entra, sai, baque
        t = min([cabe(s, tam) for s in linhas], default=tam)
        self.linhas = [(letras(s, t, cores, halo=halo), y + t * (0.5 + passo * i)) for i, s in enumerate(linhas)]

    def pinta(self, im, t):
        for (camada, y), t0 in zip(self.linhas, self.entra):
            if t < t0 or t > self.sai + 0.16:
                continue
            k = (t - t0) / 0.2
            escala = 1.0 + self.baque * (1 - min(k, 1.0)) ** 3
            cola(im, camada, MEIO, y, escala, suave((t - t0) / 0.07 + 0.25) * (1 - suave((t - self.sai) / 0.16)))


# ------------------------------------------------------------------ luz

def _mascara(f):
    y, x = np.mgrid[0:A // 8, 0:L // 8] * 8.0
    return Image.fromarray((np.clip(f(x, y), 0, 1) * 255).astype(np.uint8)).resize((L, A), Image.BICUBIC)


CANTOS = _mascara(lambda x, y: 0.34 * np.clip(np.hypot((x - L / 2) / L * 1.05, (y - A / 2) / A * 1.25) - 0.42, 0, 1) ** 1.3 * 2.2)
CEU = _mascara(lambda x, y: 0.3 * np.clip(1.0 - np.maximum(y - 300, 0) / 480.0, 0, 1) ** 1.5)

FECHO = _mascara(lambda x, y: 0.62 * np.exp(-((y - 1290) / 250.0) ** 2) * np.clip(1.25 - np.abs(x - MEIO) / 620.0, 0, 1))


def escurece(im, mascara, quanto=1.0):
    if quanto <= 0.01:
        return
    im.paste(NOITE, (0, 0), mascara if quanto > 0.99 else mascara.point(lambda v: int(v * quanto)))


def aproxima(im, k, cx=0.5, cy=0.5):
    """Aproxima a imagem k vezes em volta de um ponto (fração da largura e da altura)."""
    if k < 1.0005:
        return im.copy()
    w, h = L / k, A / k
    x, y = (L - w) * cx, (A - h) * cy
    return im.resize((L, A), Image.BICUBIC, (x, y, x + w, y + h))


def clarao(im, k, cor=(255, 244, 222)):
    if k > 0.004:
        im.paste(cor, (0, 0), Image.new("L", (L, A), int(255 * min(k, 1.0))))


def baque(t, t0, quanto, dura=0.1):
    return quanto * math.exp(-(t - t0) / dura) if t >= t0 else 0.0


# ------------------------------------------------------------------ o fecho

def letreiro(largura=LARGURA):
    """As letras do logo do jogo (assets/marca/logo.png), sem o sino pintado: no fecho o sino é o do próprio jogo."""
    im = Image.open(os.path.join(RAIZ, "assets/marca/logo.png")).convert("RGBA").crop((0, 462, 1000, 800))
    a = np.asarray(im).copy()
    # em cima ficava o sino: some o clarão dele, e só a brasa que pinga entre o U e o R nasce aos poucos
    linha = np.arange(a.shape[0])[:, None]
    coluna = np.clip(1.0 - np.abs(np.arange(1000) - 519) / 22.0, 0, 1)[None, :] ** 0.5
    sobe = np.maximum(np.clip((linha - 22) / 14.0, 0, 1), np.clip((linha - 2) / 34.0, 0, 1) * coluna)
    a[..., 3] = (a[..., 3] * sobe).astype(np.uint8)
    im = Image.fromarray(a)
    k = largura / 940.0
    im = im.resize((round(im.width * k), round(im.height * k)), Image.LANCZOS)
    som = Image.new("RGBA", (im.width + 160, im.height + 160))
    som.paste(im, (80, 80))
    sombra = som.getchannel("A").filter(ImageFilter.GaussianBlur(26)).point(lambda v: min(215, int(v * 1.25)))
    fundo = Image.merge("RGBA", [Image.new("L", som.size, c) for c in NOITE] + [sombra])
    return Image.alpha_composite(fundo, som)
