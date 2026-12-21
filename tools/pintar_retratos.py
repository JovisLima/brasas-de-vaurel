"""Monta os retratos provisórios dos NPCs (tela de conversa) a partir dos renders de tests/retratos_npc.tscn.

Uso: python3 tools/pintar_retratos.py <pasta com cor_*.png e luz_*.png> <pasta de saída> [kind ...]

Para cada NPC: cor da textura (sem luz) x luz de estúdio do modelo branco, pele clareada pelo Meshy esquentada,
contraluz cor de brasa no contorno, filtro de Kuwahara (pinceladas) e granulado de tela. Fundo transparente:
no jogo o retrato fica por cima de retrato_fundo.png, dentro da moldura redonda.
Só usa numpy e Pillow.
"""
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageFilter

KINDS = ["nena", "tobias", "ilda", "pipa", "voz", "vigias", "fia", "quim", "tito", "bia"]
BRASA = np.array([1.0, 0.55, 0.2])


def caixa(a, r):
    """Média numa janela (2r+1)x(2r+1), com soma acumulada."""
    p = np.pad(a, ((r + 1, r), (r + 1, r)) + ((0, 0),) * (a.ndim - 2), mode="edge")
    s = p.cumsum(0).cumsum(1)
    k = 2 * r + 1
    return (s[k:, k:] - s[:-k, k:] - s[k:, :-k] + s[:-k, :-k]) / (k * k)


def kuwahara(rgb, r):
    """Kuwahara: em cada pixel, a média do quadrante de menor variância. Deixa manchas de pincel e guarda as bordas."""
    lum = rgb @ np.array([0.299, 0.587, 0.114])
    m = caixa(rgb, r)
    v = caixa(lum**2, r) - caixa(lum, r) ** 2
    h, w = lum.shape
    medias, vars_ = [], []
    for dy in (-r, r):
        for dx in (-r, r):
            ys = slice(max(dy, 0), h + min(dy, 0))
            yd = slice(max(-dy, 0), h + min(-dy, 0))
            xs = slice(max(dx, 0), w + min(dx, 0))
            xd = slice(max(-dx, 0), w + min(-dx, 0))
            mm = np.copy(m)
            vv = np.full_like(v, 9.0)
            mm[yd, xd] = m[ys, xs]
            vv[yd, xd] = v[ys, xs]
            medias.append(mm)
            vars_.append(vv)
    idx = np.argmin(np.stack(vars_), axis=0)
    out = np.zeros_like(rgb)
    for i, mm in enumerate(medias):
        out[idx == i] = mm[idx == i]
    return out


def enquadrar(cor, luz, frac=0.72):
    """Corte quadrado mais fechado no rosto: começa um pouco acima do topo da cabeça, centrado nela."""
    a = np.asarray(cor)[..., 3]
    linhas = np.where(a.max(1) > 128)[0]
    if len(linhas) == 0:
        return cor, luz
    topo = linhas[0]
    xs = np.where(a[topo:topo + 90].max(0) > 128)[0]
    cx = int(xs.mean())
    lado = int(cor.width * frac)
    x0 = int(np.clip(cx - lado / 2, 0, cor.width - lado))
    y0 = int(np.clip(topo - lado * 0.1, 0, cor.height - lado))
    caixa_ = (x0, y0, x0 + lado, y0 + lado)
    return (cor.crop(caixa_).resize(cor.size, Image.LANCZOS), luz.crop(caixa_).resize(luz.size, Image.LANCZOS))


