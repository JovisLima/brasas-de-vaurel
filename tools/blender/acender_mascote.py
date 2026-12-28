#!/usr/bin/env python3
"""Acende os detalhes de luz da pintura de um mascote (olhos, lanternas, janelas, brasa e seiva nas rachaduras).

O shader dos bichos (scripts/inimigo_tripo.gdshader) faz brilhar o que é azul-claro ("olhos": 0) ou laranja forte
("olhos": 1) na textura. A pintura do Tripo traz esses detalhes apagados demais para passar no corte: aqui os pontos
certos ficam da cor que o shader acende. Só mexe na textura de dentro do .glb; a malha fica igual.

Medidas no espaço do arquivo: a frente é +z e a altura do bicho vai de 0 a mais ou menos 1.

Uso: python3 tools/blender/acender_mascote.py pasta_de_entrada pasta_de_saida [nome ...]     (numpy + Pillow)
"""
import io, json, os, struct, sys
import numpy as np
from PIL import Image, ImageFilter

BRASA, LILAS, CIANO, LIMO = (255, 138, 30), (168, 122, 255), (110, 224, 255), (255, 176, 40)
TUDO = (-9, 9, -9, 9, -9, 9)

# Pela cor da pintura. nome: [(matiz de, até em graus; saturação mínima; claridade mínima; cor acesa; caixa
# (x de, até, y de, até, z de, até) onde a regra vale[; quantos pontos engrossar])]
CORES = {
    "masc_ecozinho": [(24, 48, 0.85, 0.5, BRASA, TUDO)],
    "masc_badalinho": [(14, 45, 0.86, 0.5, BRASA, TUDO),
                       (8, 45, 0.55, 0.22, BRASA, (-0.04, 0.04, 0.8, 0.856, 0.0, 9))],          # a fenda do elmo
    "masc_tecelaozinho": [(235, 285, 0.27, 0.5, LILAS, TUDO),
                          (235, 300, 0.16, 0.12, LILAS, (-0.045, 0.045, 0.222, 0.264, 0.24, 0.3))],   # quatro olhos
    "masc_silencinho": [(240, 285, 0.36, 0.42, LILAS, TUDO),
                        (244, 290, 0.24, 0.4, LILAS, (-0.05, 0.05, 0.17, 0.38, 0.1, 9)),        # peito e pescoço
                        (244, 290, 0.27, 0.36, LILAS, (-9, -0.13, 0.3, 9, -9, 9), 1),             # juntas das asas
                        (244, 290, 0.27, 0.36, LILAS, (0.13, 9, 0.3, 9, -9, 9), 1),
                        (244, 290, 0.24, 0.3, LILAS, (-9, 9, -9, 9, -9, -0.33), 1)],                 # ponta da cauda
    "masc_carapacinho": [(185, 225, 0.45, 0.75, CIANO, TUDO),
                         (190, 230, 0.36, 0.16, CIANO, (-0.12, 0.2, 0.39, 9, -9, 9))],           # janelas do castelo
    "bic_cogumelo": [(165, 215, 0.25, 0.45, CIANO, TUDO)],
    "masc_lodinha": [(18, 50, 0.93, 0.45, LIMO, TUDO),
                     (28, 47, 0.62, 0.33, LIMO, (-0.12, 0.12, 0.24, 0.28, 0.42, 0.47)),          # olhos
                     (20, 46, 0.6, 0.4, LIMO, (-9, 9, 0.07, 0.24, -0.02, 0.32))],                 # seiva das patas
}
# Pelo lugar: bolas (x, y, z, raio, quanto é "fresta", cor) em que os sulcos escuros acendem. claridade 1 = a bola
# toda acende (olhos); 0,3 = só o que for mais escuro que isso (rachaduras).
SULCOS = {
    "masc_ecozinho": [(-0.02, 0.777, 0.17, 0.0125, 1.0, BRASA), (0.026, 0.777, 0.17, 0.0125, 1.0, BRASA),
                      (0.029, 0.618, 0.2, 0.062, 0.45, BRASA), (0.0, 0.6, 0.14, 0.2, 0.27, BRASA)],
}
# Olhos pintados onde o modelo não trouxe: (x, y, z, meia largura, pupila em fenda, cor), com a órbita escura em volta.
OLHOS = {
    "masc_lodinha": [(0.043, 0.262, 0.45, 0.0125, True, LIMO), (-0.053, 0.262, 0.45, 0.0125, True, LIMO)],
    "bic_cogumelo": [(-0.03, 0.766, 0.136, 0.015, False, CIANO), (0.054, 0.766, 0.118, 0.015, False, CIANO)],
}
# Lamelas de cogumelo: a superfície virada para baixo acende em raios. nome: [(caixa, raio do
# cabo, raio da aba, cor)]
LAMELAS = {
    "bic_cogumelo": [((-0.32, 0.35, 0.765, 0.88, -0.31, 0.31), 0.13, 0.325, CIANO)],
}
# Veias de luz onde a pintura não tem: linhas de um ruído, só nas frestas. nome: [(caixa, escala do ruído (x, y, z),
# largura da linha (9 = a fresta inteira), claridade máxima da fresta, quanto ela é mais escura que a volta (0 a 1),
# quanto do corpo tem veia, cor)]
VEIAS = {
    # seiva âmbar entre as folhas do dorso, do rabo e nas patas
    "masc_lodinha": [((-0.25, 0.25, 0.05, 0.4, -0.5, 0.36), (16, 10, 12), 9, 0.26, 0.2, 0.8, LIMO)],
    # entre as escamas da espinha e ao longo dos ossos das asas, vistos de cima
    "masc_silencinho": [((-0.045, 0.055, 0.12, 0.4, -0.36, 0.16), (14, 14, 14), 9, 0.26, 0.16, 0.7, LILAS),
                        ((-0.34, -0.12, 0.3, 0.6, 0.06, 0.3), (12, 12, 12), 9, 0.4, 0.14, 0.55, LILAS),
                        ((0.12, 0.34, 0.3, 0.6, 0.06, 0.3), (12, 12, 12), 9, 0.4, 0.14, 0.55, LILAS)],
    # brasa no fundo das fendas das costas (é o lado que a câmera do jogo mais vê)
    "masc_ecozinho": [((-0.24, 0.24, 0.45, 0.86, -0.5, -0.02), (9, 9, 9), 9, 0.36, 0.22, 0.75, BRASA)],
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
    """Para cada ponto da textura, onde ele fica no corpo (x, y, z do arquivo) e para onde a face olha."""
    def ler(i):
        a = j["accessors"][i]
        v = j["bufferViews"][a["bufferView"]]
        tipo = {5126: np.float32, 5123: np.uint16, 5125: np.uint32}[a["componentType"]]
        n = {"SCALAR": 1, "VEC2": 2, "VEC3": 3}[a["type"]]
        return np.frombuffer(bi, tipo, a["count"] * n, v.get("byteOffset", 0) + a.get("byteOffset", 0)).reshape(-1, n)
    p = j["meshes"][0]["primitives"][0]
    pos, uv, tri = ler(p["attributes"]["POSITION"]), ler(p["attributes"]["TEXCOORD_0"]) * lado, ler(p["indices"]).reshape(-1, 3)
    onde = np.full((lado, lado, 3), 99.0, np.float32)
    vira = np.zeros((lado, lado, 3), np.float32)
    normais = np.cross(pos[tri[:, 1]] - pos[tri[:, 0]], pos[tri[:, 2]] - pos[tri[:, 0]])
    normais /= np.maximum(np.linalg.norm(normais, axis=1, keepdims=True), 1e-12)
    for t, nor in zip(tri, normais):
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
        vira[y0:y1, x0:x1][dentro] = nor
    return onde, vira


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


def ruido(p, escala, semente, fino=0.0):
    """Ruído macio de 0 a 1 no espaço do corpo (não tem emenda entre os pedaços da textura)."""
    if fino > 0:
        return ruido(p, escala, semente) * (1 - fino) + ruido(p, np.array(escala) * 2.7, semente + 1) * fino
    q = p * np.array(escala, np.float32)
    i = np.floor(q).astype(np.int64)
    f = (q - i).astype(np.float32)
    f = f * f * (3 - 2 * f)
    tab = np.random.default_rng(semente).random((32, 32, 32), np.float32)
    s = 0
    for k in range(8):
        d = np.array([k & 1, k >> 1 & 1, k >> 2 & 1])
        a = (i + d) % 32
        s = s + tab[a[..., 0], a[..., 1], a[..., 2]] * np.prod(np.where(d, f, 1 - f), axis=-1)
    return s


def na_caixa(p, caixa, macio=0.006):
    x = 1.0
    for e in range(3):
        a, b = caixa[e * 2], caixa[e * 2 + 1]
        x = x * degrau(a - macio, a + macio, p[..., e]) * (1 - degrau(b - macio, b + macio, p[..., e]))
    return x


def limpar(m, corte, grosso=0):
    """Sem pontinho solto: só fica o que tem vizinho aceso; a beirada sai macia. grosso = pontos a mais em cada lado."""
    def foto(x):
        return Image.fromarray((x * 255).astype(np.uint8))
    viz = np.asarray(foto(m).filter(ImageFilter.BoxBlur(2))).astype(np.float32) / 255
    m = m * degrau(corte, corte + 0.25, viz)
    if grosso:
        m = np.asarray(foto(m).filter(ImageFilter.MaxFilter(grosso * 2 + 1))).astype(np.float32) / 255
    return np.asarray(foto(m).filter(ImageFilter.GaussianBlur(0.8))).astype(np.float32) / 255


def luzes(nome, c, onde, vira):
    """Quanto cada ponto da pintura acende (0 a 1) e com que cor."""
    h, s, v = hsv(c)
    m = np.zeros(c.shape[:2], np.float32)
    cor = np.zeros_like(c)

    def soma(mi, alvo):
        nonlocal m
        mais = mi > m
        cor[mais] = np.array(alvo, np.float32) / 255
        m = np.maximum(m, mi)
    for h0, h1, s0, v0, alvo, caixa, *grosso in CORES.get(nome, []):
        mi = ((h >= h0) & (h <= h1)) * degrau(s0 - 0.04, s0 + 0.04, s) * degrau(v0 - 0.05, v0 + 0.1, v)
        if caixa is not TUDO:
            mi = mi * na_caixa(onde, caixa)
        soma(limpar(mi.astype(np.float32), 0.25 if caixa is TUDO else 0.12, *grosso), alvo)
    for x, y, z, raio, escuro, alvo in SULCOS.get(nome, []):
        perto = 1 - degrau(raio * 0.75, raio, np.linalg.norm(onde - np.array([x, y, z], np.float32), axis=-1))
        soma(perto * (1 - degrau(escuro - 0.08, escuro + 0.02, v)), alvo)
    # quanto o ponto é mais escuro que a volta dele: acha a fenda mesmo em pintura clara
    volta = np.asarray(Image.fromarray((v * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(14))).astype(np.float32) / 255
    for caixa, escala, largura, escuro, fundo, quanto, alvo in VEIAS.get(nome, []):
        linha = 1 - degrau(largura * 0.4, largura, np.abs(ruido(onde, escala, 3, 0.3) - 0.5))
        trecho = degrau(1 - quanto - 0.08, 1 - quanto + 0.08, ruido(onde, np.array(escala) * 0.45, 8))
        fresta = (1 - degrau(escuro - 0.06, escuro + 0.06, v)) * degrau(fundo - 0.05, fundo + 0.05, 1 - v / np.maximum(volta, 0.02))
        soma(limpar((linha * trecho * na_caixa(onde, caixa, 0.02) * fresta).astype(np.float32), 0.15), alvo)
    for caixa, dentro, fora, alvo in LAMELAS.get(nome, []):
        cx, cz = (caixa[0] + caixa[1]) / 2, (caixa[4] + caixa[5]) / 2
        r = np.hypot(onde[..., 0] - cx, onde[..., 2] - cz)
        baixo = degrau(0.1, 0.4, -vira[..., 1]) * na_caixa(onde, caixa, 0.01)
        # raios: o ruído corre em volta do cabo, esticado de dentro para fora
        ang = np.arctan2(onde[..., 2] - cz, onde[..., 0] - cx)
        volta = np.stack([np.cos(ang) * 9, np.sin(ang) * 9, r * 5], -1)
        raios = degrau(0.42, 0.62, ruido(volta, (1, 1, 1), 5))
        soma((baixo * degrau(dentro - 0.01, dentro + 0.02, r) * (1 - degrau((dentro + fora) / 2, fora, r)) * raios).astype(np.float32), alvo)
    for x, y, z, raio, pupila, alvo in OLHOS.get(nome, []):
        u, w, longe = no_olho(onde, vira, x, y, z, raio)
        mi = degrau(0.0, 0.16, 0.62 * (1 - u * u) - np.abs(w)) * (longe < 1.3)
        if pupila:
            mi = mi * degrau(0.0, 0.08, np.abs(u) - 0.17 * (1 - (w / 0.62) ** 2))
        soma(mi.astype(np.float32), alvo)
    return m, cor


def no_olho(onde, vira, x, y, z, raio):
    """Posição de cada ponto no plano do olho (1 = a ponta da amêndoa), com o canto de fora mais alto."""
    d = (onde - np.array([x, y, z], np.float32)) / raio
    longe = np.linalg.norm(d, axis=-1)
    frente = vira[longe < 1].mean(0)
    frente /= np.linalg.norm(frente)
    lado = np.cross((0.0, 1.0, 0.0), frente)
    lado /= np.linalg.norm(lado)
    u, w = d @ lado, d @ np.cross(frente, lado)
    return u, w - 0.24 * u * (1 if x > 0 else -1), longe


def orbitas(nome, c, onde, vira):
    for x, y, z, raio, _, _ in OLHOS.get(nome, []):
        u, w, longe = no_olho(onde, vira, x, y, z, raio)
        c = c * (1 - 0.72 * (1 - degrau(0.9, 1.9, np.hypot(u, w * 1.5))) * (longe < 2.2))[..., None]
    return c


def acender(nome, entra, sai):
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
    if any(nome in regras for regras in (CORES, SULCOS, OLHOS, VEIAS, LAMELAS)):
        onde, vira = lugar_dos_pontos(j, bi, c.shape[0])
        m, cor = luzes(nome, c, onde, vira)
        c = orbitas(nome, c, onde, vira)
    else:
        m, cor = np.zeros(c.shape[:2], np.float32), c
    v = c.max(-1)
    if nome in TONS:
        c = acertar_tons(c, TONS[nome])
    nova = c * (1 - m[..., None]) + cor * (0.72 + 0.28 * v[..., None] / max(1e-3, float(np.percentile(v[m > 0.5], 95)) if (m > 0.5).any() else 1.0)).clip(0, 1) * m[..., None]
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
    for nome in sys.argv[3:] or sorted(set(CORES) | set(TONS)):
        acender(nome, os.path.join(de, nome + ".glb"), os.path.join(para, nome + ".glb"))
