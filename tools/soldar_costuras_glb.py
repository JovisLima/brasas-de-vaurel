# Fecha as costuras abertas de um .glb já pronto. A redução de malha solta as ilhas de pintura umas das outras: as duas
# bordas da emenda ficam com pontos e pesos diferentes, e o avesso escuro aparece pela fresta (risco preto no lombo).
# Aqui a emenda vira uma só, sem tocar em textura, esqueleto e animações:
#   1. pontos de borda quase juntos passam para a mesma posição e os mesmos pesos (cada lado guarda a pintura dele);
#   2. ponto de um lado que cai no meio de uma aresta do outro divide essa aresta (as bordas não têm os mesmos pontos);
#   3. a fenda que ainda sobrar ganha triângulos com a pintura da beirada. Buraco grande (boca, barra de pano) fica.
# Rodar depois de reduzir um modelo com muitas ilhas de pintura. Malha que já está fechada (menos de 1% de arestas
# abertas) fica como está.
# Precisa de numpy e scipy (o Python do Blender serve).
#
#   python3 tools/soldar_costuras_glb.py assets/modelos/tripo/fau_potro.glb
import json
import struct
import sys

import numpy as np
from scipy.spatial import cKDTree

PERTO = 0.0025  # até que distância as duas bordas se juntam (fração do tamanho do bicho: 4 mm num de 1,5 m)
FENDA = 0.12    # largura da maior fenda que ganha triângulos
TIPOS = {5121: "<u1", 5123: "<u2", 5125: "<u4", 5126: "<f4"}
COLUNAS = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4}


