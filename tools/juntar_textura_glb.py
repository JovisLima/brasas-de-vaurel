# Junta dois .glb do mesmo modelo: esqueleto/animações de um (theirs) com as imagens repintadas do outro (ours),
# casando cada imagem pela base comum. Uso: python3 tools/juntar_textura_glb.py <pasta_ours> <pasta_theirs> <pasta_base com base_<nome>> <saida>
# junta: geometria/rig/animações do "theirs" (PR 105) + imagens repintadas do "ours" (PR 106)
import sys, os, struct, json, hashlib
def ler(f):
    d=open(f,'rb').read(); n=struct.unpack('<I',d[12:16])[0]; j=json.loads(d[20:20+n])
    o=20+n; ln=struct.unpack('<I',d[o:o+4])[0]; b=d[o+8:o+8+ln]; return j,b
def img_bytes(j,b):
    r=[]
    for im in j.get('images',[]):
        bv=j['bufferViews'][im['bufferView']]; o=bv.get('byteOffset',0); r.append(b[o:o+bv['byteLength']])
    return r
def escrever(f,j,b):
    js=json.dumps(j,separators=(',',':')).encode(); js+=b' '*((4-len(js)%4)%4)
    b+=b'\0'*((4-len(b)%4)%4)
    tot=12+8+len(js)+8+len(b)
    open(f,'wb').write(struct.pack('<III',0x46546C67,2,tot)+struct.pack('<II',len(js),0x4E4F534A)+js+struct.pack('<II',len(b),0x004E4942)+b)
ours,theirs,base,out=sys.argv[1:5]
for nome in sorted(os.listdir(theirs)):
    jo,bo=ler(os.path.join(ours,nome)); jt,bt=ler(os.path.join(theirs,nome)); jb,bb=ler(os.path.join(base,'base_'+nome)) if os.path.exists(os.path.join(base,'base_'+nome)) else (None,None)
    io_,it=img_bytes(jo,bo),img_bytes(jt,bt); ib=img_bytes(jb,bb) if jb else []
    h=lambda x:hashlib.md5(x).hexdigest()[:8]
    # cada imagem do theirs que é igual à da base troca pela repintada do ours (mesmo índice)
    trocar={}
    from PIL import Image
    import io as _io, numpy as np
    def mini(x):
        im=Image.open(_io.BytesIO(x)).convert('RGB'); return im.size, np.asarray(im.resize((32,32)),float)
    mb=[mini(x) for x in ib]
    for i,x in enumerate(it):
        if i<len(ib) and x==ib[i]:
            k=i
        else:
            st,at=mini(x); difs=[np.abs(at-a).mean() for (s2,a) in mb]
            k=int(np.argmin(difs)) if difs else -1
            if k>=0 and difs[k]>12: print('   sem par para', i, round(difs[k],1)); k=-1
        if k>=0 and k<len(io_) and io_[k]!=ib[k]:
            trocar[i]=(io_[k], jo['images'][k].get('mimeType','image/png'))
    print(nome,'imgs o/t/b',len(io_),len(it),len(ib),'troca',list(trocar), 't==b' , [i<len(ib) and it[i]==ib[i] for i in range(len(it))])
    # remonta o BIN do theirs com as imagens novas
    novo=bytearray(); views=jt['bufferViews']
    img_view={jt['images'][i]['bufferView']:i for i in range(len(jt.get('images',[])))}
    for vi,bv in enumerate(views):
        o=bv.get('byteOffset',0); dados=bt[o:o+bv['byteLength']]
        if vi in img_view and img_view[vi] in trocar:
            dados,mime=trocar[img_view[vi]]
            jt['images'][img_view[vi]]['mimeType']=mime
        while len(novo)%4: novo.append(0)
        bv['byteOffset']=len(novo); bv['byteLength']=len(dados); novo+=dados
    jt['buffers'][0]['byteLength']=len(novo)
    escrever(os.path.join(out,nome),jt,bytes(novo))
