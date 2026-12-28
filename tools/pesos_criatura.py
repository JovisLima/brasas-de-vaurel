# Acha e conserta pedaço de criatura que estica como borracha (agulha na mão, sela que vira chifre, pele entre as garras).
# O defeito é peso de osso no lugar errado: a ponta fica presa em dois ossos que se afastam.
# Uso:  python3 tools/pesos_criatura.py medir     assets/modelos/tripo/kit_*.glb
#       python3 tools/pesos_criatura.py consertar assets/modelos/tripo/kit_corcel.glb   (regrava só os pesos, no próprio arquivo)
#       python3 tools/pesos_criatura.py barriga assets/modelos/tripo/kit_javali_gelo.glb   (quatro patas: solta a barriga da coxa e conserta)
# Rode de novo depois de refazer um .glb no Blender ou de soldar emenda: a exportação traz os pesos velhos de volta.
# "extra" é quanto a pior aresta cresce além do tamanho dela parada, em % da altura do bicho (até uns 8% não se nota).
# "frestas" são os pontos de emenda aberta que se afastam na animação. A barriga nem sempre ganha: confira na corrida antes de guardar.
# Precisa de: numpy e scipy. Só lê e escreve o arquivo, sem Blender nem Godot.
import sys, re, json, struct
import numpy as np
import scipy.sparse as sp
import scipy.sparse.linalg as spl
from scipy.sparse.csgraph import connected_components, dijkstra
from scipy.spatial import cKDTree

TIPO = {5120: np.int8, 5121: np.uint8, 5122: np.int16, 5123: np.uint16, 5125: np.uint32, 5126: np.float32}
LARG = {'SCALAR': 1, 'VEC2': 2, 'VEC3': 3, 'VEC4': 4, 'MAT4': 16}
QUADROS = 20            # poses medidas em cada clipe
RAIOS = (.02, .035, .05, .07, .1)       # até onde a transição nova se espalha (partes da altura)


def matriz(t, q, e):
	x, y, z, w = q
	r = np.array([[1-2*(y*y+z*z), 2*(x*y-z*w), 2*(x*z+y*w)], [2*(x*y+z*w), 1-2*(x*x+z*z), 2*(y*z-x*w)], [2*(x*z-y*w), 2*(y*z+x*w), 1-2*(x*x+y*y)]])
	m = np.eye(4); m[:3, :3] = r*e; m[:3, 3] = t
	return m


