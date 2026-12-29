#!/usr/bin/env python3
"""Fauna, montaria, mascote e bichos do mar refeitos no estilo dos monstros da noite (Tripo, um arquivo por criatura): o
mesmo preparo de separar_noite.py, com os nomes de arquivo que o jogo já usa.
Depois: tools/blender/padrao.py (esqueleto e animações).

  python3 tools/separar_padrao.py <pasta com carneiro/ potro/ ... (o .obj e as texturas)> <saída> [nomes...]

O Tripo entrega o bicho de quatro patas com a cara virada para quem olha a foto e o rabo para o lado. Aqui ele é
endireitado antes de reduzir: a linha do meio, do rabo ao focinho (LINHA), vira uma reta, e a cabeça de pescoço em pé gira
no próprio pescoço (CABECA).
"""
import os
import sys

import bpy
import numpy as np
from scipy.ndimage import distance_transform_edt
from scipy.spatial import cKDTree

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import separar_noite as noite

kit = noite.kit
ARQUIVO = {"carneiro": "fau_carneiro", "potro": "fau_potro", "javali": "fau_javali", "lhama": "fau_lhama", "lobo": "fau_lobo",
           "urso_cinza": "fau_urso_cinza", "brasalisco": "bic_brasalisco", "eremita": "kit_eremita", "lagosta": "kit_lagosta",
           "capitao": "acp_chefinho", "ruina": "and_ruina"}
VOLTA = {n: 270 for n in ARQUIVO}
TRIS = {"carneiro": 7000, "potro": 7500, "javali": 7500, "lhama": 7500, "lobo": 7500, "urso_cinza": 8500, "brasalisco": 11000,
        "eremita": 6500, "lagosta": 8000, "capitao": 13000, "ruina": 18000}
# pelo em fiapos soltos trava a redução: a malha cheia vira antes uma casca só, com este grão
CASCA = {"carneiro": 0.005, "potro": 0.004, "javali": 0.005, "lhama": 0.005, "lobo": 0.004, "urso_cinza": 0.005}

FRESTA = [(-0.031, 0.8945), (-0.001, 0.8925)]  # olhos do Capitão na fresta do elmo (x, z)

# mais triângulos no elmo e na cara
FINO = {"capitao": (lambda P: (P[:, 2] > 0.8) & (np.hypot(P[:, 0], P[:, 1] + 0.07) < 0.13), 1700)}

# linha do meio vista de cima (x, y), do rabo ao focinho
LINHA = {
    "potro": [(0, 0.5), (0, 0), (0, -0.22), (0.02, -0.32), (0.055, -0.4), (0.1, -0.48)],
    "lobo": [(0.15, 0.5), (0.1, 0.4), (0.03, 0.28), (0, 0.18), (-0.025, 0), (-0.045, -0.2), (-0.035, -0.31), (0.01, -0.39), (0.1, -0.49)],
    "javali": [(0.17, 0.5), (0.115, 0.42), (0.075, 0.33), (0.03, 0.16), (-0.03, 0.02), (-0.075, -0.12), (-0.075, -0.24), (-0.035, -0.37), (0.02, -0.5)],
    "urso_cinza": [(-0.055, 0.5), (-0.05, 0.35), (-0.01, 0.13), (0.035, -0.05), (0.04, -0.16), (0.02, -0.27), (-0.03, -0.37), (-0.105, -0.49)],
    "carneiro": [(-0.13, 0.48), (-0.1, 0.35), (-0.04, 0.12), (0.035, -0.08), (0.095, -0.23), (0.08, -0.35), (0.015, -0.49)],
    "brasalisco": [(0.25, 0.47), (0.2, 0.41), (0.12, 0.32), (0.05, 0.22), (0, 0.12), (-0.04, -0.05), (-0.085, -0.2), (-0.095, -0.3), (-0.07, -0.39), (0, -0.5)],
}
# graus, eixo do pescoço (x, y) e altura em que o giro começa e termina
CABECA = {"lhama": (-40, (0.0, -0.37), 0.66, 0.79)}


