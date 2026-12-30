#!/usr/bin/env python3
"""Os cinco chefes das Fendas no estilo dos colossos novos (Tripo, um arquivo por chefe): o mesmo preparo de separar_noite.py e
separar_padrao.py, com os nomes de arquivo que o jogo já usa, mais triângulos e a pintura em 2048 (o relevo fica em 1024).
Depois: tools/blender/fendas.py (esqueleto e animações) e, uma vez só, tools/suavizar_detalhe.py.

  python3 tools/separar_fendas.py <pasta com guardiao/ besouro_raiz/ ... (o .obj e a textura)> <saída> [nomes...]
"""
import os
import sys

import bpy
import numpy as np
from scipy.spatial import cKDTree

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import separar_padrao as padrao

noite, kit = padrao.noite, padrao.kit
ARQUIVO = {"guardiao": "ini_guardiao", "besouro_raiz": "fen_besouro_raiz", "escoria": "fen_escoria", "escorpiao_sal": "fen_escorpiao_sal",
           "sapo_badalo": "fen_sapo_badalo"}
VOLTA = {n: 270 for n in ARQUIVO}
VOLTA["guardiao"], VOLTA["besouro_raiz"] = 275, 0
TRIS = {n: 18000 for n in ARQUIVO}
TRIS_PATA = 850  # de cada pata que se reduz sozinha (PATAS)
# musgo em lascas: reduzido direto, dobrava triângulos sobre si mesmos (cacos pretos). Antes, o corpo vira uma casca deste grão
CASCA = {"besouro_raiz": 0.003}
# asa fina: as duas faces não podem virar uma só
SOLDA = {"guardiao": 0.00005}
# linha do meio vista de cima (x, y), do rabo ao focinho: o Besouro veio com a cabeça de lado
LINHA = {"besouro_raiz": [(-0.04, 0.5), (-0.04, 0.2), (-0.04, 0), (-0.035, -0.15), (-0.012, -0.25), (0.025, -0.35), (0.06, -0.5)]}
# meio do corpo fora do meio da caixa: quanto andar em X e Y
DESLOCA = {"guardiao": (0.022, -0.05)}
# membrana fina como papel: depois de reduzida, uma face atravessa a outra. (até que grossura, quanto cada face anda para fora)
ENGROSSA = {"guardiao": (0.012, 0.0028)}
# O Besouro veio com cinco patas: as três do lado esquerdo saem do corpo e voltam dos dois lados, a da direita espelhada; as
# duas da direita somem, com o toco recolhido. (ponta, até onde andar na malha a partir dela, encaixe dentro da barriga, volta?)
PATAS = {"besouro_raiz": [((-0.255, -0.289, 0.026), 0.38, (-0.07, -0.1, 0.25), True), ((-0.312, -0.05, 0.025), 0.255, (-0.1, 0.02, 0.215), True),
                          ((-0.269, 0.275, 0.019), 0.22, (-0.12, 0.16, 0.2), True), ((0.397, -0.2, 0.032), 0.46, (0.03, -0.05, 0.27), False),
                          ((0.405, 0.128, 0.03), 0.32, (0.06, 0.12, 0.26), False)]}
TOCO = 0.13  # até onde, além do corte, o que sobra da pata tirada é puxado para dentro do corpo
# O sino na boca do Sapo-Badalo veio soldado na garganta e sem as costas, com o badalo solto no ar. Sai da malha e deixa no lugar
# a boca aberta; volta torneado em volta do mesmo eixo, com a pintura da frente espelhada atrás, para balançar. Perfis em (altura
# a partir da boca do sino, raio), do lado de fora e do de dentro; o do badalo é em volta da haste dele.
SINO = {"sapo_badalo": dict(
    boca=(-0.0084, -0.3834, 0.337), eixo=(0.1643, 0.3903, 0.9059), folga=0.014, badalo=(0.0049, 0.0121, -0.0061),
    fora=[(0, 0.127), (0.01, 0.129), (0.045, 0.1185), (0.051, 0.1105), (0.075, 0.103), (0.11, 0.0948), (0.16, 0.09), (0.195, 0.0865), (0.225, 0.067), (0.242, 0.032), (0.247, 0)],
    dentro=[(0, 0.107), (0.04, 0.1003), (0.09, 0.086), (0.15, 0.078), (0.2, 0.0705), (0.225, 0.043), (0.234, 0)],
    pendulo=[(-0.0298, 0), (-0.025, 0.0125), (-0.013, 0.0245), (0.001, 0.0278), (0.014, 0.0225), (0.024, 0.0117), (0.215, 0.0108)])}