class Criatura:
	def __init__(s, caminho):
		s.caminho = caminho
		d = open(caminho, 'rb').read(); n = struct.unpack('<I', d[12:16])[0]
		s.inicio = 28+n; s.d = bytearray(d); s.j = json.loads(d[20:20+n])
		s.nos = s.j['nodes']; s.pai = {c: i for i, x in enumerate(s.nos) for c in x.get('children', [])}
		pele = [(x, p) for x in s.nos if 'mesh' in x and 'skin' in x for p in s.j['meshes'][x['mesh']]['primitives']]
		if not pele or not s.j.get('animations'): raise ValueError('sem esqueleto ou sem animação')
		no, prim = max(pele, key=lambda p: s.j['accessors'][p[1]['attributes']['POSITION']]['count'])
		s.at = prim['attributes']; sk = s.j['skins'][no['skin']]; s.juntas = sk['joints']; s.nb = len(s.juntas)
		s.ibm = s.ler(sk['inverseBindMatrices']).reshape(-1, 4, 4).transpose(0, 2, 1).astype(float)
		v = np.c_[s.ler(s.at['POSITION']).astype(float), np.ones(s.j['accessors'][s.at['POSITION']]['count'])]
		w = s.ler(s.at['WEIGHTS_0']).astype(float); w /= np.maximum(w.sum(1, keepdims=True), 1e-9)
		s.W0 = np.zeros((len(v), s.nb)); np.add.at(s.W0, (np.arange(len(v))[:, None], s.ler(s.at['JOINTS_0']).astype(int)), w)
		# vértice repetido na emenda da textura é um ponto só
		parado = s.pele(s.ossos(None, 0), v, s.W0); s.alt = np.ptp(parado[:, 1])
		par = cKDTree(parado).query_pairs(1e-5*s.alt, output_type='ndarray').reshape(-1, 2)
		s.no = connected_components(sp.coo_matrix((np.ones(len(par)), (par[:, 0], par[:, 1])), (len(v),)*2), directed=False)[1]
		s.n = s.no.max()+1; c = np.bincount(s.no)[:, None]; junta = lambda a: np.stack([np.bincount(s.no, a[:, k], s.n) for k in range(a.shape[1])], 1)/c
		s.v = junta(v); s.P = junta(parado); s.W = junta(s.W0)
		I = s.no[s.ler(prim['indices']).astype(int).reshape(-1, 3)]
		e = np.sort(np.concatenate([I[:, [0, 1]], I[:, [1, 2]], I[:, [2, 0]]]), 1); e, q = np.unique(e[e[:, 0] != e[:, 1]], axis=0, return_counts=True)
		s.E = e; s.l0 = np.linalg.norm(s.P[e[:, 0]]-s.P[e[:, 1]], axis=1)
		s.poses = [s.ossos(a, f/QUADROS) for a in s.j['animations'] for f in range(QUADROS)]
		# beiras soltas quase encostadas contam como ligadas, senão a emenda abre
		b = np.unique(e[q == 1]); x = cKDTree(s.P[b]).query_pairs(.008*s.alt, output_type='ndarray').reshape(-1, 2) if len(b) > 1 else np.zeros((0, 2), int)
		s.beira = b[x]
		lig = np.concatenate([e, b[x]]) if len(x) else e; l = np.maximum(np.linalg.norm(s.P[lig[:, 0]]-s.P[lig[:, 1]], axis=1), 1e-4*s.alt)
		s.G = sp.coo_matrix((np.r_[l, l], (np.r_[lig[:, 0], lig[:, 1]], np.r_[lig[:, 1], lig[:, 0]])), (s.n, s.n)).tocsr()

	def onde(s, i):
		a = s.j['accessors'][i]; bv = s.j['bufferViews'][a['bufferView']]
		return s.inicio+bv.get('byteOffset', 0)+a.get('byteOffset', 0), TIPO[a['componentType']], LARG[a['type']], a['count'], bv.get('byteStride', 0)

	def ler(s, i):
		o, t, n, q, passo = s.onde(i)
		if passo and passo != np.dtype(t).itemsize*n: raise ValueError('dados intercalados')
		r = np.frombuffer(s.d, t, n*q, o).copy()
		return r.reshape(q, n) if n > 1 else r

	def ossos(s, anim, parte):
		"""matriz de cada osso num ponto do clipe (parte de 0 a 1); sem clipe, a pose de repouso"""
		L = []
		for x in s.nos:
			if 'matrix' in x: L.append(np.array(x['matrix'], float).reshape(4, 4).T)
			else: L.append([np.array(x.get('translation', (0, 0, 0)), float), np.array(x.get('rotation', (0, 0, 0, 1)), float), np.array(x.get('scale', (1, 1, 1)), float)])
		if anim:
			t = parte*max(s.j['accessors'][a['input']]['max'][0] for a in anim['samplers'])
			for c in anim['channels']:
				k = {'translation': 0, 'rotation': 1, 'scale': 2}.get(c['target']['path']); no = c['target'].get('node'); a = anim['samplers'][c['sampler']]
				if k is None or no is None or not isinstance(L[no], list): continue
				ti, val = s.ler(a['input']), s.ler(a['output']).astype(float)
				if a.get('interpolation') == 'CUBICSPLINE': val = val.reshape(len(ti), 3, -1)[:, 1]
				i = int(np.clip(np.searchsorted(ti, t)-1, 0, max(len(ti)-2, 0))); u, w = val[i], val[min(i+1, len(ti)-1)]
				f = np.clip((t-ti[i])/max(ti[min(i+1, len(ti)-1)]-ti[i], 1e-9), 0, 1)
				if a.get('interpolation') == 'STEP': f = float(f >= 1)
				if k == 1 and u@w < 0: w = -w
				r = u*(1-f)+w*f; L[no][k] = r/np.linalg.norm(r) if k == 1 else r
		L = [matriz(*x) if isinstance(x, list) else x for x in L]; M = [None]*len(L)
		def mundo(i):
			if M[i] is None: M[i] = L[i] if i not in s.pai else mundo(s.pai[i])@L[i]
			return M[i]
		return np.array([(mundo(k)@s.ibm[b])[:3] for b, k in enumerate(s.juntas)])

	def pele(s, M, v, W): return np.einsum('vb,bij,vj->vi', W, M, v, optimize=True)

	def esticado(s, W=None):
		"""por aresta: o maior tamanho em todos os clipes e se passou da conta"""
		m = np.zeros(len(s.E))
		for M in s.poses:
			p = s.pele(M, s.v, s.W if W is None else W); m = np.maximum(m, np.linalg.norm(p[s.E[:, 0]]-p[s.E[:, 1]], axis=1))
		return m, (m > .05*s.alt) & (m > 2.2*s.l0+.01*s.alt)

	def nota(s, W=None):
		m, r = s.esticado(W); x = (m-s.l0)*r/s.alt*100
		return int(r.sum()), float(x.max(initial=0)), float(x.sum())

	def frestas(s, W=None):
		"""pontos de beira encostados na pose de repouso que se afastam mais de 2% da altura em algum clipe"""
		m = np.zeros(len(s.beira))
		for M in s.poses:
			p = s.pele(M, s.v, s.W if W is None else W); m = np.maximum(m, np.linalg.norm(p[s.beira[:, 0]]-p[s.beira[:, 1]], axis=1))
		return int((m > .02*s.alt).sum())

	def perto(s, sementes, raio): return dijkstra(s.G, directed=False, indices=np.where(sementes)[0], min_only=True) <= raio*s.alt

	def limpa(s, W):
		"""quatro ossos por vértice, que é o que o jogo lê"""
		W = np.maximum(W, 0); np.put_along_axis(W, np.argsort(-W, 1)[:, 4:], 0, 1); W[W < .01] = 0
		return W/np.maximum(W.sum(1, keepdims=True), 1e-9)

	def refazer(s, R):
		"""pesos novos para os pontos R, em transição suave entre os vizinhos de fora"""
		g = s.G.copy(); g.data = 1/np.maximum(g.data, .004*s.alt); q, lab = connected_components(g, directed=False)
		tem = np.zeros(q, bool); tem[lab[~R]] = True; R = R & tem[lab]          # ilha solta inteira não tem de onde copiar
		i, b = np.where(R)[0], np.where(~R)[0]; W = s.W.copy()
		if len(i):
			L = (sp.diags(np.asarray(g.sum(1)).ravel())-g).tocsr(); W[i] = np.asarray(spl.spsolve(L[i][:, i].tocsc(), -(L[i][:, b]@W[b]))).reshape(len(i), -1)
		return s.limpa(W)

	def vazados(s):
		"""remendo de um osso longe do corpo dele e cercado de ossos que não são vizinhos: peso que vazou por estar perto na pose de repouso"""
		dono = s.W.argmax(1); g = s.G.tocoo(); ig = dono[g.row] == dono[g.col]
		q, lab = connected_components(sp.coo_matrix((np.ones(ig.sum()), (g.row[ig], g.col[ig])), (s.n, s.n)), directed=False)
		tam = np.bincount(lab); de = np.zeros(q, int); de[lab] = dono; maior = np.zeros(s.nb); np.maximum.at(maior, de, tam)
		viz = np.eye(s.nb, dtype=bool); pos = {k: b for b, k in enumerate(s.juntas)}
		for b, k in enumerate(s.juntas):
			p = s.pai.get(k)
			while p is not None and p not in pos: p = s.pai.get(p)
			if p is not None: viz[b, pos[p]] = viz[pos[p], b] = True
		ruim = np.zeros(q, bool)
		for c in np.where(tam < .5*maior[de])[0]:
			em_volta = np.unique(dono[g.col[~ig & (lab[g.row] == c)]]); ruim[c] = len(em_volta) > 0 and not viz[de[c], em_volta].any()
		return ruim[lab]

	def soltar_barriga(s):
		"""o que está preso na coxa mas longe do osso dela (barriga, placa do ombro) passa a seguir o tronco na mesma altura do corpo"""
		nome = [s.nos[k].get('name', '') for k in s.juntas]; ix = {n: b for b, n in enumerate(nome)}
		tronco = [b for b, n in enumerate(nome) if not re.match(r'pata|pe\d|orelha|galho|chifre|sela|asa', n)]
		pos = [(np.r_[m, [[0, 0, 0, 1]]]@np.linalg.inv(i))[:3, 3] for m, i in zip(s.ossos(None, 0), s.ibm)]
		def longe(a, b): t = np.clip((s.P-pos[a])@(pos[b]-pos[a])/((pos[b]-pos[a])@(pos[b]-pos[a])), 0, 1); return np.linalg.norm(s.P-pos[a]-t[:, None]*(pos[b]-pos[a]), axis=1), t
		W = s.W.copy(); tirou = np.zeros(s.n)
		for n, a in ix.items():
			m = re.fullmatch(r'pata(\d_[de])_a', n)
			b, c = (ix.get(f'pata{m[1]}_{k}') if m else None for k in 'bc')
			if b is None or c is None: continue
			d, t = longe(b, c); q = (s.W[:, b] > .6) & (t > .1) & (t < .9); grosso = 1.55*(np.percentile(d[q], 80) if q.sum() > 8 else .06*s.alt)
			f = np.clip((longe(a, b)[0]/grosso-1.15)/.75, 0, 1); f = f*f*(3-2*f); x = W[:, a]*f; tirou += x; W[:, a] -= x
			outro = np.clip(-np.sign(pos[a][0])*s.P[:, 0]/(.03*s.alt), 0, 1)          # a perna de um lado não puxa o outro
			for k in (a, b): x = W[:, k]*outro; tirou += x; W[:, k] -= x
		bom = np.where(s.W[:, tronco].sum(1) > .88)[0]; T = s.W[bom][:, tronco]; T /= T.sum(1, keepdims=True)
		eixo = np.array([.15, .25, 1.]); d, j = cKDTree(s.P[bom]*eixo).query(s.P*eixo, k=24); w = 1/(d+.01*s.alt)**2
		W[:, tronco] += np.einsum('ij,ijk->ik', w/w.sum(1, keepdims=True), T[j])*tirou[:, None]
		s.W = s.limpa(W); mudou = tirou > .02
		if mudou.any() and not mudou.all(): s.W = s.refazer(s.perto(mudou, .03) & s.perto(~mudou, .03))

	def consertar(s):
		nota = s.nota(); o = s.vazados()
		if o.any():
			W = s.refazer(s.perto(o, .012)); n = s.nota(W)
			if n[2] <= nota[2]: s.W, nota = W, n
		for _ in range(6):          # em cada volta, o menor raio que mais desmancha
			_, r = s.esticado()
			if not r.any(): break
			sem = np.zeros(s.n, bool); sem[s.E[r].ravel()] = True; melhor = None
			for raio in RAIOS:
				W = s.refazer(s.perto(sem, raio)); n = s.nota(W)
				if melhor is None or n[2] < melhor[0][2]*.93: melhor = (n, W)
			if melhor[0][2] > nota[2]*.97: break
			nota, s.W = melhor
		return nota

	def gravar(s):
		"""troca só os pesos que mudaram, no mesmo lugar do arquivo: malha, textura e animação ficam byte a byte iguais"""
		W = s.limpa(s.W)[s.no]; muda = np.abs(W-s.W0).max(1) > 1e-3; o = np.argsort(-W, 1)[:, :4]; p = np.take_along_axis(W, o, 1); p /= p.sum(1, keepdims=True)
		jo, w = s.ler(s.at['JOINTS_0']), s.ler(s.at['WEIGHTS_0'])
		if w.dtype != np.float32: m = np.iinfo(w.dtype).max; p = np.floor(p*m).astype(int); p[:, 0] += m-p.sum(1)
		jo[muda] = np.where(p > 0, o, 0)[muda]; w[muda] = p[muda].astype(w.dtype)
		for i, a in ((s.at['JOINTS_0'], jo), (s.at['WEIGHTS_0'], w)): x = s.onde(i)[0]; s.d[x:x+a.nbytes] = a.tobytes()
		open(s.caminho, 'wb').write(s.d); return int(muda.sum())


if __name__ == '__main__':
	if len(sys.argv) < 3 or sys.argv[1] not in ('medir', 'consertar', 'barriga'): sys.exit('uso: pesos_criatura.py medir|consertar|barriga arquivo.glb [...]')
	for f in sys.argv[2:]:
		nome = f.split('/')[-1]
		try: c = Criatura(f)
		except (ValueError, KeyError) as e: print(f'{nome:28s} pulado: {e}'); continue
		a = c.nota(); g = c.frestas(); fim = ''
		if sys.argv[1] == 'barriga':
			c.soltar_barriga(); n = c.consertar()
			fim = f' -> {n[0]:4d} arestas, {n[1]:4.1f}%, {c.frestas()} frestas ({c.gravar()} vértices)'
		if sys.argv[1] == 'consertar' and a[0]:
			n = c.consertar()
			fim = f' -> {n[0]:4d} arestas, {n[1]:4.1f}% ({c.gravar()} vértices)' if n[2] < a[2]*.97 else ' (não melhora: deixado como estava)'
		print(f'{nome:28s} {a[0]:4d} arestas esticadas, extra {a[1]:4.1f}% da altura, {g} frestas{fim}', flush=True)
