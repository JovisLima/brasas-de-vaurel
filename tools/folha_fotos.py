# Junta as fotos de uma pasta numa folha só (tests/palco_colossos.tscn): uma linha por golpe, na ordem do tempo.
#   python3 tools/folha_fotos.py <pasta> [saida.jpg] [largura de cada foto]
import collections
import glob
import os
import sys

from PIL import Image, ImageDraw

pasta = sys.argv[1]
saida = sys.argv[2] if len(sys.argv) > 2 else os.path.join(pasta, "folha.jpg")
larg = int(sys.argv[3]) if len(sys.argv) > 3 else 480
linhas = collections.OrderedDict()
for f in sorted(glob.glob(os.path.join(pasta, "*.jpg"))):
    nome = os.path.basename(f)[:-4]
    if nome.startswith(("folha", "f_")):
        continue
    linhas.setdefault(nome.rsplit("_", 1)[0] if nome[-1].isdigit() else nome, []).append(f)
if not linhas:
    sys.exit("sem fotos em " + pasta)
with Image.open(next(iter(linhas.values()))[0]) as im:
    alt = round(larg * im.height / im.width)
folha = Image.new("RGB", (larg * max(map(len, linhas.values())), alt * len(linhas)), (12, 12, 14))
d = ImageDraw.Draw(folha)
for j, (nome, fs) in enumerate(linhas.items()):
    for i, f in enumerate(fs):
        with Image.open(f) as im:
            folha.paste(im.resize((larg, alt), Image.LANCZOS), (i * larg, j * alt))
        d.text((i * larg + 8, j * alt + 6), os.path.basename(f)[:-4], fill=(255, 235, 200), stroke_width=2, stroke_fill=(0, 0, 0))
folha.save(saida, quality=88)
print(saida, folha.size)
