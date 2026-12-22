# Monta logo.png, icone.png, icone.ico e abertura.png: juntar.py <assets/marca> <conceito_vila.png>
import sys
from PIL import Image,ImageEnhance,ImageFilter
D=sys.argv[1]
Image.open('logo.png').resize((1000,800),Image.LANCZOS).save(D+'/logo.png')
i=Image.open('icone.png').convert('RGBA')
i.resize((512,512),Image.LANCZOS).save(D+'/icone.png')
fr=[]
for s in (256,128,64,48,32,24,16):
    q=i.resize((s,s),Image.LANCZOS)
    if s<=64: q=ImageEnhance.Contrast(ImageEnhance.Brightness(q).enhance(1.35)).enhance(1.1).filter(ImageFilter.UnsharpMask(1,60,1))
    fr.append(q)
fr[0].save(D+'/icone.ico',sizes=[f.size for f in fr],append_images=fr[1:])
# abertura: a arte da vila, escurecida embaixo, com o nome; a mesma imagem serve à Godot e à tela de carregamento
W,H=1920,1080
f=Image.open(sys.argv[2]).convert('RGB').resize((W,H),Image.LANCZOS)
g=Image.new('L',(1,H)); 
for y in range(H):
    t=max(0,min(1,(y/H-.40)/.42)); g.putpixel((0,y),int(238*(t*t*(3-2*t))))
f.paste((13,9,13),(0,0),g.resize((W,H)))
v=Image.new('L',(192,108),0)
px=v.load()
for y in range(108):
    for x in range(192):
        r=(((x-96)/96)**2*.7+((y-46)/62)**2*.35); px[x,y]=int(max(0,min(1,(r-.35)/.8))*150)
f.paste((13,9,13),(0,0),v.resize((W,H),Image.BICUBIC))
l=Image.open('letras.png').convert('RGBA'); l=l.resize((900,int(900*440/1400)),Image.LANCZOS)
f.paste(l,((W-900)//2,600),l)
f.save(D+'/abertura.png')
