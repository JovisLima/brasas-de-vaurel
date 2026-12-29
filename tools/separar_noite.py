#!/usr/bin/env python3
"""Monstros da noite (Tripo, um arquivo por monstro) no formato do jogo: frente em +Z, pés no chão, maior medida 1,
textura e relevo de 1024 assados da malha cheia. Usa as funções de separar_kit_inimigos.py.
Depois: tools/blender/noite.py (esqueleto, animações e, nos de fumaça, a máscara do que é fumaça).

  python3 tools/separar_noite.py <pasta com enfumado/ vulto/ ... (o .obj e as texturas)> <saída> [nomes...]

Quem é de fumaça sai com dois materiais: "corpo" (pano, osso, ferro, garra) e "fumaca". A fumaça esculpida são milhares
de fiapos que gastavam todos os triângulos: ela vira um volume simples e o jogo põe a fumaça de verdade em volta
(scripts/nevoa_corpo.gd), então quase todos os triângulos ficam para o que é sólido.
"""
import os
import sys

import bpy
import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import separar_kit_inimigos as kit

ARQUIVO = {"enfumado": "ini_enfumado", "vulto": "ini_vulto", "rastejante": "ini_rastejante", "cuspidor": "ini_cuspidor",
           "bruto": "ini_bruto", "bruto_elite": "ini_bruto_negro", "pavio": "ini_pavio", "asa": "ini_asa",
           # os do Charco que tinham o mesmo defeito: bruma de mármore e pulo sem perna
           "brumeiro": "ini_brumeiro", "lodinho": "ini_lodinho", "sapinho": "ini_sapinho"}
# graus em volta do eixo de pé até a frente ficar em -Y no Blender
VOLTA = {n: 270 for n in ARQUIVO}
VOLTA["rastejante"] = 276
TRIS = {"enfumado": 8000, "vulto": 7500, "rastejante": 7000, "cuspidor": 7500, "bruto": 9500, "bruto_elite": 9000, "pavio": 7500, "asa": 6500,
        "brumeiro": 7500, "lodinho": 7000, "sapinho": 7500}
# corrente, viga e corpo encavalados travavam a redução: antes, a malha cheia vira uma casca só com este grão
CASCA = {"bruto": 0.005}
# olhos que se apagaram ao tirar a luz da pintura: ponto e raio de cada um, pintados de novo na cor que acende
LILAS, BRASA, CIANO = (0.66, 0.32, 1.0), (1.0, 0.55, 0.12), (0.4, 0.9, 1.0)
# (x, z, raio): o fundo é o que se vê de frente naquele ponto
OLHOS = {
    "enfumado": ([(-0.046, 0.79, 0.013), (0.02, 0.79, 0.013)], LILAS),
    "vulto": ([(-0.013, 0.879, 0.012), (0.026, 0.879, 0.012)], LILAS),
    "rastejante": ([(-0.061, 0.28, 0.021), (0.035, 0.299, 0.021)], LILAS),
    "bruto": ([(0.007, 0.742, 0.011), (0.041, 0.742, 0.011)], LILAS),
    "pavio": ([(-0.011, 0.822, 0.009), (0.015, 0.822, 0.009)], BRASA),
    "brumeiro": ([(-0.039, 0.592, 0.014), (0.049, 0.567, 0.014)], CIANO),
    "lodinho": ([(-0.034, 0.347, 0.013), (0.094, 0.341, 0.013)], BRASA),
}
# cara no meio da fumaça (olhos e dentes): aumentada e puxada para a frente, com triângulos só dela
ROSTO = {"rastejante": ((-0.01, 0.235), 1.95, 0.05, 700)}
# acerto da malha cheia antes de tudo (usado por separar_padrao.py)
AJUSTE = {}


def cor_das_faces(o):
    """Cor da pintura no meio de cada triângulo (0..1, como está na imagem)."""
    img = imagem(o)
    w, h = img.size
    px = np.empty(w * h * 4, "f4")
    img.pixels.foreach_get(px)
    uv = np.empty(len(o.data.loops) * 2, "f4")
    o.data.uv_layers.active.data.foreach_get("uv", uv)
    uv = uv.reshape(-1, 3, 2).mean(1) % 1.0
    return px.reshape(h, w, 4)[np.minimum((uv[:, 1] * h).astype(int), h - 1), np.minimum((uv[:, 0] * w).astype(int), w - 1), :3]


def imagem(o):
    t = o.data.materials[0].node_tree
    return next(l.from_node for l in t.links if l.to_socket.name == "Base Color").image


