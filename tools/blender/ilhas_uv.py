# Abre a malha na textura em poucas ilhas grandes. O "smart project" do Blender separa a face cada vez que a direção muda
# um pouco; numa superfície áspera (casco com cracas, pedra, gelo) isso dá milhares de ilhas de um triângulo, e com a folga
# em volta de cada uma só uns 5% da textura são usados. Aqui a direção é alisada antes, as faces são juntadas em regiões
# que olham para o mesmo lado, e cada região é desdobrada e arrumada: 60% ou mais de uso, três vezes mais nitidez com a
# mesma textura, e bem menos vértices repetidos nas costuras.
# Uso: from ilhas_uv import desdobrar; desdobrar(objeto, ilhas=350)
import heapq
import math
import bpy
import numpy as np


def _vizinhas(malha):
    """Para cada triângulo, os até três que dividem uma aresta com ele (-1: beira ou aresta com mais de duas faces)."""
    v = np.empty(len(malha.loops), int)
    malha.loops.foreach_get("vertex_index", v)
    f = v.reshape(-1, 3)
    n = len(f)
    a = np.stack([f, np.roll(f, -1, 1)], 2).reshape(-1, 2)
    a.sort(axis=1)
    chave = a[:, 0] * (f.max() + 1) + a[:, 1]
    ordem = np.argsort(chave, kind="stable")
    c = chave[ordem]
    muda = np.flatnonzero(np.r_[True, c[1:] != c[:-1], True])
    r = np.full(3 * n, -1)
    dupla = muda[:-1][np.diff(muda) == 2]
    p, q = ordem[dupla], ordem[dupla + 1]
    r[p], r[q] = q // 3, p // 3
    return f, r.reshape(-1, 3)


def _regioes(centro, normal, area, viz, quantas, giro, semente):
    """Junta as faces em regiões compactas que olham para o mesmo lado. giro: quanto uma face pode fugir da região."""
    rng = np.random.default_rng(semente)
    n = len(centro)
    raio = math.sqrt(area.sum() / quantas / math.pi)
    sementes = list(rng.choice(n, quantas, replace=False, p=area / area.sum()))
    eixo = normal[sementes].copy()
    limite = math.cos(math.radians(giro))
    lista = viz.tolist()
    for volta in range(9):
        de = np.full(n, -1)
        fila = [(0.0, int(s), k) for k, s in enumerate(sementes)]
        heapq.heapify(fila)
        lugar = centro[sementes]
        while fila:
            _, i, k = heapq.heappop(fila)
            if de[i] >= 0:
                continue
            de[i] = k
            for j in lista[i]:
                if j >= 0 and de[j] < 0:
                    d = float(normal[j] @ eixo[k])
                    if d > limite:
                        longe = float(np.linalg.norm(centro[j] - lugar[k])) / raio
                        heapq.heappush(fila, ((1 - d) * 2.0 + longe * 0.55, j, k))
        ultima = volta == 8
        # o que nenhuma região aceitou ganha semente própria (menos na última volta, quando só completa)
        sobra = np.flatnonzero(de < 0)
        if len(sobra) and not ultima:
            falta = set(sobra.tolist())
            while falta:
                s = max(falta, key=lambda i: area[i]) if len(falta) < 400 else next(iter(falta))
                pilha, grupo = [s], []
                falta.discard(s)
                while pilha:
                    i = pilha.pop()
                    grupo.append(i)
                    for j in lista[i]:
                        if j in falta and float(normal[j] @ normal[s]) > limite:
                            falta.discard(j)
                            pilha.append(j)
                de[grupo] = len(eixo)
                eixo = np.vstack([eixo, normal[s]])
        if ultima:
            break
        k = de.max() + 1
        soma = np.zeros((k, 3))
        np.add.at(soma, de, normal * area[:, None])
        eixo = soma / np.maximum(1e-12, np.linalg.norm(soma, axis=1, keepdims=True))
        massa = np.bincount(de, area, k)
        meio = np.stack([np.bincount(de, centro[:, e] * area, k) for e in range(3)], 1) / np.maximum(massa, 1e-12)[:, None]
        custo = np.linalg.norm(centro - meio[de], axis=1) / raio + (1 - (normal * eixo[de]).sum(1)) * 2
        ordem = np.lexsort((custo, de))
        primeira = np.flatnonzero(np.r_[True, de[ordem][1:] != de[ordem][:-1]])
        vivas = de[ordem][primeira]
        sementes, eixo = ordem[primeira], eixo[vivas]
        pequena = massa[vivas] < area.sum() / quantas * 0.06
        if volta < 7 and pequena.any():  # migalha não vira semente: as vizinhas tentam engolir
            sementes, eixo = sementes[~pequena], eixo[~pequena]
    # o que sobrou entra na região vizinha mais parecida
    while (de < 0).any():
        antes = (de < 0).sum()
        for i in np.flatnonzero(de < 0):
            ops = [(float(normal[i] @ eixo[de[j]]), de[j]) for j in lista[i] if j >= 0 and de[j] >= 0]
            if ops:
                de[i] = max(ops)[1]
        if (de < 0).sum() == antes:  # pedaço solto da malha sem região
            s = int(np.flatnonzero(de < 0)[0])
            de[s] = len(eixo)
            eixo = np.vstack([eixo, normal[s]])
    # migalhas: junta na vizinha com que mais divide beira, se não vira demais
    for _ in range(4):
        k = de.max() + 1
        massa = np.bincount(de, area, k)
        soma = np.zeros((k, 3))
        np.add.at(soma, de, normal * area[:, None])
        eixo = soma / np.maximum(1e-12, np.linalg.norm(soma, axis=1, keepdims=True))
        muda = 0
        for r in np.argsort(massa):
            if not 0 < massa[r] < area.sum() / quantas * 0.12:
                continue
            fs = np.flatnonzero(de == r)
            borda = {}
            for i in fs:
                for j in lista[i]:
                    if j >= 0 and de[j] != r:
                        borda[de[j]] = borda.get(de[j], 0) + 1
            boas = [(q, o) for o, q in borda.items() if float(eixo[o] @ eixo[r]) > limite]
            if boas:
                de[fs] = max(boas)[1]
                muda += 1
        if not muda:
            break
        de = _aparar(de, viz)
    return np.unique(_aparar(de, viz), return_inverse=True)[1]


