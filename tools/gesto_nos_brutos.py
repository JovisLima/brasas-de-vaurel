"""Leva um clipe do boneco do usuário para o esqueleto dos chefes humanoides (kit_inimigos.py/rig_criaturas.py: quadril, coluna,
peito, braço_d_a...) e ACRESCENTA a animação ao .glb deles: malha, pele e os outros clipes ficam como estavam. Rodar de novo
troca só o clipe de mesmo nome.

Uso: python3 tools/gesto_nos_brutos.py <clipe.glb> <nome> <modelo.glb>...   (só precisa do numpy; depois, godot --headless --import)

A direção de cada osso vem do clipe; o comprimento, do modelo. O quadril sobe e desce na proporção das pernas e os pés ficam
plantados no chão (plantar). O fim volta à pose do "parado", para o jogo emendar sem tranco.

python3 tools/gesto_nos_brutos.py --plantar <nome> <modelo.glb>...   só planta de novo os pés do clipe que já está no modelo
"""
import json
import struct
import sys

import numpy as np

FPS = 30
VOLTA = 0.3  # s finais em que a pose volta para a do "parado"
PASSO = 0.2  # s que cada pé leva para ir ao lugar dele no gesto, ou voltar
# osso do chefe: [osso do clipe, próximo osso no chefe, próximo osso no clipe]; sem os dois últimos, acompanha o giro e pronto
MAPA = {"quadril": ["cadera"], "coluna": ["columna"], "peito": ["pecho"], "cabeca": ["cabeza"]}
for a, b in (("d", "L"), ("e", "R")):
    MAPA.update({
        f"clavicula_{a}": [f"clavicula.{b}", f"braco_{a}_a", f"brazo.{b}"],
        f"braco_{a}_a": [f"brazo.{b}", f"braco_{a}_b", f"antebrazo.{b}"],
        f"braco_{a}_b": [f"antebrazo.{b}", f"mao_{a}", f"mano.{b}"],
        f"mao_{a}": [f"mano.{b}", None, None],  # o encaixe é o do antebraço
        f"perna_{a}_a": [f"muslo.{b}", f"perna_{a}_b", f"pierna.{b}"],
        f"perna_{a}_b": [f"pierna.{b}", f"pe_{a}", f"pie.{b}"],
        f"pe_{a}": [f"pie.{b}"]})
TIPO = {5126: "f4", 5123: "u2", 5121: "u1", 5125: "u4", 5122: "i2", 5120: "i1"}
LARG = {"SCALAR": 1, "VEC3": 3, "VEC4": 4, "MAT4": 16}


def m_de_q(q):
    x, y, z, w = q / np.linalg.norm(q)
    return np.array([[1 - 2 * (y * y + z * z), 2 * (x * y - z * w), 2 * (x * z + y * w)], [2 * (x * y + z * w), 1 - 2 * (x * x + z * z), 2 * (y * z - x * w)],
                     [2 * (x * z - y * w), 2 * (y * z + x * w), 1 - 2 * (x * x + y * y)]])


def q_de_m(m):
    k = np.array([[m[0, 0] - m[1, 1] - m[2, 2], 0, 0, 0], [m[0, 1] + m[1, 0], m[1, 1] - m[0, 0] - m[2, 2], 0, 0],
                  [m[0, 2] + m[2, 0], m[1, 2] + m[2, 1], m[2, 2] - m[0, 0] - m[1, 1], 0], [m[2, 1] - m[1, 2], m[0, 2] - m[2, 0], m[1, 0] - m[0, 1], np.trace(m)]])
    v, e = np.linalg.eigh(k / 3.0)
    return e[:, np.argmax(v)]


def entre(a, b):
    """Menor giro que leva a direção a na b."""
    a, b = a / np.linalg.norm(a), b / np.linalg.norm(b)
    v, c = np.cross(a, b), float(a @ b)
    k = np.array([[0, -v[2], v[1]], [v[2], 0, -v[0]], [-v[1], v[0], 0]])
    return np.eye(3) + k + k @ k / (1.0 + c)