def faces(o):
    F = np.empty(len(o.data.polygons) * 3, int)
    o.data.polygons.foreach_get("vertices", F)
    return F.reshape(-1, 3)


def acender(o, pontos, cor):
    """Pinta a cor dos olhos na textura cheia, nos triângulos perto de cada ponto."""
    img = imagem(o)
    w, h = img.size
    px = np.empty(w * h * 4, "f4")
    img.pixels.foreach_get(px)
    px = px.reshape(h, w, 4)
    P = kit.coords(o)[faces(o)]
    uv = np.empty(len(o.data.loops) * 2, "f4")
    o.data.uv_layers.active.data.foreach_get("uv", uv)
    uv = uv.reshape(-1, 3, 2)
    g = np.array([(a, b, 1 - a - b) for a in np.linspace(0, 1, 6) for b in np.linspace(0, 1, 6) if a + b <= 1.001])
    meio = P.mean(1)
    for x, z, r in pontos:
        perto = np.hypot(meio[:, 0] - x, meio[:, 2] - z) < 0.5 * r
        if not perto.any():
            print("OLHO sem malha perto", (x, z))
            continue
        c = np.array((x, meio[perto, 1].min(), z))
        q = np.nonzero(np.linalg.norm(meio - c, axis=1) < r * 2)[0]
        p3 = np.einsum("gk,fkc->fgc", g, P[q])
        k = np.clip(1.5 - np.linalg.norm((p3 - c) * (1, 0.6, 1.5), axis=2) / r, 0, 1)[..., None]  # amendoado
        u = np.einsum("gk,fkc->fgc", g, uv[q]) % 1.0
        i, j = np.minimum((u[..., 1] * h).astype(int), h - 1), np.minimum((u[..., 0] * w).astype(int), w - 1)
        px[i, j, :3] = px[i, j, :3] * (1 - k) + np.array(cor) * k
    img.pixels.foreach_set(px.ravel())
    img.update()
    img.pack()  # sem isto o assado lê o arquivo do disco, sem os olhos


# ---------------------------------------------------------------- o que é fumaça: c = cor, p = posição do triângulo
def fumaca_enfumado(c, p):
    azul = c[:, 2] - c[:, 0] > 0.02
    mao = (p[:, 2] < 0.2) & (np.abs(p[:, 0]) > 0.24) & (p[:, 1] < -0.05)
    capuz = (p[:, 1] < -0.1) & (p[:, 2] > 0.68) & (np.abs(p[:, 0]) < 0.14)
    return azul & ~mao & ~capuz


def fumaca_vulto(c, p):
    return (p[:, 2] < 0.62) & (np.abs(p[:, 0]) < 0.095) & (c[:, 2] - c[:, 0] > 0.012) & (p[:, 1] < 0.03)


def fumaca_rastejante(c, p):
    return (c[:, 2] - c[:, 0] > 0.0) & (p[:, 1] < -0.18) & (np.abs(p[:, 0]) < 0.17) & (p[:, 2] < 0.5)


def fumaca_brumeiro(c, p):
    olhos = (p[:, 2] > 0.53) & (np.abs(p[:, 0]) < 0.1) & (p[:, 1] < -0.05)
    return (c[:, 2] - c[:, 0] > 0.04) & ~olhos


# regra, triângulos e recheio (cápsulas: a, b, raio)
FUMACA = {
    "enfumado": (fumaca_enfumado, 1500, [((0, 0.03, 0.62), (0, 0.0, 0.8), 0.1), ((0, 0.0, 0.8), (0, -0.17, 0.82), 0.05),
                                         ((0.05, 0.02, 0.76), (0.29, 0.02, 0.64), 0.055), ((-0.05, 0.02, 0.76), (-0.29, 0.02, 0.64), 0.055)]),
    "vulto": (fumaca_vulto, 700, []),
    "rastejante": (fumaca_rastejante, 700, [((-0.04, -0.27, 0.3), (-0.02, -0.1, 0.33), 0.12)]),
    "brumeiro": (fumaca_brumeiro, 900, [((0, 0.03, 0.42), (0, 0.05, 0.58), 0.11)]),
}


def dividir(alta, regra, grao=0.012):
    """Triângulos de fumaça; a escolha é da maioria em cada cubinho, para a pintura não picotar a borda."""
    p = kit.coords(alta)[faces(alta)].mean(1)
    f = regra(cor_das_faces(alta), p).astype(float)
    for desloca in (0.0, 0.5):
        q = np.floor(p / grao + desloca).astype(int)
        q -= q.min(0)
        chave = q[:, 0] + (q[:, 0].max() + 1) * (q[:, 1] + (q[:, 1].max() + 1) * q[:, 2])
        _, quem = np.unique(chave, return_inverse=True)
        media = np.bincount(quem, f) / np.bincount(quem)
        f = media[quem]
    return f > 0.5