def curva(pontos, passo=0.004):
    """Catmull-Rom pelos pontos, em passos curtos."""
    p = np.array(pontos, float)
    p = np.vstack([2 * p[0] - p[1], p, 2 * p[-1] - p[-2]])
    r = []
    for a, b, c, d in zip(p, p[1:], p[2:], p[3:]):
        for t in np.linspace(0, 1, max(2, int(np.linalg.norm(c - b) / passo)), endpoint=False):
            r.append(0.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ** 3))
    return np.array(r + [p[-2]])


def linha_reta(P, pontos, largo=0.05):
    """Cada ponto da linha leva a sua volta consigo, e cada vértice segue a média dos pontos mais próximos dele (como pele
    presa a ossos): pata aberta do lado de dentro da curva não rasga."""
    c = curva(pontos, 0.02)
    s = np.r_[0, np.cumsum(np.linalg.norm(np.diff(c, axis=0), axis=1))]
    t = np.gradient(c, axis=0)
    t /= np.linalg.norm(t, axis=1)[:, None]
    N = P.copy()
    for i in range(0, len(P), 50000):
        v = P[i:i + 50000, None, :2] - c[None]
        d = (v ** 2).sum(2)
        w = np.exp(-(d - d.min(1)[:, None]) / (2 * largo ** 2))
        w /= w.sum(1)[:, None]
        # o que passa das pontas da linha segue reto
        N[i:i + 50000, 1] = -(w * (s + (v * t).sum(2))).sum(1)
        N[i:i + 50000, 0] = (w * (v[..., 1] * t[:, 0] - v[..., 0] * t[:, 1])).sum(1)
    return N


def girar_cabeca(P, graus, eixo, baixo, cima):
    k = np.clip((P[:, 2] - baixo) / (cima - baixo), 0, 1)
    a = np.radians(graus) * k * k * (3 - 2 * k) * (P[:, 1] < 0)
    x, y = P[:, 0] - eixo[0], P[:, 1] - eixo[1]
    return np.c_[x * np.cos(a) - y * np.sin(a) + eixo[0], x * np.sin(a) + y * np.cos(a) + eixo[1], P[:, 2]]


def endireitar(alta):
    nome = alta.name.removesuffix("_alta")
    P = kit.coords(alta)
    if nome in LINHA:
        P = linha_reta(P, LINHA[nome])
    if nome in CABECA:
        P = girar_cabeca(P, *CABECA[nome])
    lo, hi = P.min(0), P.max(0)
    P = (P - [0, (lo[1] + hi[1]) / 2, lo[2]]) / (hi - lo).max()
    alta.data.vertices.foreach_set("co", P.astype("f4").ravel())
    alta.data.update()


PANELA = (0.0, -0.064, 0.076)  # centro (x, y) e raio da boca


def fundo_da_panela(n, voltas, saia=0.0):
    """Disco um pouco abaulado na altura da borda. saia: a beira desce por dentro da parede, e nenhuma fresta sobra entre os dois."""
    cx, cy, raio = PANELA
    a, k = np.meshgrid(np.linspace(0, 2 * np.pi, n, endpoint=False), np.linspace(1, 0.01, voltas))
    v = np.stack([cx + raio * k * np.cos(a), cy + raio * k * np.sin(a)], -1).reshape(-1, 2)
    v = np.c_[v, borda(v) + 0.007 * (1 - k.ravel() ** 2)]
    if saia:
        v = np.r_[np.c_[v[:n, 0], v[:n, 1], v[:n, 2] - saia], v]
        voltas += 1
    i = np.arange((voltas - 1) * n).reshape(-1, n)
    d = np.roll(i, -1, 1)
    f = np.concatenate([np.stack([i, d, d + n], -1).reshape(-1, 3), np.stack([i, d + n, i + n], -1).reshape(-1, 3)])
    malha = bpy.data.meshes.new("fundo")
    malha.from_pydata(v.tolist(), [], f.tolist())
    o = bpy.data.objects.new("fundo", malha)
    bpy.context.scene.collection.objects.link(o)
    return o, v[f].mean(1)