class Costura:
    """Malha em que vários vértices do arquivo (um por ilha de pintura) dividem o mesmo ponto."""

    def __init__(self, pos, normal, uv, pesos, tri):
        self.tam = float(np.ptp(pos, axis=0).max())
        _, primeiro, self.ponto = np.unique(np.round(pos, 5), axis=0, return_index=True, return_inverse=True)
        self.ponto = self.ponto.ravel()
        quantos = np.bincount(self.ponto).astype(float)
        self.lugar = pos[primeiro].astype(float)
        self.peso = np.zeros((len(primeiro), pesos.shape[1]))
        np.add.at(self.peso, self.ponto, pesos)
        self.peso /= quantos[:, None]
        self.normal, self.uv, self.tri = normal.astype(float), uv.astype(float), tri.astype(int)
        self.soldados = np.zeros(len(primeiro), bool)
        self._limpar()

    def abertas(self):
        """Arestas com um triângulo só: por elas dá para ver o lado de dentro."""
        t = np.sort(self.ponto[self.tri], 1)
        return int((np.unique(np.concatenate([t[:, [0, 1]], t[:, [1, 2]], t[:, [0, 2]]]), axis=0, return_counts=True)[1] == 1).sum())

    def _limpar(self):
        """Tira o triângulo que virou linha e o par de lascas que ficou costas com costas (as vizinhas voltam a se achar)."""
        t = self.ponto[self.tri]
        inteiro = (t[:, 0] != t[:, 1]) & (t[:, 1] != t[:, 2]) & (t[:, 2] != t[:, 0])
        self.tri, t = self.tri[inteiro], t[inteiro]
        _, qual, vezes = np.unique(np.sort(t, 1), axis=0, return_inverse=True, return_counts=True)
        P = self.lugar[t]
        lados = np.linalg.norm(P - np.roll(P, 1, 1), axis=2).max(1)
        altura = np.linalg.norm(np.cross(P[:, 1] - P[:, 0], P[:, 2] - P[:, 0]), axis=1) / np.maximum(lados, 1e-12)
        self.tri = self.tri[(vezes[qual.ravel()] != 2) | (altura > self.tam * PERTO * 2)]  # folha de verdade fica

    def bordas(self):
        """Meias-arestas sem par: ponto a, ponto b, triângulo, canto de a."""
        t = self.ponto[self.tri]
        n = len(self.lugar)
        a, b = np.concatenate([t[:, 0], t[:, 1], t[:, 2]]), np.concatenate([t[:, 1], t[:, 2], t[:, 0]])
        so = ~np.isin(a * n + b, b * n + a)
        canto = np.repeat([0, 1, 2], len(t))
        return a[so], b[so], np.tile(np.arange(len(t)), 3)[so], canto[so]

    def _outra_borda(self, a, b, alcance):
        """Para cada ponto de borda, a aresta mais perto do outro lado da emenda: (ponto, aresta, distância, onde)."""
        L = self.lugar
        saem, chegam = {}, {}
        for k, (x, y) in enumerate(zip(a, b)):
            saem.setdefault(x, []).append(k)
            chegam.setdefault(y, []).append(k)
        comp = np.maximum(np.linalg.norm(L[b] - L[a], axis=1), 1e-12)
        rumo = (L[b] - L[a]) / comp[:, None]
        pontos = np.unique(np.concatenate([a, b]))
        curtas = comp <= np.percentile(comp, 90)  # as poucas arestas compridas não alargam a busca de todas
        faixas = [(np.where(m)[0], comp[m].max() / 2) for m in (curtas, ~curtas) if m.any()]
        arvores = [(ks, cKDTree((L[a[ks]] + L[b[ks]]) / 2), meia) for ks, meia in faixas]
        saida = []
        for p in pontos:
            ks = np.concatenate([ks[tr.query_ball_point(L[p], alcance + meia)] for ks, tr, meia in arvores]).astype(int)
            ks = ks[(a[ks] != p) & (b[ks] != p)]
            if not len(ks):
                continue
            onde = np.clip(((L[p] - L[a[ks]]) * rumo[ks]).sum(1) / comp[ks], 0, 1)
            d = np.linalg.norm(L[p] - (L[a[ks]] + (L[b[ks]] - L[a[ks]]) * onde[:, None]), axis=1)
            # os dois lados da mesma emenda correm em sentidos contrários
            meus = rumo[saem.get(p, []) + chegam.get(p, [])]
            contra = (rumo[ks] @ meus.T).min(1) < -0.2
            serve = (d <= alcance) & (contra | (d < self.tam * 1e-4))
            if serve.any():
                m = np.where(serve)[0][d[serve].argmin()]
                saida.append((d[m], p, ks[m], onde[m]))
        return sorted(saida), comp

    def fechar(self, alcance):
        """Uma volta de solda: junta os pares de pontos e divide as arestas. Devolve quantos mexeu."""
        a, b, tri, canto = self.bordas()
        if not len(a):
            return 0
        pares, comp = self._outra_borda(a, b, alcance)
        menor = np.full(len(self.lugar), np.inf)
        np.minimum.at(menor, a, comp)
        np.minimum.at(menor, b, comp)
        t = self.ponto[self.tri]
        vizinhos = set(map(tuple, np.concatenate([t[:, [0, 1]], t[:, [1, 2]], t[:, [2, 0]]]).tolist()))
        novo = np.arange(len(self.lugar))
        usado, cortes, mexeu = set(), {}, 0
        for d, p, k, onde in pares:
            q = a[k] if onde < 0.5 else b[k]
            ate = np.linalg.norm(self.lugar[p] - self.lugar[q])
            if ate <= max(self.tam * 1e-4, min(alcance, 0.4 * min(menor[p], menor[q]))):
                if p in usado or q in usado or (p, q) in vizinhos or (q, p) in vizinhos:
                    continue
                novo[q] = p
                meio = (self.lugar[p] + self.lugar[q]) / 2
                self.lugar[p], self.peso[p] = meio, (self.peso[p] + self.peso[q]) / 2
                self.soldados[p] = True
                usado |= {p, q}
                mexeu += 1
            elif 0.0 < onde < 1.0:
                cortes.setdefault(k, []).append((onde, p))
        self.ponto = novo[self.ponto]
        # um corte por triângulo em cada volta; aresta com ponta soldada agora fica para a próxima
        feitos, novos, some = set(), [], []
        for k, lista in cortes.items():
            f = tri[k]
            lista = [(o, p) for o, p in sorted(lista) if p not in usado]
            if f in feitos or a[k] in usado or b[k] in usado or not lista:
                continue
            feitos.add(f)
            fa, fb, fc = (self.tri[f][(canto[k] + c) % 3] for c in range(3))
            lista = [x for m, x in enumerate(lista) if x[1] != self.ponto[fc] and x[1] not in [y[1] for y in lista[:m]]]
            anterior = fa
            for o, p in lista:
                s = self._vertice(p, self.uv[fa] * (1 - o) + self.uv[fb] * o, self.normal[fa] * (1 - o) + self.normal[fb] * o)
                self.lugar[p] = (self.lugar[p] + self.lugar[a[k]] * (1 - o) + self.lugar[b[k]] * o) / 2
                self.peso[p] = (self.peso[p] + self.peso[a[k]] * (1 - o) + self.peso[b[k]] * o) / 2
                self.soldados[p] = True
                novos.append((anterior, s, fc))
                anterior = s
                mexeu += 1
            if lista:
                novos.append((anterior, fb, fc))
                some.append(f)
        self._juntar_novos()
        if novos:
            fica = np.ones(len(self.tri), bool)
            fica[some] = False
            self.tri = np.concatenate([self.tri[fica], np.array(novos)])
        self._limpar()
        return mexeu

    def _vertice(self, ponto, uv, normal):
        if not hasattr(self, "_fila"):
            self._fila = []
        self._fila.append((ponto, uv, normal / max(np.linalg.norm(normal), 1e-9)))
        return len(self.ponto) + len(self._fila) - 1

    def _juntar_novos(self):
        fila = getattr(self, "_fila", [])
        if fila:
            self.ponto = np.concatenate([self.ponto, [x[0] for x in fila]])
            self.uv = np.concatenate([self.uv, [x[1] for x in fila]])
            self.normal = np.concatenate([self.normal, [x[2] for x in fila]])
        self._fila = []

    def tapar(self, largura):
        """Enche de triângulos as fendas compridas e estreitas que sobraram. Devolve quantos triângulos pôs."""
        a, b, tri, canto = self.bordas()
        saem = {}
        for k, x in enumerate(a):
            saem.setdefault(x, []).append(k)
        usada = np.zeros(len(a), bool)
        self._media = np.zeros((len(self.lugar), 3))
        np.add.at(self._media, self.ponto, self.normal)
        chegadas = set(b.tolist())
        novos = []
        for ini in sorted(range(len(a)), key=lambda k: a[k] in chegadas):  # as beiradas de ponta solta primeiro
            if usada[ini]:
                continue
            volta, visto, k = [], {}, ini
            while True:
                if a[k] in visto:  # a beirada cruzou por um ponto: essa volta fechou, segue com o resto
                    m = visto[a[k]]
                    self._encher(volta[m:], a, b, tri, canto, largura, novos)
                    for x in volta[m:]:
                        visto.pop(a[x], None)
                    volta = volta[:m]
                visto[a[k]] = len(volta)
                volta.append(k)
                usada[k] = True
                k = next((x for x in saem.get(b[k], []) if not usada[x]), None)
                if k is None:
                    break
            self._encher(volta[visto.get(b[volta[-1]], 0):], a, b, tri, canto, largura, novos)
        self._juntar_novos()
        if novos:
            self.tri = np.concatenate([self.tri, np.array(novos)])
        self._limpar()
        return len(novos)

    def _encher(self, volta, a, b, tri, canto, largura, novos):
        pts = [a[k] for k in volta]
        if len(volta) and b[volta[-1]] != pts[0]:
            pts.append(b[volta[-1]])  # beirada de ponta solta: fecha com uma reta
        n = len(pts)
        if n < 3 or n > 300:
            return
        P = self.lugar[pts]
        d = np.linalg.norm(P[:, None] - P[None], axis=2)
        # largura: de cada ponto até o lado de lá (perto em linha reta, longe andando pela beirada)
        s = np.concatenate([[0], np.cumsum(np.linalg.norm(np.roll(P, -1, 0) - P, axis=1))])
        anda = np.abs(s[:-1][:, None] - s[:-1][None])
        anda = np.minimum(anda, s[-1] - anda)
        larga = np.where(d < 0.7 * anda, d, np.inf).min(1)
        larga = larga[np.isfinite(larga)]
        if d.max() > largura and (not len(larga) or np.percentile(larga, 90) > largura):
            return
        # a cobertura de menor área: não dobra por cima do que já existe
        custo, corte = np.zeros((n, n)), np.zeros((n, n), int)
        for passo in range(2, n):
            for x in range(n - passo):
                y = x + passo
                m = np.arange(x + 1, y)
                area = np.linalg.norm(np.cross(P[m] - P[x], P[y] - P[x]), axis=1)
                total = custo[x, m] + custo[m, y] + area
                corte[x, y] = m[total.argmin()]
                custo[x, y] = total.min()
        fila = [(0, n - 1)]
        while fila:
            x, y = fila.pop()
            if y - x < 2:
                continue
            m = corte[x, y]
            fila += [(x, m), (m, y)]
            self._remendo([x, m, y], pts, volta, a, b, tri, canto, novos)

    def _remendo(self, tres, pts, volta, a, b, tri, canto, novos):
        """Triângulo novo entre três pontos da beirada (virado para fora), com a pintura da aresta que ele toca."""
        p = [pts[x] for x in tres]
        if len(set(p)) < 3:
            return
        n = len(pts)
        base = next((x for x, y in (tres[:2], tres[1:], (tres[2], tres[0])) if (x + 1) % n == y and x < len(volta)), tres[0])
        k = volta[min(base, len(volta) - 1)]
        f = self.tri[tri[k]]
        fa, fb = f[canto[k]], f[(canto[k] + 1) % 3]
        A, ab = self.lugar[a[k]], self.lugar[b[k]] - self.lugar[a[k]]
        saida = []
        for q in p:
            o = float(np.clip((self.lugar[q] - A) @ ab / max(ab @ ab, 1e-18), 0, 1))
            saida.append(self._vertice(q, self.uv[fa] * (1 - o) + self.uv[fb] * o, self._media[q]))
        # onde a beirada faz uma dobra, a cobertura sai virada: aí quem manda é para onde a pele em volta olha
        face, pele = np.cross(self.lugar[p[2]] - self.lugar[p[0]], self.lugar[p[1]] - self.lugar[p[0]]), self._media[p].sum(0)
        de_frente = face @ pele >= -0.7 * np.linalg.norm(face) * np.linalg.norm(pele)
        novos.append((saida[0], saida[2], saida[1]) if de_frente else tuple(saida))

    def alisar(self, voltas=3):
        """Os dois lados vinham com pesos diferentes: espalha a passagem de um para o outro pelos vizinhos, senão a pele
        estica toda numa tira ao mexer. A luz também não pode quebrar na emenda: média das normais (quina viva fica)."""
        t = self.ponto[self.tri]
        ar = np.unique(np.sort(np.concatenate([t[:, [0, 1]], t[:, [1, 2]], t[:, [2, 0]]]), 1), axis=0)
        mexe = self.soldados.copy()
        mexe[ar[self.soldados[ar[:, 0]], 1]] = True
        mexe[ar[self.soldados[ar[:, 1]], 0]] = True
        forca = 1 / np.maximum(np.linalg.norm(self.lugar[ar[:, 0]] - self.lugar[ar[:, 1]], axis=1), self.tam * 1e-3)
        for _ in range(voltas):
            soma, total = np.zeros_like(self.peso), np.zeros(len(self.lugar))
            for x, y in ((0, 1), (1, 0)):
                np.add.at(soma, ar[:, x], self.peso[ar[:, y]] * forca[:, None])
                np.add.at(total, ar[:, x], forca)
            mexe &= total > 0
            self.peso[mexe] += (soma[mexe] / total[mexe, None] - self.peso[mexe]) * 0.5
        mexe = np.where(self.soldados[self.ponto])[0]
        ordem = mexe[np.argsort(self.ponto[mexe], kind="stable")]
        for gr in np.split(ordem, np.where(np.diff(self.ponto[ordem]))[0] + 1):
            if len(gr) < 2:
                continue
            N = self.normal[gr]
            soma = ((N @ N.T) > 0.5).astype(float) @ N
            self.normal[gr] = soma / np.maximum(np.linalg.norm(soma, axis=1, keepdims=True), 1e-9)


