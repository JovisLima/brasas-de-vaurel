# Separa os quatro kits de criaturas do usuário (dezembro) em um .glb por criatura, já no formato do jogo:
# frente para +Z, pés no chão, maior medida 1 e textura própria de 1024. Depois disso, o esqueleto e as
# animações saem de tools/blender/kit_criaturas.py.
#
#   python3 tools/separar_kits_criaturas.py <pasta com os 4 kits> <pasta de saída> [nomes...]
#
# Precisa de numpy, scipy, pillow, trimesh, networkx, pygltflib, bpy (pip) e do gltfpack (npx).
# Os nomes dos kits estão em ARQ; o corte é pela posição de cada peça na folha (nome6 e nomeb), então
# só serve para estes kits. Três deles são leves (as ilhas de UV são só rearrumadas); o de cinco milhões de
# triângulos é reduzido e a cor dele é assada numa UV nova (prep_denso).
import io, json, os, shutil, struct, subprocess, sys
import bpy
import numpy as np
import pygltflib
import trimesh
from PIL import Image

ARQ = {'col': 'fantasy creature collection.glb', 'set': 'fantasy creature set.glb',
       'flo': 'forest creatures.glb', 'big': 'fantasy creature 3d models.glb'}


def carregar(f):
    g=pygltflib.GLTF2().load(f); blob=g.binary_blob()
    def bv(i):
        b=g.bufferViews[i]; return blob[b.byteOffset or 0:(b.byteOffset or 0)+b.byteLength]
    def acc(i):
        a=g.accessors[i]; n={'SCALAR':1,'VEC2':2,'VEC3':3}[a.type]
        dt={5126:np.float32,5125:np.uint32,5123:np.uint16}[a.componentType]
        return np.frombuffer(bv(a.bufferView),dt,a.count*n,a.byteOffset or 0).reshape(-1,n)
    pr=g.meshes[0].primitives[0]
    im=lambda t: Image.open(io.BytesIO(bv(g.images[g.textures[t.index].source].bufferView))).convert('RGB')
    m=g.materials[pr.material or 0]
    return acc(pr.attributes.POSITION),acc(pr.attributes.NORMAL),acc(pr.attributes.TEXCOORD_0),acc(pr.indices).reshape(-1,3).astype(np.int64),im(m.pbrMetallicRoughness.baseColorTexture),im(m.normalTexture) if m.normalTexture else None
# caixa por centro (x,y) -> nome
G6={'col':['javali_gelo','ent_gelo','fungo_gelo','lobo_gelo','besouro_gelo','cervo_gelo'],
    'set':['javali_brasa','ent_brasa','vulcao','lobo_brasa','besouro_brasa','cervo_brasa'],
    'flo':['javali_musgo','ent_musgo','fungo_musgo','lobo_musgo','besouro_musgo','cervo_musgo']}
def nome6(n,c):
    col=0 if c[0]<(-0.1 if c[1]>.41 else -0.13) else (1 if c[0]<.21 else 2)
    return G6[n][(0 if c[1]>.415 else 3)+col]
def nomeb(c):
    if c[1]>.2: return ['caranguejo','peixe_homem','casco_coral','lagosta','brumeiro'][np.searchsorted([-.29,-.115,.1,.32],c[0])]
    return ['eremita','fiapo','tartaruga','corcel','draco'][np.searchsorted([-.325,-.16,.055,.26],c[0])]
