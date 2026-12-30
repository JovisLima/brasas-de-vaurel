#!/usr/bin/env python3
"""Armadura do Tripo (seis peças numa folha: elmo, peitoral, ombreira / luva, cinto, bota) no formato do jogo.

Separa as peças pela posição, põe cada uma de frente (+Z no arquivo), corta a mão da luva (fica a braçadeira: a mão do
personagem aparece, pintada de luva por tools/pintar_roupas.py), tira o avesso que ninguém vê, reduz a malha e assa cor e
relevo da malha cheia numa textura só. A braçadeira sai sempre no mesmo jeito: a da mão esquerda, com o cotovelo para cima,
o polegar para a frente (+Z) e as costas da mão para fora (+X).

  python3 tools/armaduras_do_tripo.py <pasta com <id>/x/*.obj> <saída> [id ...]      (precisa de bpy, numpy, scipy, pillow)

Depois: tools/suavizar_detalhe.py em cada .glb, importar, tests/assar_armaduras.tscn. Os originais e o texto pedido ao
Tripo ficam em arte-tripo/personagem-novo/armaduras, na pasta do projeto.
"""
import glob
import math
import os
import sys

import bpy
import numpy as np
from mathutils import Matrix, Vector
from mathutils.bvhtree import BVHTree

NOMES = [['elmo', 'peitoral', 'ombreira'], ['luva', 'cinto', 'bota']]
TRIS = {'elmo': 1700, 'peitoral': 2800, 'ombreira': 1900, 'luva': 900, 'cinto': 900, 'bota': 1500}
COR, RELEVO = 2048, 1024
# "luva": (espelha, onde corta: fração da altura contada de cima). O Tripo desenha quase sempre a mão direita, com as costas
# para a frente; a braçadeira é sempre a esquerda.
# "volta": graus em volta do eixo de pé da peça que saiu de lado (as botas de bico para a esquerda de quem olha)
# "espelha": a ombreira que saiu do ombro direito
# "funde": peças feitas de centenas de pedacinhos soltos (palha, corda): viram uma casca só antes de reduzir, senão os
# pedacinhos ficam com todos os triângulos e o pano rasga
KITS = {
    'couraca_ferro': dict(luva=(True, 0.47)),
    'manto_sal': dict(luva=(False, 0.45), volta={'bota': 80}, funde=('ombreira', 'elmo')),
    'gibao_casca': dict(luva=(True, 0.50), volta={'bota': 80}, espelha=('ombreira',)),
    'gibao_la': dict(luva=(True, 0.36), volta={'bota': 80}),
    'couraca_pedra': dict(luva=(True, 0.50)),
    'capa_charco': dict(luva=(True, 0.43), volta={'bota': 80}, funde=('elmo', 'peitoral', 'ombreira', 'luva', 'cinto')),
    'armadura_eco': dict(luva=(True, 0.55)),
    'carapaca': dict(luva=(True, 0.47), volta={'bota': 80}),
}
TUBOS = ('peitoral', 'cinto', 'luva', 'bota')  # o corpo passa por dentro: o avesso longe das bocas não aparece


def so(o):
    bpy.ops.object.select_all(action='DESELECT')
    o.select_set(True)
    bpy.context.view_layer.objects.active = o


def ler(me, campo, attr, n, tipo='f4'):
    a = np.empty(len(campo) * n, tipo)
    campo.foreach_get(attr, a)
    return a.reshape(-1, n) if n > 1 else a