def pintar(cor_png, luz_png):
    cor_i, luz_i = enquadrar(Image.open(cor_png).convert("RGBA"), Image.open(luz_png).convert("RGBA"))
    cor = np.asarray(cor_i).astype(np.float32) / 255.0
    luz = np.asarray(luz_i).astype(np.float32) / 255.0
    rgb, a = cor[..., :3], cor[..., 3]
    # a pele e os panos do Meshy saíram quase brancos: esquenta o que é claro e sem cor
    mx, mn = rgb.max(-1), rgb.min(-1)
    sat = (mx - mn) / np.maximum(mx, 1e-3)
    claro = np.clip((mx - 0.72) / 0.2, 0, 1) * np.clip((0.3 - sat) / 0.2, 0, 1)
    # o claro rosado vira pele; o claro neutro vira linho/creme (senão vestido branco parece pele)
    rosado = np.clip((rgb[..., 0] - rgb[..., 2] - 0.02) / 0.07, 0, 1)[..., None]
    pele = mx[..., None] * (np.array([0.93, 0.8, 0.66]) * (1 - rosado) + np.array([0.92, 0.68, 0.54]) * rosado)
    rgb = rgb * (1 - claro[..., None]) + pele * claro[..., None]
    # cores um pouco mais cheias (o fosco do jogo lava a textura)
    cinza = rgb.mean(-1, keepdims=True)
    rgb = np.clip(cinza + (rgb - cinza) * 1.1, 0, 1)
    # luz do modelo branco: sombra suave, sem chegar ao preto
    l = luz[..., :3].mean(-1)
    # a prévia tem muita luz ambiente: estica a luz entre o canto mais escuro e o mais claro do corpo
    if (a > 0.5).any():
        lo, hi = np.percentile(l[a > 0.5], [3, 98])
        l = np.clip((l - lo) / max(hi - lo, 1e-3), 0, 1)
    l = np.asarray(Image.fromarray((l * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(2)), np.float32) / 255
    # meios-tons mais fundos (a textura do Meshy é clara demais)
    rgb = rgb ** 1.35
    rgb = rgb * (0.38 + 0.85 * l[..., None])
    # contraluz de brasa: borda do lado esquerdo do personagem
    am = Image.fromarray((a * 255).astype(np.uint8))
    desloc = np.asarray(am.transform(am.size, Image.AFFINE, (1, 0, -14, 0, 1, 4)), np.float32) / 255
    borda = np.clip(a - desloc, 0, 1)
    borda = np.asarray(Image.fromarray((borda * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(5)), np.float32) / 255
    rgb = rgb + borda[..., None] * BRASA * 0.55
    # escurece de leve para baixo (o olho vai para o rosto)
    h = rgb.shape[0]
    rgb = rgb * np.linspace(1.05, 0.72, h)[:, None, None]
    # pinceladas
    # contraste em S, como tinta a óleo
    rgb = np.clip(rgb, 0, 1)
    rgb = rgb * rgb * (3 - 2 * rgb) * 0.55 + rgb * 0.45
    rgb = kuwahara(rgb, 3)
    rgb = kuwahara(rgb, 2)
    # amacia os cantos quadrados do filtro
    rgb = np.asarray(Image.fromarray((rgb * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(1.0)), np.float32) / 255
    # granulado de tela, bem leve
    rng = np.random.default_rng(7)
    grao = np.asarray(Image.fromarray((rng.random(a.shape) * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(1.2)), np.float32) / 255
    rgb = np.clip(rgb * (0.96 + 0.08 * grao[..., None]), 0, 1)
    # alfa com a borda um pouco mais macia, como pincel
    a2 = np.asarray(am.filter(ImageFilter.GaussianBlur(1.5)), np.float32) / 255
    out = np.dstack([rgb, a2])
    return Image.fromarray((out * 255).astype(np.uint8), "RGBA")


def main():
    if len(sys.argv) < 3:
        print(__doc__)
        sys.exit(1)
    origem, destino = Path(sys.argv[1]), Path(sys.argv[2])
    destino.mkdir(parents=True, exist_ok=True)
    for kind in sys.argv[3:] or KINDS:
        img = pintar(origem / f"cor_{kind}.png", origem / f"luz_{kind}.png")
        img.save(destino / f"retrato_{kind}.png")
        print("retrato:", kind)


if __name__ == "__main__":
    main()