def separar(kits):
    from trimesh.graph import connected_component_labels
    os.makedirs('raw',exist_ok=True)
    for n in ['col','set','flo','big']:
        P,N,UV,F,img,nm=carregar(os.path.join(kits, ARQ[n]))
        t=trimesh.Trimesh(P.copy(),F.copy(),process=False); t.merge_vertices(digits_vertex=5 if n=='big' else 4,merge_tex=True,merge_norm=True)
        lab=connected_component_labels(t.face_adjacency,node_count=len(F))
        u,inv,cnt=np.unique(lab,return_inverse=True,return_counts=True)
        nomes={}
        for i in range(len(u)):
            if cnt[i]<10: continue
            q=P[F[inv==i]].reshape(-1,3); c=(q.min(0)+q.max(0))/2
            k=nome6(n,c) if n!='big' else nomeb(c)
            nomes.setdefault(k,[]).append(i)
        img.save(f'raw/{n}_cor.png'); nm and nm.save(f'raw/{n}_nor.png')
        for k,l in nomes.items():
            f=F[np.isin(inv,l)]; us,ff=np.unique(f,return_inverse=True)
            np.savez(f'raw/{k}.npz',P=P[us],N=N[us],UV=UV[us],F=ff.reshape(-1,3),kit=n); print(k,len(f))
# voltas (graus) para a frente ficar em +Z e triângulos das peças do kit denso
YAW=dict(cervo_brasa=15.6,cervo_gelo=8,cervo_musgo=14,caranguejo=-39,casco_coral=42,corcel=46,draco=50,eremita=-56,brumeiro=29,
 javali_gelo=-90,javali_brasa=-90,javali_musgo=-90,lobo_brasa=-84,lobo_musgo=-93,lagosta=49,peixe_homem=28,tartaruga=42)
TRI=dict(draco=9500,corcel=9500,tartaruga=8500,eremita=4500,fiapo=3500,brumeiro=5000)
def glb(path,P,N,UV,F,imgs=()):
    b=bytearray(); bv=[]; 
    def add(d,t=None):
        while len(b)%4: b.append(0)
        bv.append({"buffer":0,"byteOffset":len(b),"byteLength":len(d),**({"target":t} if t else {})}); b.extend(d); return len(bv)-1
    a=[{"bufferView":add(P.astype('<f4').tobytes(),34962),"componentType":5126,"count":len(P),"type":"VEC3","min":P.min(0).tolist(),"max":P.max(0).tolist()},
       {"bufferView":add(N.astype('<f4').tobytes(),34962),"componentType":5126,"count":len(P),"type":"VEC3"},
       {"bufferView":add(UV.astype('<f4').tobytes(),34962),"componentType":5126,"count":len(P),"type":"VEC2"},
       {"bufferView":add(F.astype('<u4').tobytes(),34963),"componentType":5125,"count":F.size,"type":"SCALAR"}]
    j={"asset":{"version":"2.0"},"scene":0,"scenes":[{"nodes":[0]}],"nodes":[{"mesh":0,"name":"corpo"}],"meshes":[{"primitives":[{"attributes":{"POSITION":0,"NORMAL":1,"TEXCOORD_0":2},"indices":3,"material":0}]}],"accessors":a,"bufferViews":bv}
    m={"pbrMetallicRoughness":{"metallicFactor":0.0,"roughnessFactor":0.9}}
    if imgs:
        j["images"]=[];j["textures"]=[];j["samplers"]=[{"magFilter":9729,"minFilter":9987}]
        for i,im in enumerate(imgs):
            o=io.BytesIO(); im.save(o,'JPEG',quality=90 if i==0 else 88); j["images"].append({"bufferView":add(o.getvalue()),"mimeType":"image/jpeg"}); j["textures"].append({"source":i,"sampler":0})
        m["pbrMetallicRoughness"]["baseColorTexture"]={"index":0}
        if len(imgs)>1: m["normalTexture"]={"index":1}
    j["materials"]=[m]; j["buffers"]=[{"byteLength":len(b)}]
    J=json.dumps(j).encode(); J+=b' '*(-len(J)%4)
    while len(b)%4: b.append(0)
    open(path,'wb').write(struct.pack('<4sII',b'glTF',2,28+len(J)+len(b))+struct.pack('<I4s',len(J),b'JSON')+J+struct.pack('<I4s',len(b),b'BIN\0')+bytes(b))
