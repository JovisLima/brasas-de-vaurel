# Recorta o sino da arte do usuário (argumento: arte-mapa/recortes/01_sino_brasa.png) em sino.png.
# Na arte, o poste de pedra cobre a borda esquerda do sino: ela é refeita espelhando a direita.
import sys
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

EIXO = 511  # meio do sino (cintas de cima: 322 a 699)
im = Image.open(sys.argv[1]).convert('RGB')
W, H = im.size
a = np.asarray(im).astype(np.float32)
esp = a[:, np.clip(2 * EIXO - np.arange(W), 0, W - 1)]
# luz: o lado esquerdo é a sombra fria do sino; aproxima o espelho da cor que a pintura tem ali
jan = (slice(400, 560), slice(335, 400))
esp = (esp - esp[jan].mean((0, 1))) * 0.9 + a[jan].mean((0, 1))
x = np.arange(W)[None, :]
esp *= np.clip(0.62 + (x - 225) / 300.0, 0.62, 1.0)[..., None]
# onde vale o espelho: da saia para baixo, à esquerda, com emenda macia
y = np.arange(H)[:, None]
borda = np.interp(np.arange(H), [430, 500, 560, 610, 720], [322, 330, 338, 350, 358])[:, None]
p = np.clip((borda + 28 - x) / 56.0, 0, 1) * np.clip((y - 425) / 50.0, 0, 1)
p = (p * p * (3 - 2 * p))[..., None]
im = Image.fromarray(np.clip(a * (1 - p) + esp * p, 0, 255).astype(np.uint8)).convert('RGBA')

DIR = [(612, 232), (640, 246), (672, 280), (690, 315), (698, 340), (699, 362), (700, 400), (706, 440), (716, 490), (728, 530),
       (735, 560), (751, 588), (775, 614), (792, 638), (786, 660), (765, 672), (720, 688), (670, 697), (600, 708), (540, 710)]
ALCA = [(410, 236), (425, 231), (474, 231), (476, 200), (474, 176), (466, 152), (462, 136), (470, 126), (484, 130), (500, 131), (545, 130),
        (556, 125), (570, 133), (579, 160), (579, 222)]
ESQ_CIMA = [(323, 345), (329, 318), (346, 285), (373, 254)]
esq = [(2 * EIXO - px, py) for px, py in DIR if py >= 362][::-1]
pol = ALCA + DIR + esq + ESQ_CIMA
m = Image.new('L', (W * 2, H * 2), 0)
ImageDraw.Draw(m).polygon([(px * 2, py * 2) for px, py in pol], fill=255)
m = m.filter(ImageFilter.GaussianBlur(5)).point(lambda v: max(0, min(255, int((v - 100) * 2.6)))).resize((W, H), Image.LANCZOS)
im.putalpha(m)
b = im.crop((211, 110, 811, 730))
b.resize((b.width * 2, b.height * 2), Image.LANCZOS).filter(ImageFilter.UnsharpMask(4, 120, 2)).save('sino.png')