def slerp(a, b, u):
    if a @ b < 0:
        b = -b
    w = np.arccos(np.clip(a @ b, -1, 1))
    q = a + (b - a) * u if w < 1e-4 else (np.sin((1 - u) * w) * a + np.sin(u * w) * b) / np.sin(w)
    return q / np.linalg.norm(q)


class Glb:
    def __init__(self, arquivo):
        b = open(arquivo, "rb").read()
        n = struct.unpack("<I", b[12:16])[0]
        self.j = json.loads(b[20:20 + n])
        self.bin = bytearray(b[28 + n:28 + n + struct.unpack("<I", b[20 + n:24 + n])[0]])
        self.nos = self.j["nodes"]
        self.pai = {c: i for i, no in enumerate(self.nos) for c in no.get("children", [])}
        self.osso = {no.get("name"): i for i, no in enumerate(self.nos)}
        self.repouso = {i: (np.array(no.get("translation", [0, 0, 0]), float), np.array(no.get("rotation", [0, 0, 0, 1]), float)) for i, no in enumerate(self.nos)}

    def dados(self, i):
        a = self.j["accessors"][i]
        v = self.j["bufferViews"][a["bufferView"]]
        o = v.get("byteOffset", 0) + a.get("byteOffset", 0)
        t = np.dtype("<" + TIPO[a["componentType"]])
        r = np.frombuffer(bytes(self.bin[o:o + a["count"] * LARG[a["type"]] * t.itemsize]), t).reshape(a["count"], -1).astype(float)
        return r / np.iinfo(t).max if a.get("normalized") else r

    def pose(self, anim, t):
        """no -> (posição, giro) locais no segundo t; o que o clipe não mexe fica no repouso."""
        r = dict(self.repouso)
        for c in anim["channels"]:
            s = anim["samplers"][c["sampler"]]
            i, que = c["target"]["node"], c["target"]["path"]
            if que == "scale" or i not in r:
                continue
            x, y = self.dados(s["input"])[:, 0], self.dados(s["output"])
            if s.get("interpolation") == "CUBICSPLINE":
                y = y.reshape(len(x), 3, -1)[:, 1]
            k = int(np.clip(np.searchsorted(x, t) - 1, 0, max(len(x) - 2, 0)))
            u = float(np.clip((t - x[k]) / (x[k + 1] - x[k]), 0, 1)) if len(x) > 1 else 0.0
            a, b = y[k], y[min(k + 1, len(x) - 1)]
            v = a + (b - a) * u if que == "translation" else slerp(a, b, u)
            r[i] = (v, r[i][1]) if que == "translation" else (r[i][0], v)
        return r

    def mundo(self, pose, i, guarda):
        if i not in guarda:
            t, q = pose[i]
            if i in self.pai:
                pt, pm = self.mundo(pose, self.pai[i], guarda)
                guarda[i] = (pt + pm @ t, pm @ m_de_q(q))
            else:
                guarda[i] = (t, m_de_q(q))
        return guarda[i]

    def regravar(self, i, arr):
        """Troca os números de um accessor de float pelos de `arr`, do mesmo tamanho."""
        a = self.j["accessors"][i]
        v = self.j["bufferViews"][a["bufferView"]]
        o, b = v.get("byteOffset", 0) + a.get("byteOffset", 0), np.asarray(arr, "<f4").tobytes()
        assert a["componentType"] == 5126 and len(b) == a["count"] * LARG[a["type"]] * 4
        self.bin[o:o + len(b)] = b

    def acrescentar(self, tipo, arr):
        while len(self.bin) % 4:
            self.bin.append(0)
        b = np.asarray(arr, "<f4")
        self.j["bufferViews"].append({"buffer": 0, "byteOffset": len(self.bin), "byteLength": b.nbytes})
        self.bin += b.tobytes()
        a = {"bufferView": len(self.j["bufferViews"]) - 1, "componentType": 5126, "count": len(b), "type": tipo}
        if tipo == "SCALAR":
            a.update(min=[float(b.min())], max=[float(b.max())])
        self.j["accessors"].append(a)
        return len(self.j["accessors"]) - 1

    def salvar(self, arquivo):
        while len(self.bin) % 4:
            self.bin.append(0)
        self.j["buffers"][0]["byteLength"] = len(self.bin)
        t = json.dumps(self.j, separators=(",", ":")).encode()
        t += b" " * (-len(t) % 4)
        with open(arquivo, "wb") as f:
            f.write(struct.pack("<4sII", b"glTF", 2, 28 + len(t) + len(self.bin)) + struct.pack("<I4s", len(t), b"JSON") + t
                    + struct.pack("<I4s", len(self.bin), b"BIN\0") + self.bin)