def empacotar(P,F,UV,L):
    """UV novas com as ilhas da peça sozinhas na folha, sem girar (o relevo continua valendo)"""
    bpy.ops.wm.read_factory_settings(use_empty=True)
    me=bpy.data.meshes.new('m'); me.from_pydata(P.tolist(),[],F.tolist()); me.uv_layers.new(name='u')
    li=np.empty(len(me.loops),int); me.loops.foreach_get('vertex_index',li)
    me.uv_layers[0].data.foreach_set('uv',UV[li].astype('f4').ravel())
    o=bpy.data.objects.new('m',me); bpy.context.scene.collection.objects.link(o); bpy.context.view_layer.objects.active=o; o.select_set(True)
    bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT'); bpy.ops.uv.select_all(action='SELECT')
    bpy.ops.uv.pack_islands(rotate=False,scale=True,margin_method='FRACTION',margin=4/L,shape_method='AABB' if len(F)>12000 else 'CONCAVE')
    bpy.ops.object.mode_set(mode='OBJECT')
    out=np.empty(len(li)*2,'f4'); me.uv_layers[0].data.foreach_get('uv',out); out=out.reshape(-1,2)
    return li,out
def raster(uvn,uvv,imgs,L):
    """uvn/uvv: (T,3,2) novas e velhas (v de cima p/ baixo). Para cada texel, a UV velha."""
    M=np.full((L,L,2),np.nan,'f4')
    p=uvn*L-0.5
    for t in range(len(p)):
        a,b,c=p[t]; x0,y0=np.floor(p[t].min(0)).astype(int); x1,y1=np.ceil(p[t].max(0)).astype(int)
        x0,y0=max(x0,0),max(y0,0); x1,y1=min(x1,L-1),min(y1,L-1)
        d=(b[0]-a[0])*(c[1]-a[1])-(b[1]-a[1])*(c[0]-a[0])
        if abs(d)<1e-9 or x1<x0 or y1<y0: continue
        X,Y=np.meshgrid(np.arange(x0,x1+1),np.arange(y0,y1+1))
        u=((X-a[0])*(c[1]-a[1])-(Y-a[1])*(c[0]-a[0]))/d; v=((b[0]-a[0])*(Y-a[1])-(b[1]-a[1])*(X-a[0]))/d
        e=0.75/ max(1e-6,min(1e3,np.sqrt(abs(d)))); k=(u>=-e)&(v>=-e)&(u+v<=1+e)
        U=np.clip(u,0,1);V=np.clip(v,0,1); q=uvv[t,0]+U[...,None]*(uvv[t,1]-uvv[t,0])+V[...,None]*(uvv[t,2]-uvv[t,0])
        s=M[y0:y1+1,x0:x1+1]; s[k]=q[k]
    from scipy.ndimage import distance_transform_edt
    vazio=np.isnan(M[...,0]); _,ix=distance_transform_edt(vazio,return_indices=True); M=M[ix[0],ix[1]]
    r=[]
    for im in imgs:
        A=np.asarray(im).astype('f4'); h,w=A.shape[:2]; x=np.clip(M[...,0]*w-.5,0,w-1.001);y=np.clip(M[...,1]*h-.5,0,h-1.001)
        xi,yi=x.astype(int),y.astype(int); fx,fy=(x-xi)[...,None],(y-yi)[...,None]
        r.append(Image.fromarray(np.clip(A[yi,xi]*(1-fx)*(1-fy)+A[yi,xi+1]*fx*(1-fy)+A[yi+1,xi]*(1-fx)*fy+A[yi+1,xi+1]*fx*fy,0,255).astype('u1')))
    return r,1-vazio.mean()