def rosto(alta, nome):
    """Triângulos dos olhos e dos dentes, já aumentados e à frente da fumaça na própria malha cheia (o assado vê o mesmo)."""
    (cx, cz), aumento, frente, _ = ROSTO[nome]
    co = kit.coords(alta)
    F = faces(alta)
    p = co[F].mean(1)
    c = cor_das_faces(alta)
    dente = (c[:, 0] - c[:, 2] > 0.02) & (np.abs(p[:, 0] - cx) < 0.085) & (np.abs(p[:, 2] - cz + 0.045) < 0.045) & (p[:, 1] < -0.29)
    olho = np.zeros(len(F), bool)
    for x, z, r in OLHOS[nome][0]:
        perto = np.hypot(p[:, 0] - x, p[:, 2] - z) < 0.5 * r
        olho |= np.linalg.norm((p - (x, p[perto, 1].min(), z)) * (1, 0.6, 1.5), axis=1) < 1.35 * r
    quais = dente | olho
    vs = np.unique(F[quais])
    meio = np.array((cx, co[vs, 1].mean(), cz))
    co[vs] = meio + (co[vs] - meio) * (aumento, 1.2, aumento) - (0, frente, 0)
    alta.data.vertices.foreach_set("co", co.astype("f4").ravel())
    alta.data.update()
    print("ROSTO", nome, "dentes", dente.sum(), "olhos", olho.sum())
    return quais


def so_faces(alta, quais, nome):
    o = alta.copy()
    o.data = alta.data.copy()
    o.name = nome
    bpy.context.scene.collection.objects.link(o)
    import bmesh
    bm = bmesh.new()
    bm.from_mesh(o.data)
    bm.faces.ensure_lookup_table()
    bmesh.ops.delete(bm, geom=[bm.faces[k] for k in np.nonzero(~quais)[0]], context="FACES")
    bm.to_mesh(o.data)
    bm.free()
    return o


def volume(pts, recheio, tris, grao=0.012):
    """A fumaça esculpida (casca de fiapos) como um volume cheio e liso: enche os vãos entre os pontos dela. `recheio`:
    cápsulas (a, b, raio) onde a escultura é oca ou o pano escondia, como o peito atrás das costelas."""
    from scipy import ndimage as nd
    lo = pts.min(0) - 0.12
    n = np.ceil((pts.max(0) + 0.12 - lo) / grao).astype(int)
    cheio = np.zeros(n, bool)
    q = ((pts - lo) / grao).astype(int)
    cheio[q[:, 0], q[:, 1], q[:, 2]] = True
    bola = np.linalg.norm(np.indices((9, 9, 9)) - 4, axis=0) <= 4.1
    cheio = nd.binary_closing(cheio, bola)
    for z in range(n[2]):  # a escultura é uma casca: cada fatia de cima a baixo fica cheia
        cheio[:, :, z] = nd.binary_fill_holes(cheio[:, :, z])
    g = np.stack(np.meshgrid(*(np.arange(k) for k in n), indexing="ij"), -1) * grao + lo + grao / 2
    for a, b, r in recheio:
        a, b = np.array(a, float), np.array(b, float)
        u = np.clip(((g - a) @ (b - a)) / max(1e-9, ((b - a) ** 2).sum()), 0, 1)[..., None]
        cheio |= np.linalg.norm(g - (a + (b - a) * u), axis=-1) < r
    cheio = nd.gaussian_filter(cheio.astype(float), 1.4) > 0.5
    ilhas, quantas = nd.label(cheio)
    if quantas:
        tam = nd.sum(cheio, ilhas, range(1, quantas + 1))
        cheio &= np.isin(ilhas, 1 + np.nonzero(tam > 0.03 * tam.max())[0])
    # as paredes entre cheio e vazio viram a malha
    V, F, ids = [], [], {}
    def canto(c):
        if c not in ids:
            ids[c] = len(V)
            V.append(lo + np.array(c) * grao)
        return ids[c]
    for eixo in range(3):
        o1, o2 = [e for e in range(3) if e != eixo]
        for sentido in (1, -1):
            fora = cheio & ~np.roll(cheio, -sentido, axis=eixo)
            for c in np.argwhere(fora):
                base = c.copy()
                base[eixo] += 1 if sentido > 0 else 0
                qs = []
                for a, b in ((0, 0), (1, 0), (1, 1), (0, 1)):
                    v = base.copy()
                    v[o1] += a
                    v[o2] += b
                    qs.append(canto(tuple(int(x) for x in v)))
                F.append(qs if (sentido > 0) == (eixo != 1) else qs[::-1])
    me = bpy.data.meshes.new("fumo")
    me.from_pydata([tuple(v) for v in V], [], F)
    o = bpy.data.objects.new("fumo", me)
    bpy.context.scene.collection.objects.link(o)
    kit.so(o)
    s = o.modifiers.new("s", "SMOOTH")
    s.iterations = 8
    bpy.ops.object.modifier_apply(modifier="s")
    d = o.modifiers.new("d", "DECIMATE")
    d.ratio = min(1.0, tris / max(1, 2 * len(o.data.polygons)))
    bpy.ops.object.modifier_apply(modifier="d")
    bpy.ops.object.shade_smooth()
    o.data.uv_layers.new(name="UVMap")
    return o


