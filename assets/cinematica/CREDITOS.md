# Cinemática de abertura

- **Pinturas** (`*_fundo.webp`, `*_frente.webp`): geradas no Dreamina (Seedream 5.5) em 23/12/2026, na conta do dono do jogo, a partir da arte conceito da vila e de fotos dos modelos do próprio jogo. Os prompts e as pinturas inteiras ficam na pasta do projeto, em `arte-interface/cinematica/`. Recorte: `tools/cinematica/camadas.py`.
- **Os colossos** (`07_silencio_frente.webp`, `04a_carapacu_frente.webp`, `04b_tecelao_frente.webp` e `04c_arauto_frente.webp`): desde 30/12/2026 são os modelos do próprio jogo, fotografados em pose (`tests/posar_colosso.tscn`) e passados a pincel (`tools/cinematica/pintar_colosso.py`), sobre os mesmos fundos pintados.
- **Trilha** (`abertura.ogg`): montagem de músicas e sons CC0 que já estão no jogo (ver `assets/musica/CREDITOS.md` e `assets/sons/CREDITOS.md`) com sinos e estrondos sintetizados. Gerada por `tools/cinematica/trilha.py`.
