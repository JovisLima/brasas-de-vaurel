# Refaz só os clipes de uma criatura que já está no jogo. A malha, os pesos e a pintura do .glb foram acertados depois da
# exportação (tools/pesos_criatura.py, costas pintadas) e reexportar traria os velhos de volta: aqui o esqueleto sai do
# próprio arquivo, a animação roda de novo e só os quadros-chave são trocados dentro dele.
#
#   python3 tools/blender/refazer_clipes.py assets/modelos/tripo/kit_caranguejo.glb [clipes...]    (sem clipes: todos)
#   ... --pernas                     bicho de quatro patas com pata no ar: a perna desce, e cresce se faltar, até o chão;
#                                    de duas: o pedaço da sola preso na canela passa para o pé
#   ... --juntas=pata2_d,pata2_e     estas pernas passam a ter as juntas da receita (mudou "dobra" ou PES nela)
# As duas mexem também na malha e no repouso, no próprio arquivo.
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


def _traz(*arquivos):
    for f in arquivos:
        exec(open(os.path.join(_aqui, f), encoding="utf-8").read(), globals())


_traz("kit_inimigos.py" if _alvo.startswith("kit_") else "antigos.py")
if _alvo not in CRIATURAS:  # mascotes e Ruína Andante
    _traz("pesos_regioes.py", "kit_inimigos.py", "kit_mascotes.py", *sorted("mascotes/" + f for f in os.listdir(os.path.join(_aqui, "mascotes")) if f.endswith(".py")))
    CRIATURAS[_alvo] = {"rig": lambda m, g: MASCOTES[_alvo]["rig"](m), "anim": MASCOTES[_alvo]["anim"]}
from mathutils import kdtree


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


PARA_BLENDER = Matrix(((1, 0, 0, 0), (0, 0, -1, 0), (0, 1, 0, 0), (0, 0, 0, 1)))


def esqueleto_do_arquivo(j, b, receita, juntas=()):
    """Mesmos ossos do .glb, no mesmo lugar e com os mesmos eixos. receita: {osso: (comprimento, que o arquivo não guarda, e
    repouso)}; juntas: pernas em que o repouso vem dela."""
    pele = j["skins"][0]
    ibm = np.frombuffer(pedaco(j, b, pele["inverseBindMatrices"]), np.float32).reshape(-1, 4, 4).transpose(0, 2, 1)
    pai = {c: i for i, n in enumerate(j["nodes"]) for c in n.get("children", [])}
    M = {no: PARA_BLENDER @ Matrix(np.linalg.inv(m.astype(float)).tolist()) for no, m in zip(pele["joints"], ibm)}
    nome = {no: j["nodes"][no]["name"] for no in M}
    M.update({no: receita[n][1] for no, n in nome.items() if n.startswith(tuple(juntas) + tuple(p.replace("pata", "pe") for p in juntas))})
    comprimento = {n: r[0] for n, r in receita.items()}
    for no in M:  # osso com filho na ponta: o tamanho é a distância até ele
        for f in M:
            if pai.get(f) == no and (v := M[no].inverted() @ M[f].translation).y > 0.98 * v.length > 0:
                comprimento[nome[no]] = v.length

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
    gravar_glb(destino, j, corpo)


def gravar_glb(destino, j, corpo):
    texto = json.dumps(j, separators=(",", ":"), ensure_ascii=False).encode()
    texto += b" " * (-len(texto) % 4)
    with open(destino, "wb") as f:
        f.write(struct.pack("<4sII", b"glTF", 2, 28 + len(texto) + len(corpo)) + struct.pack("<I4s", len(texto), b"JSON") + texto)
        f.write(struct.pack("<I4s", len(corpo), b"BIN\0") + corpo)


