"""Pontos por dentro do corpo dos colossos de pedra e gelo, para a morte deles.

Quando o corpo racha em blocos (scripts/vfx/quebra.gdshaderinc), a malha é só a casca. Em cada ponto daqui nasce uma
pedra maciça que cai junto com o bloco em volta dela: é o miolo. Cada ponto fica preso ao osso que manda naquela parte.

Rodar de novo quando o modelo ou os pesos mudarem (~10 s), da pasta do jogo:
    ~/bpyenv/bin/python tools/blender/miolos_colossos.py
Escreve scripts/vfx_golpes/miolos.gd.
"""
import json
import struct

import bpy  # noqa: F401 (traz o mathutils)
import numpy as np
from mathutils import Vector
from mathutils.bvhtree import BVHTree

# modelo, tamanho do bloco com que ele quebra (m no jogo) e altura dele no jogo
QUEM = {
    "eco": ("col_eco", 1.5),
    "sentinela": ("col_sentinela", 1.2),
    "carapacu": ("col_carapacu", 1.5),
}
ALTURA = {"eco": 13.8, "sentinela": 10.1, "carapacu": 10.8}
MAXIMO = {"eco": 330, "sentinela": 330, "carapacu": 130}
# corpo de cascas que se cruzam (bola de junta e miolo de ombro por dentro da pedra): dentro é estar dentro de qualquer uma, e a
# procura é mais fina, porque sobra pouco lugar longe das paredes
CASCAS = ("sentinela",)


def ler_glb(caminho):
    dados = open(caminho, "rb").read()
    tam = struct.unpack("<I", dados[12:16])[0]
    doc = json.loads(dados[20:20 + tam])
    bino = dados[20 + tam + 8:]

    def acessor(i):
        a = doc["accessors"][i]
        v = doc["bufferViews"][a["bufferView"]]
        tipo = {5120: "i1", 5121: "u1", 5122: "<i2", 5123: "<u2", 5125: "<u4", 5126: "<f4"}[a["componentType"]]
        n = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4, "MAT4": 16}[a["type"]]
        ini = v.get("byteOffset", 0) + a.get("byteOffset", 0)
        larg = np.dtype(tipo).itemsize * n
        passo = v.get("byteStride", larg)
        cru = np.frombuffer(bino, np.uint8, count=passo * (a["count"] - 1) + larg, offset=ini)
        idx = np.arange(a["count"])[:, None] * passo + np.arange(larg)[None, :]
        return np.frombuffer(cru[idx].tobytes(), tipo).reshape(a["count"], n)

    pele = doc["skins"][0]
    nomes = [doc["nodes"][j]["name"] for j in pele["joints"]]
    ibm = acessor(pele["inverseBindMatrices"]).reshape(-1, 4, 4).transpose(0, 2, 1).astype(float)
    pos, tri, ju, pe = [], [], [], []
    soma = 0
    for no in doc["nodes"]:
        if "mesh" not in no or "skin" not in no:
            continue
        for p in doc["meshes"][no["mesh"]]["primitives"]:
            at = p["attributes"]
            v = acessor(at["POSITION"]).astype(float)
            pos.append(v)
            tri.append(acessor(p["indices"]).reshape(-1, 3).astype(int) + soma)
            ju.append(acessor(at["JOINTS_0"]).astype(int))
            w = acessor(at["WEIGHTS_0"]).astype(float)
            pe.append(w / np.maximum(1e-9, w.sum(1, keepdims=True)))
            soma += len(v)
    return nomes, ibm, np.concatenate(pos), np.concatenate(tri), np.concatenate(ju), np.concatenate(pe)