def levar(orig, chefe, nome):
    clipe = orig.j["animations"][0]
    dur = max(orig.dados(s["input"]).max() for s in clipe["samplers"])
    parado = next(a for a in chefe.j["animations"] if a["name"] == "parado")
    base = chefe.pose(parado, 0.0)
    o, c = orig.osso, chefe.osso
    o_rep, c_rep = {}, {}
    for i in o.values():
        orig.mundo(orig.repouso, i, o_rep)
    for i in c.values():
        chefe.mundo(chefe.repouso, i, c_rep)
    # giro que põe o osso do chefe em repouso na direção do mesmo osso do boneco (que descansa de braços abertos)
    encaixe = {}
    for b, m in MAPA.items():
        encaixe[b] = entre(c_rep[c[m[1]]][0] - c_rep[c[b]][0], o_rep[o[m[2]]][0] - o_rep[o[m[0]]][0]) if len(m) == 3 and m[1] else np.eye(3)
    for l in "de":
        encaixe[f"mao_{l}"] = encaixe[f"braco_{l}_b"]
    escala = c_rep[c["quadril"]][0][1] / o_rep[o["cadera"]][0][1]
    chao = min(c_rep[c["pe_d"]][0][1], c_rep[c["pe_e"]][0][1])
    ordem = [b for b in sorted(MAPA, key=lambda b: _fundo(chefe, c[b]))]
    n = int(round(dur * FPS))
    tempos = [k / FPS for k in range(n + 1)]
    giros, quadril = {b: [] for b in MAPA}, []
    for t in tempos:
        src = {}
        p = orig.pose(clipe, t)
        for i in o.values():
            orig.mundo(p, i, src)
        q0 = src[o["cadera"]][0] - o_rep[o["cadera"]][0]
        nova = dict(base)
        for b in ordem:
            i = c[b]
            quer = src[o[MAPA[b][0]]][1] @ encaixe[b] @ c_rep[i][1]
            g = {}
            pm = chefe.mundo(nova, chefe.pai[i], g)[1]
            nova[i] = (nova[i][0], q_de_m(pm.T @ quer))
        g = {}
        pt, pm = chefe.mundo(nova, chefe.pai[c["quadril"]], g)
        alvo = c_rep[c["quadril"]][0] + np.array([0.0, q0[1], 0.0]) * escala
        nova[c["quadril"]] = (pm.T @ (alvo - pt), nova[c["quadril"]][1])
        g = {}
        pe = min(chefe.mundo(nova, c[f"pe_{l}"], g)[0][1] for l in "de")
        alvo[1] += chao - pe
        nova[c["quadril"]] = (pm.T @ (alvo - pt), nova[c["quadril"]][1])
        u = np.clip((t - (tempos[-1] - VOLTA)) / VOLTA, 0, 1)
        u = u * u * (3 - 2 * u)
        for b in MAPA:
            q = slerp(nova[c[b]][1], base[c[b]][1], u)
            if giros[b] and q @ giros[b][-1] < 0:
                q = -q
            giros[b].append(q)
        quadril.append(nova[c["quadril"]][0] * (1 - u) + base[c["quadril"]][0] * u)
    chefe.j["animations"] = [a for a in chefe.j["animations"] if a["name"] != nome]
    ent = chefe.acrescentar("SCALAR", tempos)
    a = {"name": nome, "channels": [], "samplers": []}
    for b in MAPA:
        a["channels"].append({"sampler": len(a["samplers"]), "target": {"node": c[b], "path": "rotation"}})
        a["samplers"].append({"input": ent, "output": chefe.acrescentar("VEC4", giros[b]), "interpolation": "LINEAR"})
    a["channels"].append({"sampler": len(a["samplers"]), "target": {"node": c["quadril"], "path": "translation"}})
    a["samplers"].append({"input": ent, "output": chefe.acrescentar("VEC3", quadril), "interpolation": "LINEAR"})
    chefe.j["animations"].append(a)
    plantar(chefe, nome)
    return tempos[-1]


