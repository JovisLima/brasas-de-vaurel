# Recorta as peças da arte de interface (fundo preto -> transparente).
# Uso: python3 tools/recortar_interface.py assets/interface/originais assets/interface
import sys, numpy as np
from PIL import Image, ImageDraw
SRC = sys.argv[1]; OUT = sys.argv[2]

def alfa(img):
    a = np.asarray(img.convert('RGB')).astype(np.float32)
    m = a.max(axis=2)
    # só o preto ligado à borda da imagem vira transparente (o miolo escuro dos painéis fica opaco)
    escuro = m < 20
    fundo = np.zeros_like(escuro)
    fundo[0, :] = escuro[0, :]; fundo[-1, :] = escuro[-1, :]; fundo[:, 0] = escuro[:, 0]; fundo[:, -1] = escuro[:, -1]
    while True:
        d = fundo.copy()
        d[1:, :] |= fundo[:-1, :]; d[:-1, :] |= fundo[1:, :]; d[:, 1:] |= fundo[:, :-1]; d[:, :-1] |= fundo[:, 1:]
        d &= escuro
        if (d == fundo).all():
            break
        fundo = d
    al = np.where(fundo, np.clip((m - 10.0) / 24.0, 0, 1), 1.0)
    rgba = np.dstack([a, al * 255]).astype(np.uint8)
    return Image.fromarray(rgba, 'RGBA')

def justo(im, caixa, margem=2):
    c = im.crop(caixa)
    al = np.asarray(c)[:, :, 3]
    ys, xs = np.where(al > 40)
    if len(xs) == 0:
        return c
    x0, x1, y0, y1 = max(xs.min()-margem, 0), min(xs.max()+margem+1, c.width), max(ys.min()-margem, 0), min(ys.max()+margem+1, c.height)
    return c.crop((x0, y0, x1, y1))

kit = alfa(Image.open(SRC + '/kit.png'))
pecas = {
    'botao_normal': (10, 10, 280, 105), 'botao_hover': (283, 10, 545, 105), 'botao_pressionado': (550, 10, 810, 105),
    'botao_peq_normal': (10, 110, 280, 195), 'botao_peq_hover': (283, 110, 545, 195), 'botao_peq_pressionado': (550, 110, 810, 195),
    'painel': (700, 305, 990, 815), 'painel_quadrado': (1130, 558, 1326, 770), 'painel_redondo': (1330, 565, 1530, 770),
    'rolagem_trilho': (1070, 295, 1125, 820), 'rolagem_puxador': (1010, 295, 1066, 820),
    'fechar_normal': (1210, 130, 1300, 225), 'fechar_hover': (1318, 130, 1410, 225), 'fechar_pressionado': (1428, 130, 1520, 225),
}
for nome, cx in pecas.items():
    justo(kit, cx).save(f'{OUT}/{nome}.png')

hud = alfa(Image.open(SRC + '/hud.png'))
for nome, cx in {'cartao': (40, 25, 495, 780), 'barra_vida': (530, 50, 1480, 265), 'barra_sino': (530, 268, 1480, 462), 'emblema_dia': (640, 470, 1000, 830)}.items():
    justo(hud, cx).save(f'{OUT}/{nome}.png')

# ícones: círculos de cobre em 3 fileiras (5, 5 e 6)
ico = alfa(Image.open(SRC + '/icones.png'))
nomes = [['madeira', 'pedra', 'brasa', 'sal', 'machado'], ['espada', 'escudo', 'armadura', 'sino', 'pocao'], ['peixe', 'carne', 'mapa', 'coracao', 'escama', 'fio']]
for fila, (y0, y1) in zip(nomes, [(0, 262), (268, 532), (540, 820)]):
    tira = ico.crop((0, y0, ico.width, y1))
    al = np.asarray(tira)[:, :, 3] > 60
    col = al.sum(axis=0) > 3
    # separa os círculos pelas colunas vazias
    trechos = []; dentro = False
    for x, v in enumerate(col):
        if v and not dentro: ini = x; dentro = True
        if not v and dentro:
            if x - ini > 60: trechos.append((ini, x))
            dentro = False
    if dentro: trechos.append((ini, len(col)))
    assert len(trechos) == len(fila), (fila, trechos)
    for nome, (a, b) in zip(fila, trechos):
        p = justo(tira, (a, 0, b, tira.height))
        lado = max(p.size)
        q = Image.new('RGBA', (lado, lado)); q.paste(p, ((lado - p.width)//2, (lado - p.height)//2))
        q.resize((128, 128), Image.LANCZOS).save(f'{OUT}/icones/{nome}.png')

# tela de conversa: a do Ivo e uma vazia (retrato e emblema tapados) para os outros NPCs
cv = alfa(Image.open(SRC + '/conversa_ivo.png'))
cv = cv.crop((5, 118, 1530, 702))
cv.save(f'{OUT}/conversa_ivo.png')
# vazia: pedra do quadro de fala por cima do retrato e do emblema da bigorna
pedra = cv.crop((560, 140, 1100, 470)).resize((480, 480))
masc = Image.new('L', (480, 480), 0); ImageDraw.Draw(masc).ellipse((4, 4, 476, 476), fill=255)
vazia = cv.copy()
vazia.paste(pedra, (270 - 240, 292 - 240), masc)
peq = cv.crop((600, 200, 660, 260))
m2 = Image.new('L', (60, 60), 0); ImageDraw.Draw(m2).ellipse((6, 6, 54, 54), fill=255)
vazia.paste(peq, (833 - 30, 83 - 30), m2)
sino = Image.open(f'{OUT}/icones/sino.png').resize((58, 58), Image.LANCZOS)  # ainda em 128 aqui
vazia.alpha_composite(sino, (833 - 29, 84 - 29))
vazia.save(f'{OUT}/conversa_vazia.png')
print('conversa', cv.size)

# tamanhos de uso na tela (o 9-slice da Godot desenha os cantos no tamanho do arquivo)
ALTURAS = {'botao_normal': 50, 'botao_hover': 50, 'botao_pressionado': 50,
           'botao_peq_normal': 40, 'botao_peq_hover': 40, 'botao_peq_pressionado': 40,
           'painel': 300, 'painel_quadrado': 124, 'painel_redondo': 96, 'rolagem_trilho': 160, 'rolagem_puxador': 160,
           'fechar_normal': 34, 'fechar_hover': 34, 'fechar_pressionado': 34,
           'barra_vida': 54, 'barra_sino': 50, 'emblema_dia': 56, 'cartao': 250}
for nome, alt in ALTURAS.items():
    im = Image.open(f'{OUT}/{nome}.png')
    im.resize((max(1, round(im.width * alt / im.height)), alt), Image.LANCZOS).save(f'{OUT}/{nome}.png')
for nome in ['madeira', 'pedra', 'brasa', 'sal', 'machado', 'espada', 'escudo', 'armadura', 'sino', 'pocao', 'peixe', 'carne', 'mapa', 'coracao', 'escama', 'fio']:
    Image.open(f'{OUT}/icones/{nome}.png').resize((64, 64), Image.LANCZOS).save(f'{OUT}/icones/{nome}.png')
