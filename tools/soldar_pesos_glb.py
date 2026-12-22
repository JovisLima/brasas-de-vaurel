# Iguala os pesos dos vértices que ficam no mesmo lugar (emendas da textura) num .glb já pronto, sem mexer em
# mais nada: para modelos que não passam por tools/blender (lá, rig_lib.soldar_pesos faz o mesmo ao exportar).
#
#   python3 tools/soldar_pesos_glb.py assets/modelos/tripo/col_silencio.glb
import json
import struct
import sys

import numpy as np

TIPOS = {5121: "<u1", 5123: "<u2", 5126: "<f4"}


def soldar(caminho):
    dados = bytearray(open(caminho, "rb").read())
    n = struct.unpack("<I", dados[12:16])[0]
    j = json.loads(dados[20:20 + n])
    base = 28 + n

    def vista(i, colunas):
        a = j["accessors"][i]
        v = j["bufferViews"][a["bufferView"]]
        t = np.dtype(TIPOS[a["componentType"]])
        passo = v.get("byteStride") or colunas * t.itemsize
        inicio = base + v.get("byteOffset", 0) + a.get("byteOffset", 0)
        return np.ndarray((a["count"], colunas), t, dados, inicio, (passo, t.itemsize))

    mudou = 0
    for malha in j["meshes"]:
        for p in malha["primitives"]:
            at = p["attributes"]
            if "JOINTS_0" not in at:
                continue
            ossos, pesos = vista(at["JOINTS_0"], 4), vista(at["WEIGHTS_0"], 4)
            cheio = 1.0 if pesos.dtype.kind == "f" else float(np.iinfo(pesos.dtype).max)
            _, grupo, quantos = np.unique(np.round(vista(at["POSITION"], 3), 5), axis=0, return_inverse=True, return_counts=True)
            grupo = grupo.ravel()
            soma = np.zeros((len(quantos), int(ossos.max()) + 1))
            for k in range(4):
                np.add.at(soma, (grupo, ossos[:, k].astype(int)), pesos[:, k] / cheio)
            maiores = np.argsort(-soma, axis=1)[:, :4]
            w = np.take_along_axis(soma, maiores, 1)
            w /= np.maximum(w.sum(1, keepdims=True), 1e-9)
            if cheio > 1:
                w = np.round(w * cheio)
                w[:, 0] += cheio - w.sum(1)  # a soma continua exata depois de arredondar
            juntos = quantos[grupo] > 1
            ossos[juntos] = maiores[grupo][juntos]
            pesos[juntos] = w[grupo][juntos]
            mudou += int(juntos.sum())
    open(caminho, "wb").write(dados)
    print(caminho, "vértices soldados:", mudou)


for c in sys.argv[1:]:
    soldar(c)