def separar(o):
    """{peça: faces} pela casa da folha em que cada pedaço ligado está."""
    from scipy.sparse import coo_matrix
    from scipy.sparse.csgraph import connected_components
    me = o.data
    P = ler(me, me.vertices, 'co', 3)
    F = ler(me, me.polygons, 'vertices', 3, 'i4')
    _, solda = np.unique(np.round(P, 4), axis=0, return_inverse=True)
    f = solda.ravel()[F]
    n = f.max() + 1
    _, lab = connected_components(coo_matrix((np.ones(len(f) * 2), (np.r_[f[:, 0], f[:, 1]], np.r_[f[:, 1], f[:, 2]])), (n, n)), directed=False)
    lab = lab[f[:, 0]]
    C = P[F].mean(1)
    ids, cont = np.unique(lab, return_counts=True)
    meio = np.array([[(C[lab == i, k].min() + C[lab == i, k].max()) / 2 for k in (0, 2)] for i in ids])
    grandes = np.argsort(-cont)[:6]
    # as seis maiores dão as casas; o resto vai com a mais perto
    alto = grandes[np.argsort(-meio[grandes, 1])]
    casa = {}
    for linha, g in enumerate((alto[:3], alto[3:])):
        for col, k in enumerate(g[np.argsort(meio[g, 0])]):
            casa[NOMES[linha][col]] = k
    from scipy.spatial import cKDTree
    arv = {nome: cKDTree(C[lab == ids[k]][::7]) for nome, k in casa.items()}
    dono = {}
    for i in ids:
        q = C[lab == i]
        q = q[::max(1, len(q) // 60)]
        dono[i] = min(arv, key=lambda nm: arv[nm].query(q)[0].min())
    nomes = np.array([dono[i] for i in ids])[np.searchsorted(ids, lab)]
    return {nome: np.nonzero(nomes == nome)[0] for nome in casa}


def recorte(o, faces, nome, conf):
    """Só as `faces` de `o`, com a peça no meio e de frente."""
    import bmesh
    alta = o.copy()
    alta.data = o.data.copy()
    bpy.context.scene.collection.objects.link(alta)
    bm = bmesh.new()
    bm.from_mesh(alta.data)
    bm.faces.ensure_lookup_table()
    fica = np.zeros(len(bm.faces), bool)
    fica[faces] = True
    bmesh.ops.delete(bm, geom=[bm.faces[k] for k in np.nonzero(~fica)[0]], context='FACES')
    P = np.array([v.co[:] for v in bm.verts])
    m = (P.min(0) + P.max(0)) / 2
    espelha = False
    M = Matrix.Translation(-Vector(m))
    if nome == 'luva':
        espelha, corte = conf['luva']
        # o braço do Tripo vem meio inclinado: primeiro o eixo dele fica de pé, medido só no trecho que fica
        Q = (P - m)[P[:, 2] > P[:, 2].max() - corte * np.ptp(P[:, 2])]
        for _ in range(3):
            zs = np.linspace(Q[:, 2].min(), Q[:, 2].max(), 11)
            fatias = [Q[(Q[:, 2] >= z0) & (Q[:, 2] < z1)] for z0, z1 in zip(zs[1:-2], zs[2:-1])]
            c = np.array([(f.min(0) + f.max(0)) / 2 for f in fatias])
            eixo = np.linalg.svd(c - c.mean(0))[2][0]
            eixo = Vector((eixo * np.sign(eixo[2])).tolist())
            G = eixo.rotation_difference(Vector((0, 0, 1))).to_matrix().to_4x4()
            M = G @ M
            Q = Q @ np.array(G.to_3x3()).T
        if espelha:
            M = Matrix.Scale(-1, 4, (1, 0, 0)) @ M
        M = Matrix.Rotation(math.radians(90), 4, 'Z') @ M
        bmesh.ops.transform(bm, matrix=M, verts=bm.verts)
        z = np.array([v.co.z for v in bm.verts])
        bmesh.ops.bisect_plane(bm, geom=bm.verts[:] + bm.edges[:] + bm.faces[:], plane_co=(0, 0, z.max() - corte * np.ptp(z)),
                               plane_no=(0, 0, -1), clear_outer=True)
        Q = np.array([v.co[:] for v in bm.verts])
        M = Matrix.Translation(-Vector(((Q.min(0) + Q.max(0)) / 2).tolist()))
    elif nome in conf.get('volta', {}):
        M = Matrix.Rotation(math.radians(conf['volta'][nome]), 4, 'Z') @ M
    elif nome in conf.get('espelha', ()):
        espelha = True
        M = Matrix.Scale(-1, 4, (1, 0, 0)) @ M
    if espelha:
        bmesh.ops.reverse_faces(bm, faces=bm.faces[:])
    bmesh.ops.transform(bm, matrix=M, verts=bm.verts)
    bm.to_mesh(alta.data)
    bm.free()
    if alta.data.has_custom_normals:
        so(alta)
        bpy.ops.mesh.customdata_custom_splitnormals_clear()
    alta.name = nome + '_alta'
    return alta


def reduzir(alta, nome, conf):
    import bmesh
    b = alta.copy()
    b.data = alta.data.copy()
    b.name = nome
    bpy.context.scene.collection.objects.link(b)
    so(b)
    b.data.materials.clear()
    while b.data.uv_layers:
        b.data.uv_layers.remove(b.data.uv_layers[0])
    bm = bmesh.new()
    bm.from_mesh(b.data)
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=0.0003)
    bm.to_mesh(b.data)
    bm.free()

    def reduz(alvo):
        d = b.modifiers.new('d', 'DECIMATE')
        d.ratio = min(1.0, alvo / max(len(b.data.polygons), 1))
        bpy.ops.object.modifier_apply(modifier='d')

    if nome in conf.get('funde', ()):
        bm = bmesh.new()  # a boca cortada da luva precisa de tampa, senão não há dentro e fora
        bm.from_mesh(b.data)
        bmesh.ops.holes_fill(bm, edges=[e for e in bm.edges if e.is_boundary], sides=0)
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        bm.to_mesh(b.data)
        bm.free()
        r = b.modifiers.new('r', 'REMESH')
        r.mode, r.voxel_size, r.adaptivity = 'VOXEL', 0.0024, 0.0
        bpy.ops.object.modifier_apply(modifier='r')
    reduz(TRIS[nome] * 6)
    if nome in TUBOS:
        tirar_avesso(b)
    reduz(TRIS[nome])
    bpy.ops.object.shade_smooth()
    return b


def tirar_avesso(b):
    """Tira as faces de dentro do tubo, menos as que ficam perto de uma boca."""
    import bmesh
    bm = bmesh.new()
    bm.from_mesh(b.data)
    bm.normal_update()
    arv = BVHTree.FromBMesh(bm)
    rng = np.random.default_rng(1)
    raios = rng.normal(size=(48, 3))
    raios /= np.linalg.norm(raios, axis=1, keepdims=True)
    P = np.array([v.co[:] for v in bm.verts])
    fora = []
    for f in bm.faces:
        c = f.calc_center_median()
        perto = P[np.abs(P[:, 2] - c.z) < 0.02]
        eixo = Vector((*((perto[:, :2].min(0) + perto[:, :2].max(0)) / 2).tolist(), c.z))
        r = c - eixo
        if r.length < 1e-5 or f.normal.dot(r.normalized()) > -0.15:
            continue
        o = c + f.normal * 1e-4
        livre = tot = 0
        for d in raios:
            d = Vector(d.tolist())
            if d.dot(f.normal) < 0.1:
                continue
            tot += 1
            livre += arv.ray_cast(o, d)[0] is None
        if livre < 0.42 * tot:
            fora.append(f)
    bmesh.ops.delete(bm, geom=fora, context='FACES')
    bm.to_mesh(b.data)
    bm.free()


def assar(pares):
    """Uma textura de cor e uma de relevo para as seis peças."""
    bpy.ops.object.select_all(action='DESELECT')
    for _, b in pares:
        b.select_set(True)
    bpy.context.view_layer.objects.active = pares[0][1]
    bpy.ops.object.mode_set(mode='EDIT')
    bpy.ops.mesh.select_all(action='SELECT')
    bpy.ops.uv.smart_project(angle_limit=math.radians(62), margin_method='FRACTION', island_margin=0.002, area_weight=0.4)
    bpy.ops.uv.select_all(action='SELECT')
    bpy.ops.uv.average_islands_scale()
    bpy.ops.uv.pack_islands(rotate=True, margin_method='FRACTION', margin=0.003)
    bpy.ops.object.mode_set(mode='OBJECT')
    sc = bpy.context.scene
    sc.render.engine = 'CYCLES'
    sc.cycles.samples = 2
    sc.cycles.use_denoising = False
    k = sc.render.bake
    k.use_selected_to_active, k.cage_extrusion, k.max_ray_distance = True, 0.008, 0.02
    mat = bpy.data.materials.new('armadura')
    mat.use_nodes = True
    nt = mat.node_tree
    bsdf = nt.nodes['Principled BSDF']
    bsdf.inputs['Roughness'].default_value = 0.85
    bsdf.inputs['Metallic'].default_value = 0.0
    nos = {}
    for tipo, lado in (('cor', COR), ('nor', RELEVO)):
        im = bpy.data.images.new(tipo, lado, lado)
        if tipo == 'nor':
            im.colorspace_settings.name = 'Non-Color'
        nos[tipo] = nt.nodes.new('ShaderNodeTexImage')
        nos[tipo].image = im
    for _, b in pares:
        b.data.materials.append(mat)
    saidas = []  # a cor da malha cheia sai sem luz (emissão); o relevo, com o material dela
    for m in {m.name: m for a, _ in pares for m in a.data.materials}.values():
        t = m.node_tree
        tex = next(l.from_node for l in t.links if l.to_socket.name == 'Base Color')
        em = t.nodes.new('ShaderNodeEmission')
        t.links.new(tex.outputs[0], em.inputs[0])
        fim = next(n for n in t.nodes if n.type == 'OUTPUT_MATERIAL').inputs[0]
        saidas.append((t, em.outputs[0], fim.links[0].from_socket, fim))
    for tipo, passe in (('cor', 'EMIT'), ('nor', 'NORMAL')):
        for arvore, emite, comum, fim in saidas:
            arvore.links.new(emite if tipo == 'cor' else comum, fim)
        nt.nodes.active = nos[tipo]
        k.margin = 10 if tipo == 'cor' else 5
        for i, (a, b) in enumerate(pares):
            for x in bpy.context.scene.objects:
                x.hide_render = x not in (a, b)
            bpy.ops.object.select_all(action='DESELECT')
            a.select_set(True)
            b.select_set(True)
            bpy.context.view_layer.objects.active = b
            k.use_clear = i == 0
            bpy.ops.object.bake(type=passe)
        nos[tipo].image.pack()
    nt.links.new(nos['cor'].outputs[0], bsdf.inputs['Base Color'])
    nm = nt.nodes.new('ShaderNodeNormalMap')
    nt.links.new(nos['nor'].outputs[0], nm.inputs['Color'])
    nt.links.new(nm.outputs[0], bsdf.inputs['Normal'])


def fazer(id_, pasta, saida):
    arq = glob.glob(os.path.join(pasta, id_, 'x', '*.obj'))[0]
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.wm.obj_import(filepath=arq)
    o = bpy.context.selected_objects[0]
    # a folha sai do Tripo de frente para +X: passa a olhar para -Y, que é o +Z do arquivo do jogo
    o.data.transform(Matrix.Rotation(math.radians(-90), 4, 'Z') @ o.matrix_world)
    o.matrix_world = Matrix()
    conf = KITS[id_]
    pares = []
    for nome, faces in sorted(separar(o).items()):
        a = recorte(o, faces, nome, conf)
        pares.append((a, reduzir(a, nome, conf)))
    bpy.data.objects.remove(o)
    assar(pares)
    bpy.ops.object.select_all(action='DESELECT')
    for _, b in pares:
        b.hide_render = False
        b.select_set(True)
    bpy.ops.export_scene.gltf(filepath=os.path.join(saida, 'kit_%s.glb' % id_), use_selection=True, export_format='GLB', export_image_format='JPEG',
                              export_jpeg_quality=88, export_tangents=False, export_animations=False)
    print('KIT', id_, {b.name: (len(b.data.polygons), [round(v, 3) for v in b.dimensions]) for _, b in pares})


if __name__ == '__main__':
    pasta, saida, *quais = sys.argv[1:]
    os.makedirs(saida, exist_ok=True)
    for id_ in quais or KITS:
        fazer(id_, pasta, saida)