def juntar(o, outro):
    bpy.ops.object.select_all(action="DESELECT")
    outro.select_set(True)
    o.select_set(True)
    bpy.context.view_layer.objects.active = o
    bpy.ops.object.join()


def abrir_uv(o):
    import math
    kit.so(o)
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.uv.smart_project(angle_limit=math.radians(66), margin_method="FRACTION", island_margin=3 / kit.LADO, area_weight=0.3)
    bpy.ops.uv.select_all(action="SELECT")
    bpy.ops.uv.pack_islands(rotate=True, margin_method="FRACTION", margin=3 / kit.LADO)
    bpy.ops.object.mode_set(mode="OBJECT")


def separar(origem, saida, quais):
    os.makedirs(saida, exist_ok=True)
    kit.YAW.update(VOLTA)
    kit.TRI.update(TRIS)
    kit.SOLDA["asa"] = 0.00005
    for nome in quais or list(ARQUIVO):
        o = kit.carregar(origem, nome)
        alta = kit.separar_uma(o, np.zeros(len(o.data.polygons), int), 0, nome)
        bpy.data.objects.remove(o)
        if nome in AJUSTE:
            AJUSTE[nome](alta)
        if os.environ.get("SIMETRIA"):
            print("SIMETRIA", nome, kit.simetria(kit.coords(alta)))
        if nome in OLHOS:
            acender(alta, *OLHOS[nome])
        n_solido = None
        if nome in FUMACA:
            regra, tris, recheio = FUMACA[nome]
            f = dividir(alta, regra)
            cara = rosto(alta, nome) if nome in ROSTO else np.zeros(len(f), bool)
            duro = so_faces(alta, ~f & ~cara, "duro")
            baixa = kit.reduzir(duro, nome)
            bpy.data.objects.remove(duro)
            n_solido = len(baixa.data.polygons)
            if cara.any():
                kit.TRI["cara"] = ROSTO[nome][3]
                juntar(baixa, kit.reduzir(so_faces(alta, cara, "cara"), "cara"))
                n_solido = len(baixa.data.polygons)
            fumo = volume(kit.coords(alta)[faces(alta)[f & ~cara]].mean(1), recheio, tris)
            print("FUMACA", nome, "%.0f%% da malha" % (100 * f.mean()), "sólido", n_solido, "fumaça", len(fumo.data.polygons))
            juntar(baixa, fumo)
            abrir_uv(baixa)
        elif nome in CASCA:
            c = so_faces(alta, np.ones(len(alta.data.polygons), bool), "casca")
            kit.so(c)
            c.data.remesh_voxel_size = CASCA[nome]
            bpy.ops.object.voxel_remesh()
            t = c.modifiers.new("t", "TRIANGULATE")  # a conta de TRIS é em triângulos
            bpy.ops.object.modifier_apply(modifier=t.name)
            baixa = kit.reduzir(c, nome)
            bpy.data.objects.remove(c)
        else:
            baixa = kit.reduzir(alta, nome)
        kit.assar(alta, baixa)
        if n_solido:
            m = baixa.data.materials[0].copy()
            m.name = "fumaca"
            baixa.data.materials.append(m)
            baixa.data.polygons.foreach_set("material_index", (np.arange(len(baixa.data.polygons)) >= n_solido).astype("i4"))
        kit.exportar(baixa, os.path.join(saida, ARQUIVO[nome] + ".glb"))
        P = kit.coords(baixa)
        print("PRONTO", nome, len(baixa.data.polygons), "caixa", P.min(0).round(3), P.max(0).round(3))


if __name__ == "__main__":
    separar(sys.argv[1], sys.argv[2], sys.argv[3:])