def borda(q):
    return 0.9725 - 0.0694 * q[..., 0] - 0.0111 * q[..., 1]


def tampar_panela(alta):
    """O elmo do Capitão é uma panela virada, e o Tripo a entregou sem fundo, com a cabeça aparecendo por cima. O fundo é um
    disco na altura da borda, com o cobre copiado da parede da panela; a cabeça desce para baixo dele."""
    cx, cy, raio = PANELA
    P = kit.coords(alta)
    r = np.hypot(P[:, 0] - cx, P[:, 1] - cy)
    P[:, 2] = np.where(r < 0.07, np.minimum(P[:, 2], borda(P) - 0.012), P[:, 2])
    alta.data.vertices.foreach_set("co", P.astype("f4").ravel())
    uv = np.empty(len(alta.data.loops) * 2, "f4")
    alta.data.uv_layers.active.data.foreach_get("uv", uv)
    uv, meio = uv.reshape(-1, 3, 2), P[noite.faces(alta)].mean(1)
    longe = np.hypot(meio[:, 0] - cx, meio[:, 1] - cy)
    parede = np.nonzero((meio[:, 2] > 0.9) & (meio[:, 2] < 0.96) & (longe > 0.085) & (longe < 0.115))[0]
    o, m = fundo_da_panela(160, 36)
    # do meio para a beira do fundo = da borda para baixo na parede, no mesmo lado
    ang, rk = np.arctan2(m[:, 1] - cy, m[:, 0] - cx), np.hypot(m[:, 0] - cx, m[:, 1] - cy) / raio
    dona = parede[cKDTree(meio[parede]).query(np.c_[cx + 0.098 * np.cos(ang), cy + 0.098 * np.sin(ang), 0.905 + 0.05 * rk])[1]]
    o.data.uv_layers.new(name=alta.data.uv_layers.active.name).data.foreach_set("uv", uv[dona].ravel())
    o.data.materials.append(alta.data.materials[0])
    noite.juntar(alta, o)
    acender_fresta(alta, P, uv, meio)


def olhos_da_fresta(P, n):
    """Dois discos deitados, rentes à parede da panela."""
    v, f = [], []
    for x, z in FRESTA:
        m = (abs(P[:, 0] - x) < 0.006) & (abs(abs(P[:, 2] - z) - 0.014) < 0.004) & (P[:, 1] < -0.1)
        y = P[m, 1].min() + 0.001
        a = np.linspace(0, 2 * np.pi, n, endpoint=False)
        i = len(v)
        v += [(x, y, z)] + [(x + 0.0095 * np.cos(k), y, z + 0.0055 * np.sin(k)) for k in a]
        f += [(i, i + 1 + k, i + 1 + (k + 1) % n) for k in range(n)]
    malha = bpy.data.meshes.new("olhos")
    malha.from_pydata(v, [], f)
    o = bpy.data.objects.new("olhos", malha)
    bpy.context.scene.collection.objects.link(o)
    return o


def acender_fresta(alta, P, uv, meio):
    """A brasa dos olhos é pintada num pedaço da textura que ninguém vê: o alto da cabeça, debaixo do fundo da panela."""
    img = noite.imagem(alta)
    w, h = img.size
    px = np.empty(w * h * 4, "f4")
    img.pixels.foreach_get(px)
    px = px.reshape(h, w, 4)
    k = np.linalg.norm(meio - [PANELA[0], PANELA[1], 0.9725], axis=1).argmin()
    u = uv[k].mean(0) % 1.0
    i, j = int(u[1] * h), int(u[0] * w)
    px[max(0, i - 3):i + 4, max(0, j - 3):j + 4, :3] = (1.0, 0.36, 0.03)
    img.pixels.foreach_set(px.ravel())
    img.update()
    img.pack()
    o = olhos_da_fresta(P, 24)
    o.data.uv_layers.new(name=alta.data.uv_layers.active.name).data.foreach_set("uv", np.tile(u, (len(o.data.loops), 1)).ravel())
    o.data.materials.append(alta.data.materials[0])
    noite.juntar(alta, o)


