# Refaz só os clipes de uma criatura que já está no jogo. A malha, os pesos e a pintura do .glb foram acertados depois da
# exportação (tools/pesos_criatura.py, costas pintadas) e reexportar traria os velhos de volta: aqui o esqueleto sai do
# próprio arquivo, a animação roda de novo e só os quadros-chave são trocados dentro dele.
#
#   python3 tools/blender/refazer_clipes.py assets/modelos/tripo/kit_caranguejo.glb [clipes...]    (sem clipes: todos)
#
# A linha PASSO vai para "marcha" em scripts/inimigo_tripo.gd.
import json
import os
import struct
import sys
import tempfile

import numpy as np

_aqui = os.path.dirname(os.path.abspath(__file__))
_chamado, _alvo = __name__ == "__main__", os.path.splitext(os.path.basename(sys.argv[1]))[0]
__name__ = "refazer_clipes"
exec(open(os.path.join(_aqui, "kit_inimigos.py" if _alvo.startswith("kit_") else "antigos.py"), encoding="utf-8").read(), globals())


def ler_glb(caminho):
    d = open(caminho, "rb").read()
    n = struct.unpack("<I", d[12:16])[0]
    return json.loads(d[20:20 + n]), d[28 + n:]


def pedaco(j, b, i):
    """Bytes de um acessor (os do exportador do Blender não são intercalados)."""
    a = j["accessors"][i]
    bv = j["bufferViews"][a["bufferView"]]
    ini = bv.get("byteOffset", 0) + a.get("byteOffset", 0)
    tam = {5120: 1, 5121: 1, 5122: 2, 5123: 2, 5125: 4, 5126: 4}[a["componentType"]] * {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4, "MAT4": 16}[a["type"]]
    return b[ini:ini + tam * a["count"]]


def esqueleto_do_arquivo(j, b, comprimento):
    """Mesmos ossos do .glb, no mesmo lugar e com os mesmos eixos. comprimento: {osso: m}, que o arquivo não guarda."""
    pele = j["skins"][0]
    ibm = np.frombuffer(pedaco(j, b, pele["inverseBindMatrices"]), np.float32).reshape(-1, 4, 4).transpose(0, 2, 1)
    para_blender = Matrix(((1, 0, 0, 0), (0, 0, -1, 0), (0, 1, 0, 0), (0, 0, 0, 1)))
    pai = {c: i for i, n in enumerate(j["nodes"]) for c in n.get("children", [])}
    M = {no: para_blender @ Matrix(np.linalg.inv(m.astype(float)).tolist()) for no, m in zip(pele["joints"], ibm)}
    nome = {no: j["nodes"][no]["name"] for no in M}

    def fundo(no):
        return 0 if pai.get(no) not in M else 1 + fundo(pai[no])
    ordem = sorted(M, key=lambda no: (fundo(no), nome[no]))
    arm = criar_armadura([{"nome": "raiz", "cabeca": (0, 0, 0), "cauda": (0, 0.1, 0), "deforma": False}] + [
        {"nome": nome[no], "cabeca": M[no].translation, "cauda": M[no] @ Vector((0, comprimento[nome[no]], 0)), "pai": nome.get(pai.get(no), "raiz")} for no in ordem])
    bpy.context.view_layer.objects.active = arm
    bpy.ops.object.mode_set(mode='EDIT')
    for no in ordem:
        o = arm.data.edit_bones[nome[no]]
        o.align_roll(M[no].to_3x3() @ Vector((0, 0, 1)))
    bpy.ops.object.mode_set(mode='OBJECT')
    erro = max((arm.data.bones[nome[no]].matrix_local - M[no])[i][k] for no in ordem for i in range(3) for k in range(4))
    assert abs(erro) < 2e-3, f"esqueleto saiu torto: {erro}"
    return arm


