#!/usr/bin/env python3
# Acalma a cor do personagem do jogador: pele um pouco menos saturada e calça laranja puxada para o marrom.
# Lê peles/jog_base_<x>_pele<N>.jpg (saída de pele_jogador.py) e grava em peles/calmas/, sem tocar nas de origem.
# Uso: python3 tools/acalmar_peles.py assets/modelos/tripo/peles
import glob, os, sys
import numpy as np
from PIL import Image

pasta = sys.argv[1]
saida = os.path.join(pasta, 'calmas')
os.makedirs(saida, exist_ok=True)
for f in sorted(glob.glob(os.path.join(pasta, 'jog_base_*_pele*.jpg'))):
    a = np.asarray(Image.open(f).convert('RGB')).astype(np.float32) / 255.0
    mx, mn = a.max(2), a.min(2)
    sat = (mx - mn) / np.maximum(mx, 1e-4)
    lum = (a @ np.array([0.3, 0.59, 0.11], np.float32))[..., None]
    # calça: laranja bem saturado e nem escuro nem claro (a pele escura é menos saturada que isso)
    calca = (np.clip((sat - 0.76) / 0.08, 0, 1) * np.clip((mx - 0.42) / 0.12, 0, 1))[..., None]
    # menos vermelho e um pouco mais de verde: a luz quente e a correção de cor da tela somam vermelho
    pele = (lum + (a - lum) * 0.6) * (1 + np.array([-0.04, 0.05, 0.0], np.float32) * np.clip(sat / 0.3, 0, 1)[..., None])
    marrom = (lum + (a - lum) * 0.45) * np.array([0.95, 0.97, 0.98], np.float32)
    out = pele * (1 - calca) + marrom * calca
    if f.endswith('_pele1.jpg'):
        # na pele clara o verde a mais dava a cor da camisa (rosto e mãos de mármore): ela perde menos cor e fica mais escura
        retinta = np.asarray(Image.open(f.replace('_pele1', '_pele5')).convert('RGB')).astype(np.float32) / 255.0
        e_pele = np.clip(np.abs(a - retinta).sum(2) / 0.5, 0, 1)[..., None]  # só a pele muda de um tom para o outro
        out = out * (1 - e_pele) + (lum + (a - lum) * 0.8) * 0.94 * e_pele
    Image.fromarray((np.clip(out, 0, 1) * 255).round().astype(np.uint8)).save(os.path.join(saida, os.path.basename(f)), quality=90)
    print(os.path.basename(f), 'calça: %.0f%% dos texels' % (calca.mean() * 100))