def _aparar(de, viz, vezes=10):
    """Alisa a beira das regiões: a face com dois lados noutra região passa para ela (menos dente, menos vão na textura)."""
    par = np.arange(len(de)) % 2
    for v in range(vezes):
        x = np.where(viz >= 0, de[viz], -1 - np.arange(3)[None])
        nova = np.where((x[:, 0] == x[:, 1]) | (x[:, 0] == x[:, 2]), x[:, 0], np.where(x[:, 1] == x[:, 2], x[:, 1], de))
        muda = (nova != de) & (nova >= 0) & (par == v % 2)  # metade por vez: duas vizinhas não trocam de lugar
        de = np.where(muda, nova, de)
    return de


def _pedacos(de, viz):
    """O número da ilha de cada face: uma região pode ter ficado em dois pedaços."""
    ilha, liga = np.arange(len(de)), (viz >= 0) & (de[viz] == de[:, None])
    while True:
        nova = ilha.copy()
        for e in range(3):
            nova = np.where(liga[:, e], np.minimum(nova, ilha[viz[:, e]]), nova)
        if (nova == ilha).all():
            return np.unique(ilha, return_inverse=True)[1]
        ilha = nova


def _acertar_tamanho(uv, p, normal, area, ilha, peso):
    """Deixa as ilhas (uv, mudado aqui) na mesma escala da malha. A que o desdobrar não resolveu (sai um disco repuxado, ou
    uma lasca sem área) vai pela sombra dela no plano para onde olha."""
    uv[~np.isfinite(uv)] = 0.0
    area = np.maximum(area, 1e-14)
    a, b = uv[:, 1] - uv[:, 0], uv[:, 2] - uv[:, 0]
    na_uv = np.maximum(np.abs(a[:, 0] * b[:, 1] - a[:, 1] * b[:, 0]) / 2, 1e-16)
    k = ilha.max() + 1
    massa = np.bincount(ilha, area, k)
    r = np.log(na_uv / area)
    media = np.bincount(ilha, r * area, k) / massa
    torta = np.bincount(ilha, np.abs(r - media[ilha]) * area, k) / massa
    escala = np.sqrt(massa / np.bincount(ilha, na_uv, k))
    quer = np.sqrt(np.bincount(ilha, peso * area, k) / massa)
    for i in range(k):
        fs = np.flatnonzero(ilha == i)
        # ilha que virou um risco sem área cresceria mil vezes, e todas as outras sumiriam da textura
        comprida = np.ptp(uv[fs].reshape(-1, 2), axis=0).max() * escala[i] > 4.0 * np.ptp(p[fs].reshape(-1, 3), axis=0).max()
        if comprida or not torta[i] <= 0.4 or len(fs) < 4:
            z = (normal[fs] * area[fs, None]).sum(0)
            z = z / np.linalg.norm(z) if np.linalg.norm(z) > 1e-15 else np.array([0.0, 0.0, 1.0])  # lasca sem área não tem direção
            x = np.cross(z, (0, 0, 1) if abs(z[2]) < 0.9 else (1, 0, 0))
            x /= np.linalg.norm(x)
            uv[fs] = np.stack([p[fs] @ x, p[fs] @ np.cross(z, x)], 2) * quer[i]
        else:
            uv[fs] *= escala[i] * quer[i]


