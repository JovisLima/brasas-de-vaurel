#!/usr/bin/env python3
## Gira um .glb do Tripo em volta de Y para a frente ficar em +Z (para modelos que vieram de lado, de frente para -X).
## Uso: python3 tools/girar_glb.py entrada.glb saida.glb
# gira os vértices (e normais) de um .glb em volta de Y: frente -X vira +Z  (x'=z, z'=-x)
import sys, numpy as np
from pygltflib import GLTF2
g=GLTF2().load(sys.argv[1]); blob=bytearray(g.binary_blob())
feitos=set()
for m in g.meshes:
    for p in m.primitives:
        for attr in ["POSITION","NORMAL"]:
            ai=getattr(p.attributes,attr)
            if ai is None or ai in feitos: continue
            feitos.add(ai); a=g.accessors[ai]; bv=g.bufferViews[a.bufferView]
            off=(bv.byteOffset or 0)+(a.byteOffset or 0); st=bv.byteStride or 12
            for i in range(a.count):
                o=off+i*st; x,y,z=np.frombuffer(blob,np.float32,3,o)
                blob[o:o+12]=np.array([z,y,-x],np.float32).tobytes()
            if attr=="POSITION":
                mn,mx=a.min,a.max
                a.min=[mn[2],mn[1],-mx[0]]; a.max=[mx[2],mx[1],-mn[0]]
g.set_binary_blob(bytes(blob)); g.save(sys.argv[2])
