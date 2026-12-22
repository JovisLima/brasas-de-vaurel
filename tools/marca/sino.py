# Recorta o sino da arte do usuário (argumento: arte-mapa/recortes/01_sino_brasa.png) em sino.png.
import sys
from PIL import Image, ImageDraw, ImageFilter
im=Image.open(sys.argv[1]).convert('RGBA')
# contorno do sino, sem os postes nem a trave
P=[(420,233),(474,231),(476,200),(474,176),(466,152),(462,136),(470,126),(484,130),(500,131),(545,130),(556,125),(570,133),(579,160),(579,222),(612,232),(640,246),(672,280),(690,315),(698,340),(699,362),(700,400),(706,440),(716,490),(728,530),(742,562),(768,592),(788,618),(794,640),(786,660),(765,672),(720,688),(670,697),(600,712),(540,708),(470,706),(400,702),(330,692),(296,684),(286,668),(283,640),(281,606),(283,578),(296,545),(306,500),(314,450),(319,400),(322,370),(322,345),(328,318),(345,285),(372,254),(405,236)]
m=Image.new('L',(1044*2,1200*2),0)
ImageDraw.Draw(m).polygon([(x*2,y*2) for x,y in P],fill=255)
m=m.filter(ImageFilter.GaussianBlur(3)).point(lambda v:max(0,min(255,int((v-90)*2.2)))).resize((1044,1200),Image.LANCZOS)
im.putalpha(m)
b=im.crop((260,110,816,730)); b=b.resize((b.width*2,b.height*2),Image.LANCZOS).filter(ImageFilter.UnsharpMask(4,120,2))
b.save('sino.png')