def reduzir(alta, nome, _reduzir=kit.reduzir):
    """O fundo da panela não passa pela redução: entra pronto, com poucos triângulos. O alto da cabeça, amassado debaixo dele,
    sai, porque trava a conta e gasta os triângulos do corpo."""
    if nome != "capitao":
        return _reduzir(alta, nome)
    n = len(alta.data.polygons)
    P = kit.coords(alta)
    meio = P[noite.faces(alta)].mean(1)
    escondido = (np.hypot(meio[:, 0] - PANELA[0], meio[:, 1] - PANELA[1]) < 0.072) & (meio[:, 2] > borda(meio) - 0.03)
    corpo = noite.so_faces(alta, (np.arange(n) < n - 2 * 160 * 35 - 2 * 24) & ~escondido, "corpo_cheio")
    baixa = _reduzir(corpo, nome)
    bpy.data.objects.remove(corpo)
    o, _ = fundo_da_panela(28, 5, saia=0.016)
    noite.juntar(baixa, o)
    noite.juntar(baixa, olhos_da_fresta(P, 8))
    kit.so(baixa)
    bpy.ops.object.shade_smooth()
    noite.abrir_uv(baixa)
    return baixa


def tinta(o, nome):
    """O raio do assado passa entre dois fiapos de pelo e deixa um caco preto: a cor vem do ponto pintado mais perto.
    E o musgo do urso vira cinza velha, porque ele só vive no Campo de Cinzas."""
    for n in o.data.materials[0].node_tree.nodes:
        if n.type != "TEX_IMAGE":
            continue
        im = n.image
        p = np.empty(len(im.pixels), "f4")
        im.pixels.foreach_get(p)
        p = p.reshape(im.size[1], im.size[0], 4)
        if im.name.startswith("cor"):
            furo = p[..., :3].max(2) < 0.004
            print("FUROS", nome, "%.1f%%" % (100 * furo.mean()))
            i = distance_transform_edt(furo, return_distances=False, return_indices=True)
            p[..., :3] = p[i[0], i[1], :3]
            if nome == "urso_cinza":
                r, g, b = p[..., 0], p[..., 1], p[..., 2]
                k = np.clip((g / (r + 1e-4) - 0.88) / 0.05, 0, 1) * np.clip((0.74 - b / (g + 1e-4)) / 0.14, 0, 1)
                k = k[..., None]
                luz = (p[..., :3] @ [0.3, 0.6, 0.1])[..., None]
                p[..., :3] = p[..., :3] * (1 - k) + luz * [1.12, 1.03, 0.96] * k
        else:
            # relevo virado para dentro (o raio pegou o avesso de um fiapo) sombreia de preto: fica liso
            p[p[..., 2] < 0.62, :3] = (0.5, 0.5, 1)
        im.pixels.foreach_set(p.ravel())
        im.update()
        im.pack()


# nome -> (força, alcance): sombra dos vãos pintada na cor. A luz do jogo não sabe que o arco do sino é fundo
SOMBRA = {"ruina": (0.9, 0.22), "capitao": (0.55, 0.12)}