def gravar_pernas(caminho, arm, antes, co):
    """Leva para o arquivo o repouso novo dos ossos, os pesos e a malha que os segue. `antes` e `co`: o repouso e os vértices de
    quando a malha do Blender ainda estava como a do arquivo."""
    j, b = ler_glb(caminho)
    b = bytearray(b)
    onde = lambda i: j["bufferViews"][j["accessors"][i]["bufferView"]].get("byteOffset", 0) + j["accessors"][i].get("byteOffset", 0)
    volta = np.linalg.inv(np.array(PARA_BLENDER))
    pele = j["skins"][0]
    ossos = [arm.data.bones[j["nodes"][no]["name"]] for no in pele["joints"]]
    G = {no: volta @ np.array(o.matrix_local) for no, o in zip(pele["joints"], ossos)}
    anda = np.array([volta @ np.array(o.matrix_local @ antes[o.name].inverted()) @ np.array(PARA_BLENDER) for o in ossos])
    prim = max((p for m in j["meshes"] for p in m["primitives"] if "JOINTS_0" in p["attributes"]), key=lambda p: j["accessors"][p["attributes"]["POSITION"]]["count"])
    at = prim["attributes"]
    tipo = lambda k: {5121: np.uint8, 5123: np.uint16, 5126: np.float32}[j["accessors"][at[k]]["componentType"]]
    ler = lambda k, n: np.frombuffer(pedaco(j, b, at[k]), tipo(k)).reshape(-1, n)

    def por(k, v):
        b[onde(at[k]):onde(at[k]) + v.nbytes] = v.tobytes()
    # pesos da malha do Blender, só os que mudaram (ele pula vértice que nenhuma face usa: acha cada um pelo lugar)
    malha = Pele(arm, Esqueleto(arm))
    arvore = kdtree.KDTree(len(co))
    for i, c in enumerate(co):
        arvore.insert(c, i)
    arvore.balance()
    qual = [arvore.find((x, -z, y))[1] for x, y, z in ler("POSITION", 3)]
    jo, w = ler("JOINTS_0", 4).copy(), ler("WEIGHTS_0", 4).copy()
    velho, novo = np.zeros((len(jo), len(ossos))), np.zeros((len(jo), len(ossos)))
    np.add.at(velho, (np.arange(len(jo))[:, None], jo), w / w.sum(1, keepdims=True).astype(float))
    for k, n in enumerate(malha.grupos):
        novo[:, [o.name for o in ossos].index(n)] = malha.W[qual, k]
    muda = np.abs(novo - velho).max(1) > 1e-3
    quem = np.argsort(-novo, 1)[:, :4]
    p = np.take_along_axis(novo, quem, 1)
    p /= p.sum(1, keepdims=True)
    if w.dtype != np.float32:
        cheio = np.iinfo(w.dtype).max
        p = np.floor(p * cheio)
        p[:, 0] += cheio - p.sum(1)
    jo[muda], w[muda] = np.where(p > 0, quem, 0)[muda], p[muda]
    por("JOINTS_0", jo)
    por("WEIGHTS_0", w)
    M = np.einsum("vk,vkij->vij", w / w.sum(1, keepdims=True).astype(float), anda[jo])
    for k, n in (("POSITION", 3), ("NORMAL", 3), ("TANGENT", 4)):
        if k in at:
            v = ler(k, n).astype(float)
            r = np.einsum("vij,vj->vi", M[:, :3, :3], v[:, :3])
            r = r + M[:, :3, 3] if k == "POSITION" else r / np.maximum(np.linalg.norm(r, axis=1, keepdims=True), 1e-9)
            r = np.concatenate([r, v[:, 3:]], 1).astype(np.float32)
            por(k, r)
            if k == "POSITION":
                j["accessors"][at[k]].update(min=r.min(0).tolist(), max=r.max(0).tolist())
    i = pele["inverseBindMatrices"]
    ibm = np.array([np.linalg.inv(G[no]).T for no in pele["joints"]], np.float32)
    b[onde(i):onde(i) + ibm.nbytes] = ibm.tobytes()
    for pai in pele["joints"]:
        for no in set(j["nodes"][pai].get("children", [])) & set(G):
            t, q, _ = Matrix((np.linalg.inv(G[pai]) @ G[no]).tolist()).decompose()
            j["nodes"][no].update(translation=list(t), rotation=[q.x, q.y, q.z, q.w])
    gravar_glb(caminho, j, b)
    print("PERNAS", _alvo, int(muda.sum()), "pesos")


def refazer(caminho, clipes=(), pernas=False, juntas=()):
    j, b = ler_glb(caminho)
    m = importar(caminho)
    PATA_NO_AR.clear()  # no arquivo ela já desceu
    pesos = {g.name for g in m.vertex_groups}
    # o comprimento da ponta de cada membro só existe na receita: monta o esqueleto dela para medir
    for a in list(bpy.data.actions):
        bpy.data.actions.remove(a)
    m.modifiers.clear()
    for o in [o for o in bpy.data.objects if o.type == 'ARMATURE']:
        bpy.data.objects.remove(o)
    receita = CRIATURAS[_alvo]["rig"](m, Grafo(m, voxel=VOXEL.get(_alvo, 0.01)))
    medidas = {o.name: (o.length, o.matrix_local.copy()) for o in receita.data.bones}
    bpy.data.objects.remove(receita)
    arm = esqueleto_do_arquivo(j, b, medidas, juntas)
    m.parent = arm
    m.modifiers.new("Armature", 'ARMATURE').object = arm
    assert pesos <= {o.name for o in arm.data.bones}
    if pernas or juntas:
        antes, co = {o.name: o.matrix_local.copy() for o in arm.data.bones}, [v.co.copy() for v in m.data.vertices]
        if pernas:
            (apoiar_patas if "pe1_d" in arm.data.bones else sola_no_pe)(m, arm)
        gravar_pernas(caminho, arm, antes, co)
    CRIATURAS[_alvo]["anim"](arm)
    with tempfile.TemporaryDirectory() as pasta:
        exportar(arm, m, os.path.join(pasta, "novo.glb"))
        trocar_clipes(caminho, os.path.join(pasta, "novo.glb"), clipes or [a["name"] for a in j["animations"]])
    print("CLIPES", _alvo, list(clipes) or "todos")


if _chamado:
    refazer(sys.argv[1], [c for c in sys.argv[2:] if c[:2] != "--"], "--pernas" in sys.argv, [p for c in sys.argv[2:] if c.startswith("--juntas=") for p in c[9:].split(",")])