SEPARA = (0, -2, 0)  # na hora de assar, cada peça fica longe da outra: o raio de uma acertaria a vizinha


def objeto(nome, partes, mat):
    """Objeto novo com as partes (pontos, triângulos, UV das pontas) juntas."""
    i = np.cumsum([0] + [len(p) for p, _, _ in partes])
    P, F, UV = np.concatenate([p for p, _, _ in partes]), np.concatenate([f + k for (_, f, _), k in zip(partes, i)]), np.concatenate([u for *_, u in partes])
    usa, F = np.unique(F, return_inverse=True)
    m = bpy.data.meshes.new(nome)
    m.vertices.add(len(usa))
    m.loops.add(F.size)
    m.polygons.add(F.size // 3)
    m.vertices.foreach_set("co", P[usa].astype("f4").ravel())
    m.loops.foreach_set("vertex_index", F.astype("i4").ravel())
    m.polygons.foreach_set("loop_start", np.arange(0, F.size, 3, dtype="i4"))
    m.uv_layers.new(name="UVMap").data.foreach_set("uv", UV.astype("f4").ravel())
    m.materials.append(mat)
    m.update(calc_edges=True)
    m.validate()  # triângulo repetido na beira do corte travava a redução
    m.polygons.foreach_set("use_smooth", np.ones(len(m.polygons), bool))
    o = bpy.data.objects.new(nome, m)
    bpy.context.scene.collection.objects.link(o)
    return o


def do_outro_lado(parte):
    P, F, UV = parte
    return P * [-1, 1, 1], F[:, ::-1], UV[:, ::-1]


def tornear(perfil, voltas):
    """(altura, ângulo a partir da frente, raio) de cada ponto e os triângulos de um torno; ponta de raio 0 vira um ponto só."""
    V, F, aneis = [], [], []
    for s, r in perfil:
        n = voltas if r > 0 else 1
        aneis.append(np.arange(n) + len(V))
        V += [(s, 2 * np.pi * k / voltas, r) for k in range(n)]
    for a, b in zip(aneis, aneis[1:]):
        for k in range(voltas):
            q = [a[k % len(a)], a[(k + 1) % len(a)], b[(k + 1) % len(b)], b[k % len(b)]]
            F += [f for f in ((q[0], q[1], q[2]), (q[0], q[2], q[3])) if len(set(f)) == 3]
    return np.array(V), np.array(F)


class Sino:
    """Contas em volta do eixo do sino: altura, ângulo (0 na frente do bicho) e raio."""
    def __init__(self, d):
        self.d, self.c, self.u = d, np.array(d["boca"]), np.array(d["eixo"]) / np.linalg.norm(d["eixo"])
        self.lado = np.array([1.0, 0, 0]) - self.u[0] * self.u
        self.lado /= np.linalg.norm(self.lado)
        self.frente = np.cross(self.lado, self.u)

    def ponto(self, q, meio=(0, 0, 0)):
        s, a, r = q.T[:, :, None]
        return self.c + meio + s * self.u + r * (np.cos(a) * self.frente + np.sin(a) * self.lado)

    def medir(self, P, meio=(0, 0, 0)):
        p = P - self.c - meio
        s = p @ self.u
        x, y = p @ self.lado, p @ self.frente
        return s, np.arctan2(x, y), np.hypot(x, y)

    def raio(self, s, qual="fora"):
        return np.interp(s, *np.array(self.d[qual]).T)

    def cova(self):
        """Onde o sino cabe com folga: (altura, raio)."""
        g = self.d["folga"]
        return [(-0.03, 0), (-0.03, 0.1), (-0.02, 0.127)] + [(s + (g if r < 0.05 else 0), r + g if r else 0) for s, r in self.d["fora"][1:]]


def soltar_sino(alta):
    """Tira o sino do corpo e guarda em PECAS o corpo com a boca aberta, o sino e o badalo torneados (cheios, para assar)."""
    nome = alta.name.removesuffix("_alta")
    sino, mat = Sino(SINO[nome]), alta.data.materials[0]
    P, F = kit.coords(alta).astype(float), noite.faces(alta)
    UV = np.empty(len(F) * 6, "f4")
    alta.data.uv_layers.active.data.foreach_get("uv", UV)
    UV = UV.reshape(-1, 3, 2)
    _, primeiro, junto = np.unique(P.round(6), axis=0, return_index=True, return_inverse=True)
    F = primeiro[junto.ravel()][F]
    T = P[F]
    meio, N = T.mean(1), np.cross(T[:, 1] - T[:, 0], T[:, 2] - T[:, 0])
    N /= np.linalg.norm(N, axis=1)[:, None] + 1e-15
    s, a, r = sino.medir(meio)
    sai = (N * (meio - sino.c - s[:, None] * sino.u)).sum(1) / np.maximum(r, 1e-9)  # para fora do eixo ou para dentro
    perto = (s > -0.012) & (s < 0.24)

    def pintar(V, tris, lugar, fonte):
        """UV de cada triângulo novo, tirado do triângulo do modelo mais perto do `lugar` dele."""
        fonte = np.nonzero(fonte)[0]
        k = fonte[cKDTree(meio[fonte]).query(lugar[tris].mean(1), workers=-1)[1]]
        A, B, C = T[k].transpose(1, 0, 2)
        n2 = np.cross(B - A, C - A)
        n2 /= (n2 ** 2).sum(1)[:, None]
        uv = []
        for j in range(3):
            q = lugar[tris[:, j]]
            b = (np.cross(q - A, C - A) * n2).sum(1)
            c = (np.cross(B - A, q - A) * n2).sum(1)
            uv.append((1 - b - c)[:, None] * UV[k, 0] + b[:, None] * UV[k, 1] + c[:, None] * UV[k, 2])
        return np.stack(uv, 1)

    fino = lambda perfil, passo=0.0015: [(s_, r_) for (s0, r0), (s1, r1) in zip(perfil, perfil[1:]) for s_, r_ in
                                         np.linspace((s0, r0), (s1, r1), max(2, int(np.hypot(s1 - s0, r1 - r0) / passo)), endpoint=False)] + [perfil[-1]]
    tampa = [(0, sino.d["dentro"][0][1]), (-0.0035, sino.d["dentro"][0][1] + 0.005), (-0.0035, sino.d["fora"][0][1] - 0.005), sino.d["fora"][0]]
    pecas = []
    for perfil, fonte, espelha in ((sino.d["fora"], perto & (sai > 0.3) & (np.abs(r - sino.raio(s)) < 0.007) & (np.abs(a) < 1.66), True),
                                   (tampa, perto & (np.abs(s) < 0.012) & (N @ sino.u < -0.6) & (r > 0.1) & (r < 0.135) & (np.abs(a) < 1.9), True),
                                   (sino.d["dentro"][::-1], perto & (sai < -0.3) & (np.abs(r - sino.raio(s, "dentro")) < 0.012), False)):
        q, tris = tornear(fino(perfil), 240)
        ang = (q[:, 1] + np.pi) % (2 * np.pi) - np.pi
        onde = q.copy()
        if espelha:  # as costas do sino não existem no modelo: são a frente no espelho
            onde[:, 1] = np.where(np.abs(ang) > np.pi / 2, np.sign(ang) * np.pi - ang, ang)
        pecas.append((q, tris, pintar(q, tris, sino.ponto(onde), fonte)))
    # o relevo da frente (frisos e riscos) entra no torno cheio, e daí para o mapa de normais
    q, tris, uv = pecas[0]
    ang = (q[:, 1] + np.pi) % (2 * np.pi) - np.pi
    onde = np.c_[q[:, 0], np.where(np.abs(ang) > np.pi / 2, np.sign(ang) * np.pi - ang, ang), q[:, 2]]
    fonte = np.nonzero(perto & (sai > 0.3) & (np.abs(r - sino.raio(s)) < 0.005) & (np.abs(a) < 1.66))[0]
    d, k = cKDTree(meio[fonte]).query(sino.ponto(onde), k=4, workers=-1)
    q[:, 2] = np.where(d[:, 0] < 0.004, q[:, 2] + (r[fonte][k] - sino.raio(s[fonte][k])).mean(1), q[:, 2])
    cheio = [(sino.ponto(q) + SEPARA, tris, uv) for q, tris, uv in pecas]
    haste = np.array(sino.d["badalo"])
    q, tris = tornear(fino(sino.d["pendulo"]), 96)
    onde = np.c_[np.minimum(q[:, 0], 0.11), q[:, 1:]]
    cheio.append((sino.ponto(q, haste) + 2 * np.array(SEPARA), tris, pintar(q, tris, sino.ponto(onde, haste), (r < 0.045) & (s > -0.05) & (s < 0.12))))
    leve = []
    for perfil, voltas, onde, fora in ((sino.d["dentro"][::-1] + tampa[1:3] + sino.d["fora"], 28, (0, 0, 0), 1), (sino.d["pendulo"], 12, haste, 2)):
        q, tris = tornear(perfil, voltas)
        leve.append((sino.ponto(q, onde) + fora * np.array(SEPARA), tris, np.zeros((len(tris), 3, 2))))
    # a boca: o corpo menos o sino com folga
    q, tris = tornear(sino.cova(), 72)
    cova = objeto("cova", [(sino.ponto(q), tris, np.zeros((len(tris), 3, 2)))], mat)
    corpo = objeto("aberto", [(P, F, UV)], mat)
    kit.so(corpo)
    b = corpo.modifiers.new("b", "BOOLEAN")
    b.operation, b.object, b.solver = "DIFFERENCE", cova, "MANIFOLD"
    corpo.modifiers.new("t", "TRIANGULATE")
    for x in "bt":
        bpy.ops.object.modifier_apply(modifier=x)
    bpy.data.objects.remove(cova)
    print("SINO", nome, len(F), "triângulos com ele,", len(corpo.data.polygons), "sem; torno de", sum(len(t) for _, t, _ in leve))
    PECAS[nome] = [corpo, leve]
    o = objeto("cheio", cheio, mat)
    todo = corpo.copy()
    todo.data = corpo.data.copy()
    bpy.context.scene.collection.objects.link(todo)
    noite.juntar(todo, o)
    alta.data = todo.data
    bpy.data.objects.remove(todo)


PECAS = {}  # nome -> [corpo, patas do lado esquerdo], na malha cheia (com SINO: [corpo de boca aberta, peças leves])


def patas_iguais(alta):
    """Corta cada pata onde ela ainda é um tubo inteiro, tapa os dois buracos e leva a raiz dela até o encaixe, dentro do corpo."""
    from scipy.sparse import coo_matrix
    from scipy.sparse.csgraph import dijkstra
    nome = alta.name.removesuffix("_alta")
    P, F = kit.coords(alta).astype(float), noite.faces(alta)
    UV = np.empty(len(F) * 6, "f4")
    alta.data.uv_layers.active.data.foreach_get("uv", UV)
    UV = UV.reshape(-1, 3, 2)
    _, primeiro, junto = np.unique(P.round(6), axis=0, return_index=True, return_inverse=True)
    F = primeiro[junto.ravel()][F]
    E = np.concatenate([F[:, [0, 1]], F[:, [1, 2]], F[:, [2, 0]]])
    rede = coo_matrix((np.linalg.norm(P[E[:, 0]] - P[E[:, 1]], axis=1) + 1e-9, (E[:, 0], E[:, 1])), (len(P), len(P))).tocsr()

    def beira(quais):
        """Arestas (a, b) por onde os triângulos `quais` dão para os outros, com o UV de cada ponta."""
        meu = np.tile(quais, 3)
        vai, volta = E[:, 0] * len(P) + E[:, 1], E[:, 1] * len(P) + E[:, 0]
        k = np.nonzero(meu & np.isin(vai, volta[~meu]))[0]
        f, c = k % len(F), k // len(F)
        return E[k], UV[f, c], UV[f, (c + 1) % 3]

    def tampa(pontos, L, a, b, topo):
        return pontos, np.c_[L[:, 1], L[:, 0], np.full(len(L), topo)], np.stack([b, a, np.broadcast_to(a.mean(0), a.shape)], 1)
    corpo, patas, tampas, novo_p = np.ones(len(F), bool), [], [], P.copy()
    for ponta, ate, encaixe, volta in PATAS[nome]:
        d = dijkstra(rede, directed=False, indices=np.linalg.norm(P - ponta, axis=1).argmin(), limit=ate + TOCO)
        dela = (d[F] < ate).all(1)
        corpo &= ~dela
        L, a, b = beira(dela)
        anel, novo = np.unique(L, return_inverse=True)
        novo, meio = novo.reshape(L.shape), P[anel].mean(0)
        print("PATA", nome, int(dela.sum()), "triângulos, anel de %.3f em" % np.linalg.norm(P[L[:, 0]] - P[L[:, 1]], axis=1).sum(), meio.round(3))
        if not volta:
            k = np.clip((ate + TOCO - d) / TOCO, 0, 1)[:, None]
            novo_p += (np.array(encaixe) - P) * k * k * (3 - 2 * k)
        tampas.append(tampa(np.r_[novo_p[anel], novo_p[anel].mean(0)[None]], novo[:, ::-1], b, a, len(anel)))
        if not volta:
            continue
        # a raiz: o anel do corte anda até o encaixe, afinando, e fecha
        n, encaixe = len(anel), np.array(encaixe)
        voltas = [P[anel]] + [meio + (encaixe - meio) * k + (P[anel] - meio) * (1 - 0.35 * k * k) for k in (0.33, 0.67, 1.0)]
        raiz = np.concatenate([*voltas, encaixe[None]])
        t, u = [], []
        for k in range(3):
            v, e = novo + k * n, novo + (k + 1) * n
            t += [np.c_[v[:, 1], v[:, 0], e[:, 0]], np.c_[v[:, 1], e[:, 0], e[:, 1]]]
            u += [np.stack([b, a, a], 1), np.stack([b, a, b], 1)]
        patas.append([(P, F[dela], UV[dela]), (raiz, np.concatenate(t), np.concatenate(u)), tampa(raiz, novo + 3 * n, a, b, 4 * n)])
    PECAS[nome] = [[(novo_p, F[corpo], UV[corpo]), *tampas], *patas]
    mat = alta.data.materials[0]
    o = objeto("cheia", [p for peca in PECAS[nome] for p in peca] + [do_outro_lado(p) for peca in patas for p in peca], mat)
    alta.data = o.data
    bpy.data.objects.remove(o)


def reduzir(alta, nome, _reduzir=kit.reduzir):
    """Pata solta se reduz sozinha: junto com o corpo, a solda grudaria as duas onde se cruzam. A da direita é o espelho."""
    if nome not in PECAS:
        return _reduzir(alta, nome)
    if nome in SINO:
        corpo, leve = PECAS[nome]
        kit.TRI["peca"] = kit.TRI[nome] - sum(len(t) for _, t, _ in leve)
        b = _reduzir(corpo, "peca")
        bpy.data.objects.remove(corpo)
        noite.juntar(b, objeto("sino", leve, b.data.materials[0] if b.data.materials else alta.data.materials[0]))
        b.data.materials.clear()
        noite.abrir_uv(b)
        return b
    import bmesh
    corpo, prontas = None, []
    for i, partes in enumerate(PECAS[nome]):
        o = objeto("peca", partes, alta.data.materials[0])
        if i == 0 and nome in CASCA:
            kit.so(o)
            o.data.remesh_voxel_size = CASCA[nome]
            bpy.ops.object.voxel_remesh()
            a = o.modifiers.new("a", "SMOOTH")
            a.factor, a.iterations = 0.5, 3
            o.modifiers.new("t", "TRIANGULATE")
            for x in "at":
                bpy.ops.object.modifier_apply(modifier=x)
        kit.TRI["peca"] = TRIS_PATA if i else kit.TRI[nome] - 2 * TRIS_PATA * (len(PECAS[nome]) - 1)
        b = _reduzir(o, "peca")
        bpy.data.objects.remove(o)
        if i == 0:
            corpo = b
            continue
        e = b.copy()
        e.data = b.data.copy()
        bpy.context.scene.collection.objects.link(e)
        bm = bmesh.new()
        bm.from_mesh(e.data)
        for v in bm.verts:
            v.co.x *= -1
        bmesh.ops.reverse_faces(bm, faces=bm.faces)
        bm.to_mesh(e.data)
        bm.free()
        prontas += [b, e]
    for b in prontas:
        noite.juntar(corpo, b)
    noite.abrir_uv(corpo)
    return corpo


def engrossar(alta):
    """Afasta as duas faces do que é fino: a face de trás é o ponto mais perto com a normal ao contrário."""
    nome = alta.name.removesuffix("_alta")
    fino, quanto = ENGROSSA[nome]
    P = kit.coords(alta).astype(float)
    F = noite.faces(alta)
    c = np.cross(P[F[:, 1]] - P[F[:, 0]], P[F[:, 2]] - P[F[:, 0]])
    _, junto = np.unique(P.round(5), axis=0, return_inverse=True)  # a costura do UV não pode abrir
    junto = junto.ravel()
    N = np.stack([np.bincount(junto[F].ravel(), np.repeat(c[:, k], 3)) for k in range(3)], 1)[junto]
    N /= np.linalg.norm(N, axis=1)[:, None] + 1e-12
    meio = P[F].mean(1)
    Nf = c / (np.linalg.norm(c, axis=1)[:, None] + 1e-12)
    quais = np.random.default_rng(1).permutation(len(F))[:400000]
    arv = cKDTree(np.c_[meio[quais], 0.02 * Nf[quais]])
    amostra = np.random.default_rng(2).permutation(len(P))[:200000]
    g = arv.query(np.c_[P[amostra], -0.02 * N[amostra]], workers=-1)[0]
    d = cKDTree(P[amostra]).query(P, k=6, workers=-1)[1]
    k = np.clip((fino - g[d].mean(1)) / (0.4 * fino), 0, 1)
    k = (np.bincount(junto, k) / np.bincount(junto))[junto]
    print("FINO", nome, "%.0f%% da malha, grossura de %.4f" % (100 * (k > 0.5).mean(), np.median(g[g < fino])))
    alta.data.vertices.foreach_set("co", (P + N * (k * quanto)[:, None]).astype("f4").ravel())
    alta.data.update()


def lugar_da_pintura(o, lado):
    """O ponto do corpo em cada pixel da folha (zero onde não há corpo)."""
    nt, sc = o.data.materials[0].node_tree, bpy.context.scene
    margem, sc.render.bake.margin, sc.render.bake.use_selected_to_active = sc.render.bake.margin, 0, False
    amostras, sc.cycles.samples = sc.cycles.samples, 1  # neste passe as amostras se somam: com 4 o lugar sai quatro vezes maior
    kit.so(o)
    no = nt.nodes.new("ShaderNodeTexImage")
    no.image = bpy.data.images.new("lugar", lado, lado, float_buffer=True)
    no.image.colorspace_settings.name = "Non-Color"
    nt.nodes.active = no
    bpy.ops.object.bake(type="POSITION")
    p = np.empty(lado * lado * 4, "f4")
    no.image.pixels.foreach_get(p)
    bpy.data.images.remove(no.image)
    nt.nodes.remove(no)
    sc.render.bake.margin, sc.cycles.samples = margem, amostras
    return p.reshape(lado, lado, 4)[..., :3]


# A rachadura acesa nas costas da Escória, o ponto que o bestiário manda bater: fios (x, z) vistos de trás, com a grossura em
# cada ponta. O modelo veio com o metal derretido só na frente.
RACHADURA = [[(-0.035, 0.8, 0.004), (0.014, 0.76, 0.011), (-0.02, 0.715, 0.015), (0.02, 0.67, 0.017), (-0.012, 0.625, 0.014), (0.016, 0.585, 0.01), (-0.004, 0.535, 0.004)],
             [(0.014, 0.76, 0.008), (0.06, 0.778, 0.005), (0.098, 0.767, 0.001)], [(-0.02, 0.715, 0.01), (-0.07, 0.7, 0.007), (-0.128, 0.722, 0.001)],
             [(0.02, 0.67, 0.011), (0.075, 0.65, 0.008), (0.105, 0.665, 0.005), (0.142, 0.655, 0.001)], [(-0.012, 0.625, 0.009), (-0.06, 0.6, 0.006), (-0.082, 0.57, 0.001)],
             [(0.016, 0.585, 0.007), (0.062, 0.563, 0.001)]]


def rachar(P, c, o=None):
    x, y, z = P.T.astype(float)
    # a beira é torta e quebrada, como a do metal que escorre no peito
    u = x + 0.0045 * np.sin(83 * z + 1.1) + 0.0028 * np.sin(197 * z + 40 * x) + 0.0016 * np.sin(431 * z - 60 * x)
    v = z + 0.004 * np.sin(91 * x + 0.6) + 0.0024 * np.sin(223 * x + 37 * z) + 0.0014 * np.sin(467 * x)
    fora = np.full(len(P), 9.0)  # distância até a beira da rachadura, negativa dentro
    for fio in RACHADURA:
        for (xa, za, ga), (xb, zb, gb) in zip(fio, fio[1:]):
            k = np.clip(((u - xa) * (xb - xa) + (v - za) * (zb - za)) / ((xb - xa) ** 2 + (zb - za) ** 2), 0, 1)
            fora = np.minimum(fora, np.hypot(u - xa - k * (xb - xa), v - za - k * (zb - za)) - (ga + (gb - ga) * k))
    fora[y < 0.06] = 9.0
    suave = lambda de, ate: (lambda k: (k * k * (3 - 2 * k))[:, None])(np.clip((fora - de) / (ate - de), 0, 1))
    c = c * (1 + (1 - suave(0.002, 0.05)) * [0.75, 0.1, -0.35])  # o ferro em volta, quente
    c = c * (0.3 + 0.7 * suave(0.0, 0.007))  # a beira queimada
    metal = np.array([1.0, 0.8, 0.13]) + suave(-0.012, 0.0) * [-0.06, -0.42, -0.1]
    return np.clip(metal + suave(-0.0015, 0.0015) * (c - metal), 0, 1)


def salgar(P, c, o=None):
    """O sal veio quase branco e estourava na luz do jogo: a pedra escurece e fica mais azul, os cristais das costas mais lilases.
    O bulbo do ferrão, que tinha manchas cinzas, fica lilás por inteiro, e os olhos acendem."""
    liso = lambda v, de, ate: (lambda k: (k * k * (3 - 2 * k))[:, None])(np.clip((v - de) / (ate - de), 0, 1))
    r, g, b = c.T
    luz = c @ np.array([0.3, 0.59, 0.11], "f4")
    cristal = liso(r - g, -0.015, 0.03) * liso(b - g, 0.05, 0.12) * liso(luz, 0.3, 0.45)
    pedra = np.clip(c, 0, 1) ** 1.3 * 0.93
    media = (pedra @ np.array([0.3, 0.59, 0.11]))[:, None]
    tom = np.where(media > 0.4, 0.4 + (media - 0.4) * 0.45, media)
    novo = tom + (pedra - media) * 1.25
    novo += liso(r - b, -0.1, 0.04) * 0.65 * (tom * [0.82, 1.0, 1.3] - novo)  # as pinças tinham manchas cor de areia
    novo = novo + cristal * (np.array([0.30, 0.25, 0.50]) + liso(luz, 0.25, 0.8) * [0.25, 0.21, 0.35] - novo)
    roxo = (r - g > 0.03) & (b - g > 0.05)
    bulbo = (np.linalg.norm(P - [-0.02, 0.135, 0.575], axis=1) < 0.088) & ((P - [0, 0.179, 0.62]) @ [0, -0.94, -0.35] > 0.004) & ~(roxo & (luz < 0.36))
    novo[bulbo] = np.array([0.42, 0.27, 0.80]) + liso(luz[bulbo], 0.36, 0.84) * [0.40, 0.37, 0.20]
    olho = roxo & (P[:, 1] < -0.22) & (np.minimum(np.hypot(P[:, 0] + 0.043, P[:, 2] - 0.193), np.hypot(P[:, 0] - 0.018, P[:, 2] - 0.192)) < 0.014)
    novo[olho] = np.array([0.72, 0.42, 1.0]) * (0.7 + 0.6 * luz[olho, None])
    return np.clip(novo, 0, 1)


def boca_aberta(P, c, o):
    """A boca por trás do sino nasceu sem cor, e aparece inteira quando ele cai: pele na beira, carne e escuro no fundo."""
    from mathutils import Vector
    from mathutils.bvhtree import BVHTree
    sino = Sino(SINO["sapo_badalo"])
    liso = lambda v, de, ate: (lambda k: (k * k * (3 - 2 * k))[:, None])(np.clip((v - de) / (ate - de), 0, 1))
    s, _, r = sino.medir(P)
    fundo = (P - [0, -0.375, 0.56]) @ [0, 0.92, 0.39]  # quanto está para dentro da beira dos lábios
    # é da boca o ponto que se vê do meio do vão, sem carne na frente
    meio = sino.ponto(np.array([[0.13, 0, 0]]))[0]
    arv = BVHTree.FromPolygons(kit.coords(o).tolist(), noite.faces(o).tolist())
    dentro = np.zeros(len(P), bool)
    for i in np.nonzero((r < 0.2) & (s > -0.08) & (s < 0.32) & (fundo > -0.03))[0]:
        d = Vector(P[i]) - Vector(meio)
        dentro[i] = arv.ray_cast(Vector(meio), d.normalized(), d.length - 0.004)[0] is None
    cova = np.array(sino.cova())
    t, q = np.diff(cova, axis=0), np.c_[s, r][:, None] - cova[:-1]
    k = np.clip((q * t).sum(2) / (t ** 2).sum(1), 0, 1)
    longe = np.linalg.norm(q - k[..., None] * t, axis=2).min(1)
    sem_cor = (longe < 0.0025) | dentro & (longe < 0.02) & (c.sum(1) < 1.0)
    beira = np.nonzero(~sem_cor & ~dentro & (np.abs(s - 0.1) < 0.25) & (r < 0.25) & (P[:, 2] < 0.57) & (P[:, 1] < -0.15) & (c.sum(1) > 1.1))[0]
    beira = beira[np.random.default_rng(1).permutation(len(beira))[:60000]]
    novo = c.copy()
    novo[sem_cor] = c[beira][cKDTree(P[beira]).query(P[sem_cor], k=24, workers=-1)[1]].mean(1)
    d, x = fundo[dentro], P[dentro].astype(float)
    ruga = 1 + 0.14 * np.sin(70 * x[:, 0] + 9 * np.sin(23 * x[:, 2])) * np.sin(55 * x[:, 2] + 5 * np.sin(31 * x[:, 0]))
    carne = np.array([0.36, 0.15, 0.13]) * ruga[:, None]
    escuro = np.array([0.085, 0.032, 0.034])
    ordem = np.argsort(cova[:, 0])
    canto = 1 - liso(r[dentro] - np.interp(s[dentro], *cova[ordem].T), 0.004, 0.03) * (1 - liso(d, 0.06, 0.09))  # a dobra dos lábios, no canto, segue de pele
    cor = novo[dentro] * (1 - 0.25 * liso(d, 0, 0.03) * canto)
    cor += liso(d, 0.006, 0.055) * canto * (carne - cor)
    novo[dentro] = cor + liso(d, 0.045, 0.16) * canto * (escuro - cor)
    print("BOCA", int(dentro.sum()), "pontos pintados, até %.3f de fundo" % d.max())
    # na luz do jogo a pele saía cor de palha, as folhas, verde-limão e o sino, bege: pele funda e fria, bronze quente e azinhavre
    pele = P[:, 1] > SEPARA[1] / 2
    x = np.clip(novo[~pele], 0, 1)
    luz = (x @ np.array([0.3, 0.59, 0.11]))[:, None]
    velho = liso(x[:, 1] - x[:, 0], -0.02, 0.045)
    bronze = luz * [1.34, 0.93, 0.5] + velho * luz * [-0.74, 0.25, 0.5]
    novo[~pele] = x + 0.85 * (bronze - x)
    x = np.clip(novo[pele], 0, 1)
    folha = liso(x[:, 1] - x[:, 2], 0.17, 0.25) * (P[pele, 2] > 0.35)[:, None]
    x = x ** 1.32 * 0.95 * [0.91, 1.0, 1.0]
    novo[pele] = x + folha * (x * [0.88, 0.88, 0.85] - x)
    return novo


RETOQUE = {"escoria": rachar, "escorpiao_sal": salgar, "sapo_badalo": boca_aberta}


def assar(alta, baixa, _assar=kit.assar):
    _assar(alta, baixa)
    alta.hide_render = True  # as duas estão no mesmo lugar: uma taparia a outra
    for n in list(baixa.data.materials[0].node_tree.nodes):
        if n.type != "TEX_IMAGE":
            continue
        im = n.image
        if im.name.startswith("nor"):
            im.scale(1024, 1024)
        p = np.empty(len(im.pixels), "f4")
        im.pixels.foreach_get(p)
        p = p.reshape(im.size[1], im.size[0], 4)
        if im.name.startswith("cor"):
            # o raio que passa entre duas peças deixa um caco preto: vale a cor do ponto pintado mais perto no corpo
            lugar = lugar_da_pintura(baixa, im.size[0])
            corpo = np.abs(lugar).sum(2) > 0
            furo = corpo & (p[..., :3].max(2) < 0.004)
            print("FUROS", alta.name, "%.1f%%" % (100 * furo.sum() / corpo.sum()))
            fonte = np.argwhere(corpo & ~furo)
            fonte = fonte[np.random.default_rng(1).permutation(len(fonte))[:800000]]
            q = fonte[cKDTree(lugar[fonte[:, 0], fonte[:, 1]]).query(lugar[furo], workers=-1)[1]]
            p[furo, :3] = p[q[:, 0], q[:, 1], :3]
            retoque = RETOQUE.get(alta.name.removesuffix("_alta"))
            if retoque:
                p[corpo, :3] = retoque(lugar[corpo], p[corpo, :3], baixa)
            i = padrao.distance_transform_edt(~corpo, return_distances=False, return_indices=True)
            p[..., :3] = p[i[0], i[1], :3]
        else:  # relevo pelo avesso sombreia de preto: fica liso
            p[p[..., 2] < 0.62, :3] = (0.5, 0.5, 1)
        im.pixels.foreach_set(p.ravel())
        im.update()
        im.pack()
    if alta.name.removesuffix("_alta") in SINO:
        P = kit.coords(baixa)
        P -= np.round((P[:, 1:2] + 0.1) / SEPARA[1]).clip(0) * np.array(SEPARA, "f4")
        baixa.data.vertices.foreach_set("co", P.ravel())
        baixa.data.update()


if __name__ == "__main__":
    kit.assar, kit.reduzir, kit.LADO = assar, reduzir, 2048
    kit.SOLDA.update(SOLDA)
    noite.ARQUIVO, noite.VOLTA, noite.TRIS, noite.CASCA = ARQUIVO, VOLTA, TRIS, {n: g for n, g in CASCA.items() if n not in PATAS}
    noite.OLHOS, noite.ROSTO, noite.FUMACA = {}, {}, {}
    padrao.LINHA, padrao.CABECA = LINHA, {}
    kit.DESLOCA.update(DESLOCA)
    acertos = {n: [f for f, lista in ((padrao.endireitar, LINHA), (patas_iguais, PATAS), (soltar_sino, SINO), (engrossar, ENGROSSA)) if n in lista] for n in ARQUIVO}
    noite.AJUSTE = {n: lambda alta, fs=fs: [f(alta) for f in fs] for n, fs in acertos.items() if fs}
    noite.separar(sys.argv[1], sys.argv[2], sys.argv[3:])