def dentro(arv, p, cascas):
    """Conta quantas vezes três raios saem do corpo; a maioria decide. cascas: conta de quantas ele está dentro."""
    votos = 0
    for d in (Vector((0.31, 0.93, 0.2)), Vector((-0.87, 0.2, 0.45)), Vector((0.2, -0.35, -0.91))):
        d = d.normalized()
        o, n, fora = Vector(p), 0, 0
        while n < 60:
            bate, nor, _i, _dist = arv.ray_cast(o, d)
            if bate is None:
                break
            n += 1
            fora += 1 if nor.dot(d) > 0 else -1
            o = bate + d * 1e-4
        votos += fora > 0 if cascas else n % 2
    return votos >= 2


def pontos(quem):
    modelo, tam = QUEM[quem]
    nomes, ibm, pos, tri, ju, pe = ler_glb("assets/modelos/tripo/%s.glb" % modelo)
    esc = ALTURA[quem] / (pos[:, 1].max() - pos[:, 1].min())  # metros do jogo por unidade do modelo
    arv = BVHTree.FromPolygons([Vector(v) for v in pos], tri.tolist())
    sorte = np.random.default_rng(7)
    passo, longe = (0.27, 0.17) if quem in CASCAS else (0.42, 0.22)
    passo /= esc
    lo, hi = pos.min(0), pos.max(0)
    eixos = [np.arange(lo[i] + passo * 0.5, hi[i], passo) for i in range(3)]
    grade = np.stack(np.meshgrid(*eixos, indexing="ij"), -1).reshape(-1, 3)
    grade = grade + sorte.uniform(-0.3, 0.3, grade.shape) * passo
    cand = []
    for p in grade:
        perto, _n, i, d = arv.find_nearest(Vector(p))
        if perto is None or d * esc < longe or not dentro(arv, p, quem in CASCAS):
            continue
        # o osso que mais pesa no triângulo mais perto
        w = np.zeros(len(nomes))
        for v in tri[i]:
            np.add.at(w, ju[v], pe[v])
        cand.append((min(d * esc, tam * 0.5), p, int(w.argmax())))
    # as maiores primeiro; cada uma longe o bastante das que já entraram
    cand.sort(key=lambda c: -c[0] - 0.05 * sorte.random())
    fica = []
    for folga in (0.95, 0.75, 0.6):
        for r, p, o in cand:
            if len(fica) >= MAXIMO[quem]:
                break
            if all(np.linalg.norm(p - q) * esc > folga * (r + s) for s, q, _o in fica):
                fica.append((r, p, o))
    usados = sorted({o for _r, _p, o in fica})
    lista = []
    for r, p, o in fica:
        q = ibm[o] @ np.append(p, 1.0)
        lista.append([usados.index(o), *q[:3], r / esc])
    print("%s: %d pontos em %d ossos (de %d candidatos), raio %.2f a %.2f m" % (quem, len(lista), len(usados), len(cand),
          esc * min(c[4] for c in lista), esc * max(c[4] for c in lista)))
    return [nomes[o] for o in usados], lista


def principal():
    linhas = ["## Gerado por tools/blender/miolos_colossos.py: não editar à mão.",
              "## Pontos por dentro do corpo: índice do osso, lugar em relação a ele (já com o repouso descontado) e raio.",
              "extends RefCounted", "", "const TUDO := {"]
    for quem in QUEM:
        ossos, lista = pontos(quem)
        nums = []
        for i, x, y, z, r in lista:
            nums.append("%d, %.4g, %.4g, %.4g, %.3g" % (i, x, y, z, r))
        linhas.append('\t"%s": {' % quem)
        linhas.append('\t\t"ossos": [%s],' % ", ".join('"%s"' % o for o in ossos))
        linhas.append('\t\t"pontos": [')
        for k in range(0, len(nums), 6):
            linhas.append("\t\t\t" + ", ".join(nums[k:k + 6]) + ",")
        linhas.append("\t\t],")
        linhas.append("\t},")
    linhas.append("}")
    open("scripts/vfx_golpes/miolos.gd", "w", encoding="utf-8").write("\n".join(linhas) + "\n")


principal()