def trocar_clipes(destino, novo, clipes):
    """Passa os clipes do arquivo `novo` para o `destino`, osso por osso, e joga fora os quadros velhos."""
    (j, b), (jn, bn) = ler_glb(destino), ler_glb(novo)
    onde = {n.get("name"): i for i, n in enumerate(j["nodes"])}
    feitos = {a["name"]: a for a in jn["animations"]}
    dados = {}  # bufferView novo -> bytes

    def copiar(i, cache):
        if i not in cache:
            a = {k: v for k, v in jn["accessors"][i].items() if k != "byteOffset"}
            dados[len(j["bufferViews"])] = pedaco(jn, bn, i)
            a["bufferView"] = len(j["bufferViews"])
            j["bufferViews"].append({"buffer": 0})
            cache[i] = len(j["accessors"])
            j["accessors"].append(a)
        return cache[i]
    cache = {}
    for a in j["animations"]:
        if a["name"] not in clipes:
            continue
        n = feitos[a["name"]]
        a["samplers"] = [{**s, "input": copiar(s["input"], cache), "output": copiar(s["output"], cache)} for s in n["samplers"]]
        a["channels"] = [{"sampler": c["sampler"], "target": {"node": onde[jn["nodes"][c["target"]["node"]]["name"]], "path": c["target"]["path"]}} for c in n["channels"]]
    # acessores e pedaços que ninguém usa mais saem do arquivo
    usos = []  # (dicionário, chave) de cada referência a um acessor
    for m in j["meshes"]:
        for p in m["primitives"]:
            usos += [(p["attributes"], k) for k in p["attributes"]] + ([(p, "indices")] if "indices" in p else []) + [(t, k) for t in p.get("targets", []) for k in t]
    usos += [(s, "inverseBindMatrices") for s in j.get("skins", [])] + [(s, k) for a in j["animations"] for s in a["samplers"] for k in ("input", "output")]
    vivos = sorted({d[k] for d, k in usos})
    lugar = {v: i for i, v in enumerate(vivos)}
    for d, k in usos:
        d[k] = lugar[d[k]]
    j["accessors"] = [j["accessors"][v] for v in vivos]
    pedacos = [(x, "bufferView") for x in j["accessors"] + j.get("images", []) if "bufferView" in x]
    vivos = sorted({d[k] for d, k in pedacos})
    lugar = {v: i for i, v in enumerate(vivos)}
    corpo, vistas = bytearray(), []
    for v in vivos:
        bv = j["bufferViews"][v]
        cru = dados[v] if v in dados else b[bv.get("byteOffset", 0):bv.get("byteOffset", 0) + bv["byteLength"]]
        corpo += b"\0" * (-len(corpo) % 4)
        vistas.append({**bv, "byteOffset": len(corpo), "byteLength": len(cru)})
        corpo += cru
    corpo += b"\0" * (-len(corpo) % 4)
    for d, k in pedacos:
        d[k] = lugar[d[k]]
    j["bufferViews"], j["buffers"] = vistas, [{"byteLength": len(corpo)}]
    texto = json.dumps(j, separators=(",", ":"), ensure_ascii=False).encode()
    texto += b" " * (-len(texto) % 4)
    with open(destino, "wb") as f:
        f.write(struct.pack("<4sII", b"glTF", 2, 28 + len(texto) + len(corpo)) + struct.pack("<I4s", len(texto), b"JSON") + texto)
        f.write(struct.pack("<I4s", len(corpo), b"BIN\0") + corpo)


def refazer(caminho, clipes=()):
    j, b = ler_glb(caminho)
    m = importar(caminho)
    pesos = {g.name for g in m.vertex_groups}
    # o comprimento da ponta de cada membro só existe na receita: monta o esqueleto dela para medir
    for a in list(bpy.data.actions):
        bpy.data.actions.remove(a)
    m.modifiers.clear()
    for o in [o for o in bpy.data.objects if o.type == 'ARMATURE']:
        bpy.data.objects.remove(o)
    receita = CRIATURAS[_alvo]["rig"](m, Grafo(m, voxel=VOXEL.get(_alvo, 0.01)))
    comp = {o.name: o.length for o in receita.data.bones}
    bpy.data.objects.remove(receita)
    arm = esqueleto_do_arquivo(j, b, comp)
    m.parent = arm
    m.modifiers.new("Armature", 'ARMATURE').object = arm
    assert pesos <= {o.name for o in arm.data.bones}
    CRIATURAS[_alvo]["anim"](arm)
    with tempfile.TemporaryDirectory() as pasta:
        exportar(arm, m, os.path.join(pasta, "novo.glb"))
        trocar_clipes(caminho, os.path.join(pasta, "novo.glb"), clipes or [a["name"] for a in j["animations"]])
    print("CLIPES", _alvo, list(clipes) or "todos")


if _chamado:
    refazer(sys.argv[1], sys.argv[2:])