def uso(o):
    """Quanto da textura as ilhas ocupam, e quanto disso está em cima de outra ilha (uma grade de 1024)."""
    uv = np.empty(len(o.data.loops) * 2)
    o.data.uv_layers.active.data.foreach_get("uv", uv)
    t = uv.reshape(-1, 3, 2) * 1024
    conta = np.zeros((1024, 1024), np.uint8)
    for a, b, c in t:
        x0, y0 = np.maximum(0, np.floor(np.minimum(np.minimum(a, b), c)).astype(int))
        x1, y1 = np.minimum(1023, np.ceil(np.maximum(np.maximum(a, b), c)).astype(int))
        area = (b[0] - a[0]) * (c[1] - a[1]) - (b[1] - a[1]) * (c[0] - a[0])
        if abs(area) < 1e-9 or x1 < x0 or y1 < y0:
            continue
        gx, gy = np.meshgrid(np.arange(x0, x1 + 1) + 0.5, np.arange(y0, y1 + 1) + 0.5)
        u = ((b[0] - gx) * (c[1] - gy) - (b[1] - gy) * (c[0] - gx)) / area
        v = ((c[0] - gx) * (a[1] - gy) - (c[1] - gy) * (a[0] - gx)) / area
        conta[y0:y1 + 1, x0:x1 + 1] += ((u > 0) & (v > 0) & (u + v < 1)).astype(np.uint8)
    return (conta > 0).mean(), (conta > 1).mean() / max(1e-9, (conta > 0).mean())


def desdobrar(o, ilhas=300, giro=72.0, alisa=14, folga=0.0006, semente=1, peso=None):
    """Refaz a UV ativa de o (malha só de triângulos) e devolve quantas ilhas ficaram. folga: entre as ilhas, em fração da
    textura. peso(centros) -> quanto cada face pede de textura (1 = o normal)."""
    me = o.data
    f, viz = _vizinhas(me)
    co = np.empty(len(me.vertices) * 3)
    me.vertices.foreach_get("co", co)
    p = co.reshape(-1, 3)[f]
    cruz = np.cross(p[:, 1] - p[:, 0], p[:, 2] - p[:, 0])
    dobro = np.linalg.norm(cruz, axis=1)
    area, centro = np.maximum(dobro / 2, 1e-12), p.mean(1)
    normal = cruz / np.maximum(dobro, 1e-12)[:, None]
    tem = viz >= 0
    for _ in range(alisa):
        soma = normal * area[:, None]
        for e in range(3):
            soma += (normal[viz[:, e]] * area[viz[:, e], None]) * tem[:, e, None]
        normal = soma / np.maximum(1e-12, np.linalg.norm(soma, axis=1, keepdims=True))
    de = _regioes(centro, normal, area, viz, ilhas, giro, semente)
    costura = {}
    for e in range(3):
        fora = np.flatnonzero(tem[:, e] & (de[viz[:, e]] != de))
        for i in fora:
            a, b = f[i, e], f[i, (e + 1) % 3]
            costura[(min(a, b), max(a, b))] = True
    ar = np.empty(len(me.edges) * 2, int)
    me.edges.foreach_get("vertices", ar)
    ar = np.sort(ar.reshape(-1, 2), 1)
    me.edges.foreach_set("use_seam", [(int(a), int(b)) in costura for a, b in ar])
    me.update()
    bpy.ops.object.select_all(action="DESELECT")
    o.select_set(True)
    bpy.context.view_layer.objects.active = o
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.uv.select_all(action="SELECT")
    bpy.ops.uv.unwrap(method="MINIMUM_STRETCH", fill_holes=True, no_flip=True, iterations=12, margin=0.0)
    bpy.ops.object.mode_set(mode="OBJECT")
    uv = np.empty(len(me.loops) * 2)
    me.uv_layers.active.data.foreach_get("uv", uv)
    uv = uv.reshape(-1, 3, 2)
    _acertar_tamanho(uv, p, normal, area, _pedacos(de, viz), peso(centro) if peso else np.ones(len(f)))
    me.uv_layers.active.data.foreach_set("uv", uv.ravel())
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.uv.select_all(action="SELECT")
    bpy.ops.uv.pack_islands(rotate=True, rotate_method="ANY", scale=True, merge_overlap=False, margin_method="ADD", margin=folga, shape_method="CONCAVE")
    bpy.ops.object.mode_set(mode="OBJECT")
    return int(de.max() + 1)
