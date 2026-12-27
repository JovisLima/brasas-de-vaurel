#!/usr/bin/env python3
"""Acende os detalhes de luz da pintura de um mascote (olhos, lanternas, brasa nas rachaduras).

O shader dos bichos (scripts/inimigo_tripo.gdshader) faz brilhar o que é azul-claro ("olhos": 0) ou laranja forte
("olhos": 1) na textura. A pintura do Tripo traz esses detalhes apagados demais para passar no corte: aqui os pontos
da cor certa ficam da cor que o shader acende. Só mexe na textura de dentro do .glb; a malha fica igual.

Uso: python3 tools/blender/acender_mascote.py pasta_de_entrada pasta_de_saida [nome ...]     (numpy + Pillow)
"""
import io, json, os, struct, sys
import numpy as np
from PIL import Image, ImageFilter

BRASA, LILAS, CIANO, LIMO = (255, 138, 30), (168, 122, 255), (110, 224, 255), (255, 214, 60)
# nome: (matiz de, até em graus; saturação mínima; claridade mínima; cor acesa)
REGRAS = {
    "masc_ecozinho": (24, 48, 0.85, 0.5, BRASA),
    "masc_badalinho": (14, 45, 0.86, 0.5, BRASA),
    "masc_tecelaozinho": (235, 285, 0.27, 0.5, LILAS),
    "masc_silencinho": (240, 285, 0.36, 0.42, LILAS),
    "masc_carapacinho": (185, 225, 0.45, 0.75, CIANO),
    "bic_cogumelo": (165, 215, 0.25, 0.45, CIANO),
    "masc_lodinha": (18, 50, 0.93, 0.45, LIMO),
}
# Onde a pintura não tem luz nenhuma: bolas (x, y, z do arquivo, raio, quanto é "fresta") em que os sulcos escuros
# viram brasa. claridade 1 = a bola toda acende (olhos); 0,3 = só o que for mais escuro que isso (rachaduras).
SULCOS = {
    "masc_ecozinho": [(-0.02, 0.777, 0.17, 0.0125, 1.0), (0.026, 0.777, 0.17, 0.0125, 1.0),
                      (0.029, 0.618, 0.2, 0.062, 0.45), (0.0, 0.6, 0.14, 0.2, 0.27)],
}

# A luz do jogo puxa o oliva escuro para o marrom e o bronze para o roxo. Tons corrigidos na pintura:
# nome: [(matiz de, até, saturação mínima, matiz novo ou None, vezes saturação, vezes claridade[, saturação máxima])]
TONS = {
    # o telhado salmão passava no corte da brasa e acendia inteiro; janelas e fogo (saturação acima de 0,8) ficam
    "and_ruina": [(0, 28, 0.3, None, 1.0, 0.62, 0.72), (28, 70, 0.0, None, 0.9, 0.9, 0.6)],
    "masc_lodinha": [(42, 100, 0.45, 82, 1.0, 1.5), (0, 42, 0.0, None, 0.95, 1.2)],
    "bic_cogumelo": [(48, 100, 0.45, 78, 1.0, 1.35), (0, 48, 0.0, None, 1.05, 1.15)],
    "masc_badalinho": [(22, 90, 0.12, None, 1.35, 1.35)],
}


def lugar_dos_pontos(j, bi, lado):
    """Para cada ponto da textura, onde ele fica no corpo (x, y, z do arquivo)."""
    def ler(i):
        a = j["accessors"][i]
        v = j["bufferViews"][a["bufferView"]]
        tipo = {5126: np.float32, 5123: np.uint16, 5125: np.uint32}[a["componentType"]]
        n = {"SCALAR": 1, "VEC2": 2, "VEC3": 3}[a["type"]]
        return np.frombuffer(bi, tipo, a["count"] * n, v.get("byteOffset", 0) + a.get("byteOffset", 0)).reshape(-1, n)
    p = j["meshes"][0]["primitives"][0]
    pos, uv, tri = ler(p["attributes"]["POSITION"]), ler(p["attributes"]["TEXCOORD_0"]) * lado, ler(p["indices"]).reshape(-1, 3)
    onde = np.full((lado, lado, 3), 99.0, np.float32)
    for t in tri:
        a, b, c = uv[t]
        x0, y0 = np.floor(np.minimum(np.minimum(a, b), c)).astype(int) - 1
        x1, y1 = np.ceil(np.maximum(np.maximum(a, b), c)).astype(int) + 2
        x0, y0, x1, y1 = max(x0, 0), max(y0, 0), min(x1, lado), min(y1, lado)
        d = (b[1] - c[1]) * (a[0] - c[0]) + (c[0] - b[0]) * (a[1] - c[1])
        if abs(d) < 1e-9:
            continue
        gy, gx = np.mgrid[y0:y1, x0:x1] + 0.5
        u = ((b[1] - c[1]) * (gx - c[0]) + (c[0] - b[0]) * (gy - c[1])) / d
        v = ((c[1] - a[1]) * (gx - c[0]) + (a[0] - c[0]) * (gy - c[1])) / d
        w = 1 - u - v
        dentro = (u > -0.1) & (v > -0.1) & (w > -0.1)
        q = u[..., None] * pos[t[0]] + v[..., None] * pos[t[1]] + w[..., None] * pos[t[2]]
        onde[y0:y1, x0:x1][dentro] = q[dentro]
    return onde