def suave(x):
    x = np.clip(x, 0, 1)
    return x * x * (3 - 2 * x)


def plantar(chefe, nome):
    """O gesto vem de outro corpo e o quadril não anda: os pés escorregavam e entravam no chão. Aqui cada pé dá um passo até o
    lugar em que o clipe mais o põe, fica parado ali com a sola inteira no chão e volta noutro passo; quem anda é o quadril, e o
    joelho dobra o que faltar."""
    c = chefe.osso
    clipe, parado = (next(a for a in chefe.j["animations"] if a["name"] == n) for n in (nome, "parado"))
    canais = {(x["target"]["node"], x["target"]["path"]): clipe["samplers"][x["sampler"]] for x in clipe["channels"]}
    tempos = chefe.dados(clipe["samplers"][0]["input"])[:, 0]
    poses = [chefe.pose(clipe, t) for t in tempos]
    onde = lambda p, osso, g: chefe.mundo(p, c[osso], g)
    base = chefe.pose(parado, 0.0)
    solo = [onde(base, f"pe_{l}", {}) for l in "de"]  # tornozelo e giro com a sola no chão
    pes = np.array([[onde(p, f"pe_{l}", {})[0] for l in "de"] for p in poses])
    plantado = (tempos > 2 * PASSO) & (tempos < tempos[-1] - VOLTA)
    meio = pes.mean(1)
    fica = pes[plantado].mean(0)
    fica[:, 1] = [t[1] for t, _ in solo]
    vai = suave(tempos / PASSO) * (1 - suave((tempos - tempos[-1] + VOLTA) / VOLTA))
    anda = (fica.mean(0) - meio) * vai[:, None]
    anda[:, 1] = 0
    alvos = np.zeros_like(pes)
    for i in range(2):  # um pé depois do outro
        a, b = suave((tempos - 0.08 * i) / PASSO), suave((tempos - tempos[-1] + VOLTA - 0.08 * i) / PASSO)
        k = (a * (1 - b))[:, None]
        alvos[:, i] = solo[i][0] * (1 - k) + fica[i] * k
        alvos[:, i, 1] += 0.05 * (np.sin(np.pi * a) + np.sin(np.pi * b))
    quadril = c["quadril"]

    def quadril_em(f, passo):
        pm = chefe.mundo(poses[f], chefe.pai[quadril], {})[1]
        poses[f][quadril] = (poses[f][quadril][0] + pm.T @ passo, poses[f][quadril][1])

    falta = np.zeros(len(tempos))
    for f in range(len(tempos)):
        quadril_em(f, anda[f])
        g = {}
        for i, l in enumerate("de"):
            h, j, t = (onde(poses[f], o, g)[0] for o in (f"perna_{l}_a", f"perna_{l}_b", f"pe_{l}"))
            cheio = 0.98 * (np.linalg.norm(j - h) + np.linalg.norm(t - j))
            longe = np.hypot(*(alvos[f, i] - h)[[0, 2]])
            falta[f] = max(falta[f], h[1] - alvos[f, i, 1] - np.sqrt(max(0.0, cheio ** 2 - longe ** 2)))
    # o quadril desce até as duas pernas alcançarem, começando antes e acabando depois
    janela = np.arange(-3, 4)
    viz = lambda v: v[np.clip(np.arange(len(v))[:, None] + janela, 0, len(v) - 1)]
    peso = np.exp(-0.5 * (janela / 1.5) ** 2)
    peso /= peso.sum()
    desce = viz(viz(falta).max(1)) @ peso
    # o joelho continua para onde ia, puxado para a frente e sem mudar de lado de um quadro para o outro
    joelhos = np.zeros_like(pes)
    for f in range(len(tempos)):
        quadril_em(f, np.array([0.0, -desce[f], 0.0]))
        for i, l in enumerate("de"):
            h, j = (onde(poses[f], f"perna_{l}_{x}", {})[0] for x in "ab")
            reta = (alvos[f, i] - h) / np.linalg.norm(alvos[f, i] - h)
            joelhos[f, i] = (j - h - reta * ((j - h) @ reta)) / np.linalg.norm(j - h) + [0, 0, 0.35]
    joelhos = np.einsum("fjik,j->fik", viz(joelhos), peso)
    for f in range(len(tempos)):
        for i, l in enumerate("de"):
            a, b, pe = (c[n] for n in (f"perna_{l}_a", f"perna_{l}_b", f"pe_{l}"))
            g = {}
            (h, ra), (j, rb), (t, _) = (chefe.mundo(poses[f], n, g) for n in (a, b, pe))
            coxa, canela, reta = np.linalg.norm(j - h), np.linalg.norm(t - j), alvos[f, i] - h
            d = min(np.linalg.norm(reta), 0.999 * (coxa + canela))
            reta = reta / np.linalg.norm(reta)
            dobra = joelhos[f, i] - reta * (joelhos[f, i] @ reta)
            x = (coxa ** 2 - canela ** 2 + d ** 2) / (2 * d)
            joelho = h + reta * x + dobra / np.linalg.norm(dobra) * np.sqrt(max(0.0, coxa ** 2 - x ** 2))
            ra, rb = entre(j - h, joelho - h) @ ra, entre(t - j, h + reta * d - joelho) @ rb
            pm = chefe.mundo(poses[f], chefe.pai[a], g)[1]
            for n, r in ((a, pm.T @ ra), (b, ra.T @ rb), (pe, rb.T @ solo[i][1])):
                poses[f][n] = (poses[f][n][0], q_de_m(r))
            # com o quadril mais baixo, a mão que balança perto do chão abre o braço em vez de passar por dentro dele
            braco, g = c[f"braco_{l}_a"], {}
            (ombro, r), (punho, _) = chefe.mundo(poses[f], braco, g), chefe.mundo(poses[f], c[f"mao_{l}"], g)
            v = punho - ombro
            alto = 0.72 * onde(base, f"mao_{l}", {})[0][1] - ombro[1]
            if v[1] < alto:
                lado = np.array([v[0], 0.0, v[2]]) / np.hypot(v[0], v[2])
                r = entre(v, lado * np.sqrt(v @ v - alto ** 2) + np.array([0.0, alto, 0.0])) @ r
                poses[f][braco] = (poses[f][braco][0], q_de_m(chefe.mundo(poses[f], chefe.pai[braco], g)[1].T @ r))
    girados = [(c[f"{o}_{l}{z}"], "rotation") for l in "de" for o, z in (("perna", "_a"), ("perna", "_b"), ("pe", ""), ("braco", "_a"))]
    for n, que in [(quadril, "translation")] + girados:
        v = [p[n][que == "rotation"] for p in poses]
        if que == "rotation":
            for k in range(1, len(v)):
                v[k] = v[k] if v[k] @ v[k - 1] >= 0 else -v[k]
        chefe.regravar(canais[n, que]["output"], v)


def _fundo(g, i):
    n = 0
    while i in g.pai:
        i, n = g.pai[i], n + 1
    return n


def main():
    clipe, nome, *modelos = sys.argv[1:]
    orig = Glb(clipe) if clipe != "--plantar" else None
    for m in modelos:
        chefe = Glb(m)
        print(m, "%.2f s" % levar(orig, chefe, nome) if orig else plantar(chefe, nome) or "plantado")
        chefe.salvar(m)


main()
