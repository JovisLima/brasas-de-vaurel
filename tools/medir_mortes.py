"""Mede como cada bicho termina o clipe "morrer" e reescreve a tabela DEITADO de scripts/inimigo_tripo.gd.

O clipe apoia o corpo no ponto mais baixo da malha inteira (assentar, em tools/blender/anim_fluida.py), que às vezes é o
galho do chifre, a ponta do rabo, a asa ou a antena: o tronco fica boiando. Aqui se mede, na pose final, a que altura o osso
do tronco estaria com o tronco e a cabeça encostados no chão (fração da altura do bicho). O jogo desce o corpo até lá.

Rodar depois de trocar um modelo, um clipe de morte ou uma linha de TOMBO (só precisa de numpy):
	python3 tools/medir_mortes.py          mostra a tabela
	python3 tools/medir_mortes.py grava    mostra e reescreve o trecho no script
"""
import json
import os
import re
import struct
import sys

import numpy as np

REPO = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
TRIPO = os.path.join(REPO, "scripts", "inimigo_tripo.gd")
## Ossos que apoiam o corpo deitado. Chifre, asa, rabo, antena, pata e pinça ficam de fora: podem entrar na terra.
TRONCO = r"(corpo|quadril|coluna|peito|abdome|casco$|torre|fumaca|cauda|base|caule|volta|barriga|farrapo|boca|carga)"
CABECA = r"(cabeca|pescoco|focinho|queixo)"
## A cabeça (gola, bico) segura o corpo no alto: conta só o tronco.
SO_TRONCO = ("kit_vespa", "kit_lagarto_gola", "kit_abutre")
## Quanto da malha pode passar do chão (%). O Casco-Coral se apoiava nos corais, que são do osso do corpo.
FOLGA = {"kit_casco_coral": 25}
## Os de fumaça e de lama não têm corpo para deitar: o próprio clipe leva o pano, os galhos e a lama até o chão (noite.py).
DESFEITOS = ("ini_enfumado", "ini_vulto", "ini_brumeiro", "ini_lodinho")
## Diferença menor que isto (fração da altura) não se vê: fica como está no clipe.
MINIMO = 0.025
TIPO = {5121: np.uint8, 5123: np.uint16, 5125: np.uint32, 5126: np.float32}
PARTES = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4, "MAT4": 16}


def matriz(q, t=(0, 0, 0), e=(1, 1, 1)):
	x, y, z, w = q
	m = np.eye(4)
	m[:3, :3] = np.array([[1 - 2 * (y * y + z * z), 2 * (x * y - z * w), 2 * (x * z + y * w)],
		[2 * (x * y + z * w), 1 - 2 * (x * x + z * z), 2 * (y * z - x * w)],
		[2 * (x * z - y * w), 2 * (y * z + x * w), 1 - 2 * (x * x + y * y)]]) * np.array(e)
	m[:3, 3] = t
	return m


class Glb:
	def __init__(self, nome):
		d = open(os.path.join(REPO, "assets", "modelos", "tripo", nome + ".glb"), "rb").read()
		n = struct.unpack("<I", d[12:16])[0]
		self.j, self.b = json.loads(d[20:20 + n]), d[28 + n:]
		self.nos = self.j["nodes"]
		self.pai = {c: i for i, no in enumerate(self.nos) for c in no.get("children", [])}
		self.clipes = {a["name"]: a for a in self.j.get("animations", [])}

	def acc(self, i):
		a = self.j["accessors"][i]
		bv = self.j["bufferViews"][a["bufferView"]]
		t, n = TIPO[a["componentType"]], PARTES[a["type"]]
		ini, tam = bv.get("byteOffset", 0) + a.get("byteOffset", 0), np.dtype(t).itemsize * n
		passo = bv.get("byteStride", tam)
		cru = np.stack([np.frombuffer(self.b, t, n, ini + k * passo) for k in range(a["count"])]) if passo != tam else \
			np.frombuffer(self.b, t, n * a["count"], ini).reshape(-1, n)
		return cru.astype(float) / (np.iinfo(t).max if a.get("normalized") else 1)

	def duracao(self, clipe):
		return max(self.j["accessors"][s["input"]]["max"][0] for s in self.clipes[clipe]["samplers"])

	def pose(self, clipe="", t=0.0):
		"""Matriz de cada nó no instante `t` do clipe."""
		loc = [[np.array(n.get("translation", (0, 0, 0)), float), np.array(n.get("rotation", (0, 0, 0, 1)), float), np.array(n.get("scale", (1, 1, 1)), float)] for n in self.nos]
		for c in self.clipes[clipe]["channels"] if clipe else []:
			s = self.clipes[clipe]["samplers"][c["sampler"]]
			ti, v = self.acc(s["input"])[:, 0], self.acc(s["output"])
			k = int(np.clip(np.searchsorted(ti, t) - 1, 0, max(len(ti) - 2, 0)))
			a, b = v[k], v[min(k + 1, len(v) - 1)]
			f = 0.0 if len(ti) < 2 else float(np.clip((t - ti[k]) / max(ti[k + 1] - ti[k], 1e-9), 0, 1))
			qual = {"translation": 0, "rotation": 1, "scale": 2}[c["target"]["path"]]
			if qual == 1 and np.dot(a, b) < 0:
				b = -b
			r = a + (b - a) * f
			loc[c["target"]["node"]][qual] = r / np.linalg.norm(r) if qual == 1 else r
		g = {}

		def de(i):
			if i not in g:
				m = matriz(loc[i][1], loc[i][0], loc[i][2])
				g[i] = de(self.pai[i]) @ m if i in self.pai else m
			return g[i]
		return [de(i) for i in range(len(self.nos))]

	def malha(self, g):
		"""(pontos da malha na pose, nome do osso que mais puxa cada um, altura do osso da raiz ou None)"""
		pts, donos, raiz = [], [], None
		for i, no in enumerate(self.nos):
			for p in self.j["meshes"][no["mesh"]]["primitives"] if "mesh" in no else []:
				at = p["attributes"]
				v = np.c_[self.acc(at["POSITION"]), np.ones(self.j["accessors"][at["POSITION"]]["count"])]
				if "skin" not in no:
					pts.append((v @ g[i].T)[:, :3])
					donos += ["corpo"] * len(v)
					continue
				pele = self.j["skins"][no["skin"]]
				ju = pele["joints"]
				inv = self.acc(pele["inverseBindMatrices"]).reshape(-1, 4, 4).transpose(0, 2, 1)
				m = np.stack([g[j] @ inv[k] for k, j in enumerate(ju)])
				o, w = self.acc(at["JOINTS_0"]).astype(int), self.acc(at["WEIGHTS_0"])
				w = w / np.maximum(w.sum(1, keepdims=True), 1e-9)
				pts.append(np.einsum("vk,vkij,vj->vi", w, m[o], v)[:, :3])
				donos += [self.nos[ju[k]]["name"] for k in o[np.arange(len(o)), w.argmax(1)]]
				raiz = g[next(j for j in ju if self.pai.get(j) not in ju)][:3, 3]
		return np.concatenate(pts), np.array(donos), raiz