def prep(k,L=1024):
    d=np.load(f'raw/{k}.npz'); P,N,UV,F,kit=d['P'],d['N'],d['UV'],d['F'],str(d['kit'])
    if len(F)>20000:
        r=TRI.get(k,7000)/len(F); glb(f'raw/{k}_a.glb',P,N,UV,F)
        for ag in (['-sa'],):
            subprocess.run(['npx','-y','gltfpack','-i',f'raw/{k}_a.glb','-o',f'raw/{k}_b.glb','-si',f'{r:.5f}','-noq','-kv','-kn','-km']+ag,check=True,capture_output=True)
            g=pygltflib.GLTF2().load(f'raw/{k}_b.glb'); n=sum(g.accessors[p.indices].count for m in g.meshes for p in m.primitives)//3
            if n<TRI.get(k,7000)*1.4: break
        P,N,UV,F=ler(f'raw/{k}_b.glb'); print(k,'reduzido',n,ag)
        os.remove(f'raw/{k}_a.glb')
    a=np.radians(YAW.get(k,0)); c,s=np.cos(a),np.sin(a); R=np.array([[c,0,s],[0,1,0],[-s,0,c]])
    P,N=P@R.T,N@R.T
    lo,hi=P.min(0),P.max(0); e=1/(hi-lo).max(); P=(P-[(lo[0]+hi[0])/2,lo[1],(lo[2]+hi[2])/2])*e
    v=UV.copy(); v[:,1]=1-v[:,1]  # Blender: v de baixo p/ cima
    li,nv=empacotar(P,F,v,L); nv[:,1]=1-nv[:,1]
    imgs=[Image.open(f'raw/{kit}_cor.png'),Image.open(f'raw/{kit}_nor.png')]
    im,uso=raster(nv.reshape(-1,3,2),UV[li].reshape(-1,3,2),imgs,L)
    ch=np.c_[li,np.round(nv*1e5).astype(int)]; _,i,inv=np.unique(ch,axis=0,return_index=True,return_inverse=True)
    os.makedirs('orig',exist_ok=True); glb(f'orig0/{k}.glb',P[li[i]],N[li[i]],nv[i],inv.reshape(-1,3),im)
    print(k,len(F),'uso %.2f'%uso,'alt %.3f'%P[:,1].max(),os.path.getsize(f'orig0/{k}.glb')//1024,'KB')
def ler(f):
    g=pygltflib.GLTF2().load(f); blob=g.binary_blob(); pr=g.meshes[0].primitives[0]
    def acc(i):
        a=g.accessors[i]; n={'SCALAR':1,'VEC2':2,'VEC3':3}[a.type]; dt={5126:np.float32,5125:np.uint32,5123:np.uint16}[a.componentType]
        b=g.bufferViews[a.bufferView]; st=b.byteStride or 0; o=(b.byteOffset or 0)+(a.byteOffset or 0); sz=np.dtype(dt).itemsize*n
        if st and st!=sz: return np.stack([np.frombuffer(blob,dt,n,o+q*st) for q in range(a.count)])
        return np.frombuffer(blob,dt,a.count*n,o).reshape(-1,n)
    return acc(pr.attributes.POSITION),acc(pr.attributes.NORMAL),acc(pr.attributes.TEXCOORD_0),acc(pr.indices).reshape(-1,3).astype(np.int64)
def prep_denso(k,L=1024):
    """Peça do kit de 5 milhões de triângulos: malha reduzida sem UV, UV nova e cor assada pelo ponto mais perto da original"""
    from scipy.spatial import cKDTree
    d=np.load(f'raw/{k}.npz'); P,N,UV,F,kit=d['P'],d['N'],d['UV'],d['F'],str(d['kit'])
    alvo=TRI.get(k,7000); glb(f'raw/{k}_a.glb',P,N,UV,F)
    subprocess.run(['npx','-y','gltfpack','-i',f'raw/{k}_a.glb','-o',f'raw/{k}_b.glb','-si',f'{alvo/len(F):.5f}','-noq','-kn','-km'],check=True,capture_output=True)
    os.remove(f'raw/{k}_a.glb')
    g=pygltflib.GLTF2().load(f'raw/{k}_b.glb'); p=g.meshes[0].primitives[0]; p.attributes.TEXCOORD_0=p.attributes.POSITION; g.save(f'raw/{k}_b.glb')
    p0,_,_,f0=ler(f'raw/{k}_b.glb')
    a=np.radians(YAW.get(k,0)); c,s=np.cos(a),np.sin(a); R=np.array([[c,0,s],[0,1,0],[-s,0,c]])
    p0=p0@R.T; lo,hi=p0.min(0),p0.max(0); e=1/(hi-lo).max(); m=np.array([(lo[0]+hi[0])/2,lo[1],(lo[2]+hi[2])/2]); p0=(p0-m)*e
    t=trimesh.Trimesh(p0,f0,process=False); t.merge_vertices(digits_vertex=5,merge_tex=True,merge_norm=True); t.update_faces(t.nondegenerate_faces()); p0,f0=np.array(t.vertices),np.array(t.faces)
    # amostras da original (2 por triangulo) com a cor da textura
    r=np.random.default_rng(1).random((2*len(F),2)); q=r.sum(1)>1; r[q]=1-r[q]; b=np.c_[1-r.sum(1),r]; id=np.tile(np.arange(len(F)),2)
    A=np.asarray(Image.open(f'raw/{kit}_cor.png')); sp=np.einsum('ij,ijk->ik',b,((P@R.T-m)*e)[F[id]]); su=np.einsum('ij,ijk->ik',b,UV[F[id]])
    sc=A[(np.clip(su[:,1],0,.9999)*A.shape[0]).astype(int),(np.clip(su[:,0],0,.9999)*A.shape[1]).astype(int)].astype('f4')
    arv=cKDTree(sp)
    bpy.ops.wm.read_factory_settings(use_empty=True)
    me=bpy.data.meshes.new('m'); me.from_pydata(p0.tolist(),[],f0.tolist()); me.uv_layers.new(name='u')
    o=bpy.data.objects.new('m',me); bpy.context.scene.collection.objects.link(o); bpy.context.view_layer.objects.active=o; o.select_set(True)
    bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT')
    bpy.ops.uv.smart_project(angle_limit=np.radians(70),margin_method='FRACTION',island_margin=3/L,area_weight=0.3); bpy.ops.object.mode_set(mode='OBJECT')
    li=np.empty(len(me.loops),int); me.loops.foreach_get('vertex_index',li); nv=np.empty(len(li)*2,'f4'); me.uv_layers[0].data.foreach_get('uv',nv); nv=nv.reshape(-1,2); nv[:,1]=1-nv[:,1]
    # posicao 3D de cada texel
    T=p0[f0]; xy,_=raster3(nv.reshape(-1,3,2),T,L); k3=~np.isnan(xy[...,0]); dd,ii=arv.query(xy[k3],k=4,workers=2); w=1/(dd+2e-4); w/=w.sum(1,keepdims=True)
    im=np.zeros((L,L,3),'f4'); im[k3]=(sc[ii]*w[...,None]).sum(1)
    from scipy.ndimage import distance_transform_edt
    _,ix=distance_transform_edt(~k3,return_indices=True); im=im[ix[0],ix[1]]
    nh=N@R.T; av=cKDTree(((P@R.T)-m)*e); _,iv=av.query(p0,k=12); n=nh[iv].sum(1); n/=np.maximum(np.linalg.norm(n,axis=1,keepdims=True),1e-9)
    ch=np.c_[li,np.round(nv*1e5).astype(int)]; _,i,inv=np.unique(ch,axis=0,return_index=True,return_inverse=True)
    glb(f'orig0/{k}.glb',p0[li[i]],n[li[i]],nv[i],inv.reshape(-1,3),[Image.fromarray(np.clip(im,0,255).astype('u1'))])
    print(k,len(f0),'uso %.2f'%k3.mean(),'alt %.3f'%p0[:,1].max(),os.path.getsize(f'orig0/{k}.glb')//1024,'KB')
def raster3(uvn,V3,L):
    M=np.full((L,L,3),np.nan,'f4'); p=uvn*L-0.5
    for t in range(len(p)):
        a,b,c=p[t]; x0,y0=np.maximum(np.floor(p[t].min(0)).astype(int),0); x1,y1=np.minimum(np.ceil(p[t].max(0)).astype(int),L-1)
        d=(b[0]-a[0])*(c[1]-a[1])-(b[1]-a[1])*(c[0]-a[0])
        if abs(d)<1e-9 or x1<x0 or y1<y0: continue
        X,Y=np.meshgrid(np.arange(x0,x1+1),np.arange(y0,y1+1))
        u=((X-a[0])*(c[1]-a[1])-(Y-a[1])*(c[0]-a[0]))/d; v=((b[0]-a[0])*(Y-a[1])-(b[1]-a[1])*(X-a[0]))/d
        e=min(.5,0.75/max(1e-6,np.sqrt(abs(d)))); k=(u>=-e)&(v>=-e)&(u+v<=1+e); U=np.clip(u,0,1);W=np.clip(v,0,1)
        q=V3[t,0]+U[...,None]*(V3[t,1]-V3[t,0])+W[...,None]*(V3[t,2]-V3[t,0]); s=M[y0:y1+1,x0:x1+1]; s[k]=q[k]
    return M,None
# as patas de cada peça nem sempre terminam na mesma altura: inclina o corpo até todas tocarem o chão
BIP=['ent_gelo','ent_brasa','ent_musgo','vulcao','fungo_gelo','fungo_musgo','peixe_homem']
SEM=['cervo_musgo','brumeiro','fiapo','lagosta','eremita','caranguejo']
def nivelar(k):
    P,N,UV,F=ler(f'orig0/{k}.glb'); P=P.copy()
    g=pygltflib.GLTF2().load(f'orig0/{k}.glb'); bl=g.binary_blob(); im=[Image.open(io.BytesIO(bl[(b:=g.bufferViews[i.bufferView]).byteOffset:b.byteOffset+b.byteLength])) for i in g.images]
    if k not in SEM:
        zq=0. if k!='draco' else .05
        U=P[(P[:,2]>-.3)] if k=='draco' else P
        q=[]
        if k in BIP: gr=[U[:,0]<-.04,U[:,0]>.04]
        else:
            zm=np.median(U[U[:,1]<.12][:,2]); gr=[(U[:,0]*sx>.02)&((U[:,2]-zm)*sz>0.02) for sx in(1,-1) for sz in(1,-1)]
        for m in gr:
            c=U[m]; c=c[c[:,1]<.45] ; q.append(c[np.argsort(c[:,1])[:3]].mean(0))
        q=np.array(q); 
        if k in BIP: a=(q[1,1]-q[0,1])/(q[1,0]-q[0,0]); b=0
        else: (a,b,_),*_=np.linalg.lstsq(np.c_[q[:,0],q[:,2],np.ones(len(q))],q[:,1],rcond=None)
        print(k,'inclina x %.3f z %.3f'%(a,b), q[:,1].round(3))
        P[:,1]-=a*P[:,0]+b*P[:,2]
    lo,hi=P.min(0),P.max(0); 
    if k=='draco': lo[1]=np.sort(P[P[:,2]>-.3][:,1])[5]
    e=1/(hi-lo).max(); P=(P-[(lo[0]+hi[0])/2,lo[1],(lo[2]+hi[2])/2])*e
    # recoloca o jpeg original sem recomprimir
    glb(f'orig/{k}.glb',P,N,UV,F,im); print(k,P.max(0).round(3))


if __name__=='__main__':
    kits, saida = os.path.abspath(sys.argv[1]), os.path.abspath(sys.argv[2])
    os.makedirs(os.path.join(saida, 'trabalho'), exist_ok=True)
    os.chdir(os.path.join(saida, 'trabalho'))
    for d in ('raw', 'orig0', 'orig'):
        os.makedirs(d, exist_ok=True)
    if not os.path.exists('raw/draco.npz'):
        separar(kits)
    todos = sorted(f[:-4] for f in os.listdir('raw') if f.endswith('.npz'))
    for k in sys.argv[3:] or todos:
        (prep_denso if str(np.load(f'raw/{k}.npz')['kit'])=='big' else prep)(k)
        nivelar(k)
        shutil.copy(f'orig/{k}.glb', os.path.join(saida, 'kit_%s.glb' % k.replace('ent_', 'ente_')))