def pintar_ruina(P, c):
    """O sino vira bronze (era da cor do musgo) e as duas janelinhas ficam acesas."""
    x, y, z = P.T
    luz = c.mean(1, keepdims=True)
    sino = (z > 0.508) & (z < 0.638) & (np.hypot(x - 0.006, y + 0.083) < 0.066)
    c = np.where(sino[:, None], luz * [1.5, 0.98, 0.48], c)
    janela = (abs(abs(x) - 0.075) < 0.02) & (abs(z - 0.735) < 0.032) & (y < -0.09) & (c[:, 0] > 1.7 * c[:, 2])
    return np.where(janela[:, None], np.clip(luz * 2.6, 0.45, 1) * [1.0, 0.52, 0.07], c)


def pintar_capitao(P, c):
    """Pele azul-petróleo como a de antes: clara e cinzenta, ela se misturava com a pele de bicho e as faixas."""
    x, y, z = P.T
    pele = np.clip((c[:, 2] / (c[:, 0] + 1e-3) - 0.95) / 0.05, 0, 1) * (z < 0.87) * (y < 0.12)
    pele = np.where((z < 0.06) | ((abs(x) > 0.27) & (z < 0.42)), 1.0, pele)[:, None]  # pé e mão sujos de terra
    return c * (1 - pele) * [0.9, 0.86, 0.82] + c.mean(1, keepdims=True) * [0.67, 0.775, 0.825] * pele


RETOQUE = {"ruina": pintar_ruina, "capitao": pintar_capitao}


def sombrear(o, nome):
    """Retoca a cor assada conforme o lugar no corpo e escurece os vãos."""
    nt = o.data.materials[0].node_tree
    cor = next(n.image for n in nt.nodes if n.type == "TEX_IMAGE" and n.image.name.startswith("cor"))
    forca, alcance = SOMBRA[nome]
    sc = bpy.context.scene
    sc.world = sc.world or bpy.data.worlds.new("mundo")
    sc.world.light_settings.distance = alcance
    sc.render.bake.use_selected_to_active = False
    kit.so(o)
    mapas = {}
    for passe, amostras in (("POSITION", 1), ("AO", 48)):
        no = nt.nodes.new("ShaderNodeTexImage")
        no.image = bpy.data.images.new(passe, *cor.size, float_buffer=True)
        no.image.colorspace_settings.name = "Non-Color"
        nt.nodes.active = no
        sc.cycles.samples = amostras
        bpy.ops.object.bake(type=passe)
        mapas[passe] = np.empty(len(cor.pixels), "f4")
        no.image.pixels.foreach_get(mapas[passe])
        mapas[passe] = mapas[passe].reshape(-1, 4)[:, :3]
        nt.nodes.remove(no)
    c = np.empty(len(cor.pixels), "f4")
    cor.pixels.foreach_get(c)
    c = c.reshape(-1, 4)
    # a dobra comum fica como está; daí para dentro escurece até quase preto no fundo
    vao = 1 - forca * (1 - np.clip(mapas["AO"][:, :1] / 0.62, 0, 1) ** 1.3)
    c[:, :3] = np.clip(RETOQUE[nome](mapas["POSITION"], c[:, :3]) * vao, 0, 1)
    cor.pixels.foreach_set(c.ravel())
    cor.update()
    cor.pack()


def assar(alta, baixa, _assar=kit.assar):
    nome = alta.name.removesuffix("_alta")
    _assar(alta, baixa)
    tinta(baixa, nome)
    if nome in SOMBRA:
        alta.hide_render = True  # as duas estão no mesmo lugar: uma taparia a outra
        sombrear(baixa, nome)


if __name__ == "__main__":
    kit.assar, kit.reduzir = assar, reduzir
    noite.ARQUIVO, noite.VOLTA, noite.TRIS, noite.CASCA = ARQUIVO, VOLTA, TRIS, CASCA
    noite.OLHOS, noite.ROSTO, noite.FUMACA = {}, {}, {}
    kit.FINO.update(FINO)
    noite.AJUSTE = {**{n: endireitar for n in [*LINHA, *CABECA]}, "capitao": tampar_panela}
    noite.separar(sys.argv[1], sys.argv[2], sys.argv[3:])
