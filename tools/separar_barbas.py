#!/usr/bin/env python3
# Kit de barbas do Meshy (6 peças numa grade 2x3, sem textura) -> barba_01..06.glb, maior medida = 1, centradas.
# Uso: python3 tools/separar_barbas.py kit.glb assets/modelos/tripo
import sys, numpy as np, trimesh
from trimesh.graph import connected_component_labels
src, pasta = sys.argv[1], sys.argv[2]
nomes=['barba_01','barba_02','barba_03','barba_04','barba_05','barba_06']
m = trimesh.load(src, force='mesh')
m.merge_vertices()
print('bounds', m.bounds)
lab = connected_component_labels(m.face_adjacency, node_count=len(m.faces))
c = m.triangles_center
lo, hi = m.bounds
grupos = {n: [] for n in nomes}
for l in np.unique(lab):
    idx = np.nonzero(lab == l)[0]
    cc = c[idx].mean(0)
    col = min(2, int((cc[0]-lo[0])/(hi[0]-lo[0])*3))
    row = 0 if cc[1] > (lo[1]+hi[1])/2 else 1
    grupos[nomes[row*3+col]].append(idx)
for n in nomes:
    idx = np.concatenate(grupos[n])
    p = m.submesh([idx], append=True)
    b = p.bounds; tam = (b[1]-b[0]).max()
    p.apply_translation(-(b[0]+b[1])/2)
    p.apply_scale(1.0/tam)
    p.visual = trimesh.visual.ColorVisuals(p, vertex_colors=None)
    mat = trimesh.visual.material.PBRMaterial(baseColorFactor=[205,196,182,255], metallicFactor=0.0, roughnessFactor=0.85)
    p.visual = trimesh.visual.TextureVisuals(material=mat)
    p.export(f'{pasta}/{n}.glb')
    # z: frente? lado com mais vértices "para fora"
    print(n, 'kit', round(tam,3), 'faces', len(p.faces), 'tam', np.round((b[1]-b[0])/tam,3), 'zmedio', round(float(p.vertices[:,2].mean()),3))