def ler_tipos():
	src = open(TRIPO, encoding="utf-8").read()
	en = open(os.path.join(REPO, "scripts", "enemy.gd"), encoding="utf-8").read()
	tipos = {m[1]: (m[2], float(re.search(r'"alt_arq": ([\d.]+)', m[3])[1])) for m in re.finditer(r'^\t"(\w+)": \{[^\n]*?"arquivo": "(\w+)"(.*?)\},?\n', src, re.M | re.S)}
	for m in re.finditer(r'^\t"(\w+)": \["(\w+)", \{', src, re.M):
		tipos[m[1]] = tipos[m[2]]
	vivos = re.findall(r'^\t"(\w+)": \{"vida"', en, re.M)
	tombo = {}
	for m in re.finditer(r'^\t"(\w+)": \{(.*?)\},?$', src[src.index("const TOMBO := {"):].split("\n}")[0], re.M):
		par = {n: tuple(float(x) for x in v.split(",") if x.strip()) for n, v in re.findall(r'"(\w+)": (?:Vector2\()?([-\d., ]+)\)?', m[2])}
		tombo[m[1]] = par
	return src, {k: tipos[k] for k in vivos if k in tipos and not tipos[k][0].startswith("col_")}, tombo


def medir(tipo, arq, alt, tombo):
	g = Glb(arq)
	clipe = "morrer" if "morrer" in g.clipes else ""
	fim = min(tombo.get("para", (1e9,))[0], g.duracao(clipe)) if clipe else 0.0
	p, donos, osso = g.malha(g.pose(clipe, fim))
	if osso is None:
		osso = np.array([0, alt * 0.5, 0])  # sem esqueleto: o meio do corpo
	# do arquivo (olha para +Z) para o jogo (olha para -Z); o tombo gira e achata em volta dos pés
	gx, gz = np.radians(tombo.get("gira", (0, 0)))
	ang = np.hypot(gx, gz)
	meia = np.sin(ang / 2) / ang if ang > 0 else 0.0
	giro = matriz((gx * meia, 0, gz * meia, np.cos(ang / 2)))[:3, :3]
	larg, alto = tombo.get("achata", (1, 1))
	m = np.diag([larg, alto, larg]) @ giro @ np.diag([-1.0, 1.0, -1.0])
	apoio = np.array([re.match(TRONCO, d) is not None or (arq not in SO_TRONCO and re.match(CABECA, d) is not None) for d in donos])
	y = (p @ m.T)[apoio, 1]
	k = max(3, int(len(y) * FOLGA.get(arq, 2) / 100))
	chao = float(np.partition(y, k)[:k].max())
	return float((m @ osso)[1]) / alt, chao / alt


if __name__ == "__main__":
	src, tipos, tombos = ler_tipos()
	linhas, vistos = [], set()
	for tipo, (arq, alt) in tipos.items():
		chave = tipo if tipo in tombos else arq
		if chave in vistos or arq in DESFEITOS or arq == "che_sentinela" and tipo not in tombos:
			continue
		vistos.add(chave)
		osso, chao = medir(tipo, arq, alt, tombos.get(tipo, {}))
		fica = "" if tipo in tombos or abs(chao) >= MINIMO else "   (fica como está)"
		print(f"{tipo:16s} {arq:18s} tronco a {chao * 100:5.1f}% da altura do chão, osso deitado em {osso - chao:.3f}{fica}")
		if not fica:
			linhas.append(f'"{chave}": {osso - chao:.3f}')
	bloco = "const DEITADO := {\n" + "".join("\t" + ", ".join(linhas[i:i + 6]) + ",\n" for i in range(0, len(linhas), 6)) + "}"
	print("\n" + bloco)
	if "grava" in sys.argv:
		i = src.index("const DEITADO := {")
		open(TRIPO, "w", encoding="utf-8").write(src[:i] + bloco + src[src.index("\n}", i) + 2:])