def soldar(caminho, perto=PERTO, fenda=FENDA, saida=None):
    dados = open(caminho, "rb").read()
    n = struct.unpack("<I", dados[12:16])[0]
    j, bruto = json.loads(dados[20:20 + n]), dados[28 + n:]
    blocos = [bytearray(bruto[v.get("byteOffset", 0):v.get("byteOffset", 0) + v["byteLength"]]) for v in j["bufferViews"]]

    def ler(i):
        a = j["accessors"][i]
        v, c, t = j["bufferViews"][a["bufferView"]], COLUNAS[a["type"]], np.dtype(TIPOS[a["componentType"]])
        assert v.get("byteStride", c * t.itemsize) == c * t.itemsize, "atributos intercalados"
        return np.frombuffer(blocos[a["bufferView"]], t, a["count"] * c, a.get("byteOffset", 0)).reshape(-1, c)

    def gravar(i, valores):
        a = j["accessors"][i]
        assert sum(x.get("bufferView") == a["bufferView"] for x in j["accessors"]) == 1, "bloco dividido"
        blocos[a["bufferView"]] = bytearray(np.ascontiguousarray(valores, np.dtype(TIPOS[a["componentType"]])).tobytes())
        a.update(count=len(valores), byteOffset=0)
        if "min" in a:
            a.update(min=[float(x) for x in valores.min(0)], max=[float(x) for x in valores.max(0)])

    for malha in j["meshes"]:
        for p in malha["primitives"]:
            at = p["attributes"]
            if set(at) != {"POSITION", "NORMAL", "TEXCOORD_0", "JOINTS_0", "WEIGHTS_0"} or "targets" in p:
                print(caminho, "fica como está:", sorted(at))
                continue
            juntas, w = ler(at["JOINTS_0"]).astype(int), ler(at["WEIGHTS_0"]).astype(float)
            pesos = np.zeros((len(w), int(juntas.max()) + 1))
            np.add.at(pesos, (np.arange(len(w))[:, None], juntas), w)
            pesos /= np.maximum(pesos.sum(1, keepdims=True), 1e-9)
            c = Costura(ler(at["POSITION"]), ler(at["NORMAL"]), ler(at["TEXCOORD_0"]), pesos, ler(p["indices"]).reshape(-1, 3))
            antes = (len(c.uv), len(c.tri), c.abertas())
            if antes[2] < len(c.tri) * 0.01:
                print("%s: já está fechada (%d arestas abertas)" % (caminho.split("/")[-1], antes[2]))
                continue
            for alcance in (perto * 0.1, perto * 0.35, perto):  # primeiro as mais juntas, para não trocar de vizinho
                for _ in range(12):
                    if not c.fechar(alcance * c.tam):
                        break
            remendos = c.tapar(fenda * c.tam)
            c.alisar()
            gravar(at["POSITION"], c.lugar[c.ponto].astype("<f4"))
            gravar(at["NORMAL"], c.normal.astype("<f4"))
            gravar(at["TEXCOORD_0"], c.uv.astype("<f4"))
            ossos = np.argsort(-c.peso, axis=1, kind="stable")[:, :4]
            w = np.take_along_axis(c.peso, ossos, 1)
            w /= np.maximum(w.sum(1, keepdims=True), 1e-9)
            cheio = {5121: 255, 5123: 65535}.get(j["accessors"][at["WEIGHTS_0"]]["componentType"])
            if cheio:
                w = np.round(w * cheio)
                w[:, 0] += cheio - w.sum(1)
            gravar(at["JOINTS_0"], np.where(w > 0, ossos, 0)[c.ponto])
            gravar(at["WEIGHTS_0"], w[c.ponto])
            if len(c.ponto) > 65535:
                j["accessors"][p["indices"]]["componentType"] = 5125
            gravar(p["indices"], c.tri.reshape(-1, 1))
            print("%s: bordas abertas %d -> %d, vértices %d -> %d, triângulos %d -> %d (%d de remendo)" % (
                caminho.split("/")[-1], antes[2], c.abertas(), antes[0], len(c.uv), antes[1], len(c.tri), remendos))
    corpo = bytearray()
    for v, bloco in zip(j["bufferViews"], blocos):
        corpo += b"\0" * (-len(corpo) % 4)
        v.update(byteOffset=len(corpo), byteLength=len(bloco))
        corpo += bloco
    corpo += b"\0" * (-len(corpo) % 4)
    j["buffers"][0]["byteLength"] = len(corpo)
    texto = json.dumps(j, separators=(",", ":"), ensure_ascii=False).encode()
    texto += b" " * (-len(texto) % 4)
    with open(saida or caminho, "wb") as f:
        f.write(struct.pack("<4sII", b"glTF", 2, 28 + len(texto) + len(corpo)))
        f.write(struct.pack("<I4s", len(texto), b"JSON") + texto + struct.pack("<I4s", len(corpo), b"BIN\0") + corpo)


if __name__ == "__main__":
    for c in sys.argv[1:]:
        soldar(c)