def hsv(c):
    mx, mn = c.max(-1), c.min(-1)
    d = np.maximum(mx - mn, 1e-6)
    r, g, b = c[..., 0], c[..., 1], c[..., 2]
    h = np.where(mx == r, ((g - b) / d) % 6, np.where(mx == g, (b - r) / d + 2, (r - g) / d + 4)) * 60
    return h, (mx - mn) / np.maximum(mx, 1e-6), mx


def rgb(h, s, v):
    k = (np.stack([h / 60 + 5, h / 60 + 3, h / 60 + 1], -1)) % 6
    return v[..., None] * (1 - s[..., None] * np.clip(np.minimum(k, 4 - k), 0, 1))


def acertar_tons(c, regras):
    h, s, v = hsv(c)
    for h0, h1, s0, novo, mais_s, mais_v, *teto in regras:
        m = (degrau(h0 - 5, h0 + 5, h) if h0 > 0 else 1.0) * (1 - degrau(h1 - 5, h1 + 5, h)) * (degrau(s0 - 0.1, s0 + 0.1, s) if s0 > 0 else 1.0)
        if teto:
            m = m * (1 - degrau(teto[0] - 0.06, teto[0] + 0.06, s))
        # clareando, o que já é claro sobe menos: não estoura
        alto = np.clip(v * (1 + (mais_v - 1) * (1 - 0.6 * v) if mais_v > 1 else mais_v), 0, 1)
        outra = rgb(h if novo is None else h * 0.25 + novo * 0.75, np.clip(s * mais_s, 0, 1), alto)
        c = c * (1 - m[..., None]) + outra * m[..., None]
    return c


def degrau(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def acender(nome, entra, sai, regra):
    dados = open(entra, "rb").read()
    n = struct.unpack("<I", dados[12:16])[0]
    j = json.loads(dados[20:20 + n])
    bi = dados[28 + n:]
    tex = j["materials"][0]["pbrMetallicRoughness"]["baseColorTexture"]["index"]
    img = j["images"][j["textures"][tex]["source"]]
    bv = j["bufferViews"][img["bufferView"]]
    ini = bv.get("byteOffset", 0)
    foto = Image.open(io.BytesIO(bi[ini:ini + bv["byteLength"]]))
    formato = foto.format
    c = np.asarray(foto.convert("RGB")).astype(np.float32) / 255
    h0, h1, s0, v0, alvo = regra or (0, 0, 2.0, 2.0, BRASA)
    h, s, v = hsv(c)
    m = ((h >= h0) & (h <= h1)) * degrau(s0 - 0.04, s0 + 0.04, s) * degrau(v0 - 0.05, v0 + 0.1, v)
    # sem pontinho solto: só fica o que tem vizinho aceso; a beirada sai macia
    viz = np.asarray(Image.fromarray((m * 255).astype(np.uint8)).filter(ImageFilter.BoxBlur(2))).astype(np.float32) / 255
    m = m * degrau(0.25, 0.5, viz)
    m = np.asarray(Image.fromarray((m * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(0.8))).astype(np.float32) / 255
    if nome in SULCOS:
        onde = lugar_dos_pontos(j, bi, c.shape[0])
        for x, y, z, raio, escuro in SULCOS[nome]:
            perto = 1 - degrau(raio * 0.75, raio, np.linalg.norm(onde - np.array([x, y, z], np.float32), axis=-1))
            m = np.maximum(m, perto * (1 - degrau(escuro - 0.08, escuro + 0.02, v)))
    if nome in TONS:
        c = acertar_tons(c, TONS[nome])
    alvo = np.array(alvo, np.float32) / 255
    nova = c * (1 - m[..., None]) + alvo * (0.72 + 0.28 * v[..., None] / max(1e-3, float(np.percentile(v[m > 0.5], 95)) if (m > 0.5).any() else 1.0)).clip(0, 1) * m[..., None]
    b = io.BytesIO()
    im = Image.fromarray((nova.clip(0, 1) * 255 + 0.5).astype(np.uint8))
    im.save(b, formato, **({"quality": 92} if formato == "JPEG" else {}))
    novo = b.getvalue()
    # troca a imagem no lugar: as partes seguintes andam a diferença
    velho = bv["byteLength"]
    fim = ini + velho
    prox = min([x.get("byteOffset", 0) for x in j["bufferViews"] if x.get("byteOffset", 0) >= fim] or [len(bi)])
    pad = novo + b"\0" * (-len(novo) % 4)
    dif = len(pad) - (prox - ini)
    for x in j["bufferViews"]:
        if x.get("byteOffset", 0) >= prox:
            x["byteOffset"] += dif
    bv["byteLength"] = len(novo)
    bi = bi[:ini] + pad + bi[prox:]
    j["buffers"][0]["byteLength"] = len(bi)
    cab = json.dumps(j, separators=(",", ":")).encode()
    cab += b" " * (-len(cab) % 4)
    bi += b"\0" * (-len(bi) % 4)
    tudo = struct.pack("<4sII", b"glTF", 2, 28 + len(cab) + len(bi)) + struct.pack("<I4s", len(cab), b"JSON") + cab + struct.pack("<I4s", len(bi), b"BIN\0") + bi
    open(sai + ".tmp", "wb").write(tudo)
    os.replace(sai + ".tmp", sai)
    print("ACESO", os.path.basename(entra), "%.2f%% da pintura" % (float(m.mean()) * 100))


if __name__ == "__main__":
    de, para = sys.argv[1:3]
    for nome in sys.argv[3:] or list(REGRAS) + [n for n in TONS if n not in REGRAS]:
        acender(nome, os.path.join(de, nome + ".glb"), os.path.join(para, nome + ".glb"), REGRAS.get(nome))
