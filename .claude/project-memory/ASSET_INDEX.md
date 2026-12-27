# ASSET_INDEX (resumo — não refazer inventário completo)
_Base: main @ dff8108 (2026-12-20). Para conferir algo novo: `git diff --stat <base>.. -- assets/`._

## Texturas de VFX — `assets/efeitos/fx_<nome>.png`
Geradas pelo usuário numa IA de imagem, limpas (alfa pelo brilho). Tamanho em px (quadradas):
- 1024: `anel_choque`, `casco`, `circulo_cura`, `onda_sino`, `ondinhas`, `rachadura`, `rastro`; com o meio vazio, para áreas grandes não taparem o chão (`tools/gerar_circulos_fx.py`): `cura_borda`, `sino_borda`, `tear_chao`, `chuva_chao`; folhas 4×4: `chama_4x4`, `explosao_brasa_4x4`, `fumaca_4x4`, `impacto_4x4`, `jorro_agua_4x4`, `respingo_lodo_4x4`.
- 512: `corte_arco`, `feixe_luz`, `onda_sal`.
- 256: `bolha`, `brasa`, `brilho`, `cristal_sal`, `estrela`, `faisca`, `fio`, `floco_gelo`, `fumaca`, `gota`, `lodo`, `marca_pinca`, `tontura`.
- Feitas por código (`tools/gerar_texturas_energia.py`, método do guia de texturas do usuário: desenhar, achar as beiras, borrar, somar): `energia` (sem emenda; R nuvem, G fios, B raios; ler por `PortalVfx.energia()`, que cria os níveis de detalhe) e `centelha` (fagulha de quatro pontas).
- Originais e prompts (fora do repo, pasta do projeto): `arte-efeitos/originais/`, `arte-efeitos/prompts-efeitos.md`.
- **Faltam** para magia sombria: máscara de erosão/ruído, textura de distorção, flipbook de energia escura. Tons roxo/negro podem tingir `brilho`, `faisca`, `fumaca_4x4`, `impacto_4x4`, `anel_choque`, `rachadura`.

## Peças de VFX 3D (2026-12-26) — `assets/efeitos/malhas/*.res` e `assets/efeitos/vfx_*.png`
Malhas facetadas de ~1 m (espinho_0–3, cristal_0–2, lasca_0–2, caco_0–2, pedregulho, bloco, placa, tambor, chapa, sino, fuso, gota, garra, lajes): COLOR = quina, sorteio da face, altura, sorteio da peça. Texturas de cálculo, não de cor: `vfx_ruidos` (R riscos finos, G largos, B nuvem, A veios), `vfx_petalas` (recorte das pontas), `vfx_fenda` e `vfx_cratera` (R boca, G calor, B ramo). Use por `vfx_malhas.gd`.

## Modelos — `assets/modelos/`
- `personagens/` (Kenney + `animacoes/` + `peles/`), `monstros/` (Quaternius), `castelo/`, `natureza/`, `sobrevivencia/` (Kenney), `tripo/` (~376 arquivos: `ini_*` inimigos, `col_*` colossos, `vil_*` vila, `pele/` armaduras assadas, armas, etc.).
- `tripo/mar_*`: marcos dos biomas (6 gerados no Tripo, ~22–30 mil tris; `mar_rocha_arco` e `mar_rocha_basalto` dos kits do usuário). `tripo/nat_tronco_*`, `nat_toco_*`, `nat_arbusto_*`, `nat_rocha_kit_*`: peças dos kits do usuário usadas em `cantos.gd`.
- `tripo/arm_escudo_vigia.glb`, `arm_escudo_ambar.glb`, `arm_espada_vigia.glb`, `arm_espada_sal.glb`: escudos e espadas do Baluarte, separados do kit do Tripo enviado pelo usuário (`tools/separar_kit_baluarte.py`; originais em `arte-tripo/kit-baluarte`, na pasta do projeto). O de âmbar aparece com arma rara ou lendária na mão ou no cinto.
- `tripo/arm_{montante_caldeira,punhos_rocha,foice_nevoa,ancora_mare,presas_eco,arco_sentinela}.glb`: as seis armas elementais, dos dois kits do Tripo enviados pelo usuário (`tools/separar_kits_elementais.py`: uma peça por arma, reta, com cor e relevo; originais em `arte-tripo/`, na pasta do projeto). Ícones: `tools/icones_elementais.gd`.
- `personagens/golpes/bardo.glb` (harpa) e `escudo.glb` (guarda da Muralha Viva): clipes feitos pelo usuário e adaptados por `tools/blender/anim_usuario.py`; o clipe `rugido` em `acp_chefinho`, `ini_bruto_negro`, `ini_guardiao`, `fen_escoria` e `fen_besouro_raiz` também é dele (`tools/gesto_nos_brutos.py`). Os outros clipes dele estão em `animacoes-usuario/`, na pasta do projeto. Harpa: `tripo/arm_harpa_bardo.glb`.
- `tripo/arm_cajado_aprendiz.glb`, `arm_cajado_triade.glb`: cajados do Mago, separados do kit do Tripo enviado pelo usuário (`tools/separar_kit_cajados.py`; originais em `arte-tripo/kit-cajados`). A luz da ponta é do jogo (`vfx_mago.COROA`); os ícones `arma_cajado_*.png` são o próprio modelo fotografado (`tools/icones_cajados.gd`).
- `tripo/arm_cetro_brasa_negra.glb`: Cetro de Brasa Negra gerado por código (`tools/gerar_cetro.gd`, ~1,4 mil tris, 1 malha + paleta 128²); ícones `interface/icones/arma_cetro_brasa_negra.png` e `arte-interface/icones-armas/grande_arma_cetro_brasa_negra.png` saem do mesmo script.
- `tripo/lev_*.glb`: versão leve de pedras, ruínas e árvores do cenário (~1.200 a 3.000 triângulos, relevo e bordas na textura), feita de cada original por `tools/pedras_leves.py`; os originais ficam. Quem usa: `Modelos.LEVES`, `LEVES_DE_LONGE`.
- `bic_*.glb` (7 bichos pequenos: galinhas, cachorro, gato, corvo) gerados por `tools/gerar_bichos.py`; andar e bicar no shader `scripts/bicho_vila.gdshader`.
- Personagem do jogador: `.glb` do Meshy com clipes (ver COMBAT_SYSTEM.md).
- `tripo/roupas/`: roupa do jogador por corpo e armadura (`<corpo>__<id>.webp`, camada sobre o tom de pele), textura (`saia__<id>.webp`) e malha (`<corpo>__saia.res`; `__saia_cinto.res` nas armaduras) da barra da túnica. Pintura: `tools/pintar_roupas.py`; malha: `tests/assar_roupas.tscn`; uso: `scripts/roupas.gd`. Armadura nova precisa de um item em `ROUPAS` (sem ele, fica a roupa inicial por baixo).
- `tripo/adornos/`: barbas, bigodes e adornos por corpo (`<corpo>__<peça>.res` cheia para o lobby e o modo foto, `<corpo>__<peça>_leve.res` para a partida), com ossos, versões de longe e, na barba comprida, a forma "peito" que a dobra por cima do peitoral; segunda pele do rosto (`<corpo>__rosto.res`), cabeça que aperta o cabelo (`<corpo>__cabeca.res`), volume de cada cabelo (`<corpo>__volume_<cabelo>.res`), pinturas e cicatrizes (`rosto_NN.res`, `marca_NN.res`) e miniaturas do lobby (`mini/<sexo>_<peça>.res`). Gerado por `tools/gerar_adornos.py` + `tools/pintar_rosto.py` → `tests/assar_adornos.tscn` → `tests/miniaturas_adornos.tscn`. Cabelo novo ou mudado: `PARTES=volume`; armadura nova ou mudada: `PECAS=barba_02,barba_05`. Os `tripo/barba_*.glb` e `tripo/pele/*__barba_*.res` antigos estão sem uso.
- `capa/`: capa de tecido, feita por `python3 tools/blender/capa_tecido.py` (módulo bpy) a partir de `tripo/cos_capa.glb` e do Guarda do Sino (os originais ficam). `capa_molde.json` = pano aberto e vestido em cada corpo (m, f, guarda), `capa_gola.glb` = gola com o broche, `capa_pano_cor.jpg` e `capa_guarda_cor.jpg` = pinturas desenroladas, `capa_pano_rugas.png` = rugas miúdas, `guarda_sem_capa.glb` = o guarda com as costas fechadas.
- Nenhuma malha de VFX (anéis, cones, esferas estilizadas) ainda — Godot gera `QuadMesh`/`SphereMesh`/`ArrayMesh` por código (`Combate._arco`).

## Shaders e materiais
Ver lista em VFX_ARCHITECTURE.md. Materiais são criados por código (`Efeitos.material`); não há `.tres` de VFX. `assets/arte/arte_fosca.tres` = ajustes do estilo fosco.

## Áudio de combate
`assets/sons/` + `Fx.ARQUIVOS`/`Fx.CAMADAS` em `scripts/fx.gd` ("golpe", "acerto", "habilidade", "sino", "estrondo"...).
Sons das orbes pegas e dos portais: `assets/sons/orbe_*.ogg` e `portal_*.ogg` (ElevenLabs, mono, nivelados; o sininho da XP e os tinidos do cristal no mesmo dó).
Sons das magias das armas: `assets/sons/mg_*.ogg` (CC0, créditos em `assets/sons/CREDITOS.md`). Ligados por tipo de efeito em `HabArma.SONS` (`scripts/hab_arma.gd`); `HabArma.visual` chama `som(a)`, então toca no anfitrião e nos convidados. Efeito novo = nova linha em `SONS` + arquivo em `Fx.ARQUIVOS`.
Sons dos colossos: `<colosso>_{voz,furia,morte}*.ogg` e os de matéria (`eco_rocha`, `sentinela_laje`, `carapacu_gelo`, `tecelao_fio`, `arauto_martelo`, `mae_lodo_jorro`, `silencio_corte`...), mais `colosso_passo` e `colosso_vento` (ElevenLabs e síntese própria, 27/12/2026; uso comercial a confirmar antes de vender, `CREDITOS.md`).
Sons dos golpes e das classes: `el_*.ogg` (um por elemento), `carga.ogg` (tocado de trás para a frente) e `hab_*.ogg` (um por habilidade de classe), gerados no Mirelo; uso comercial a confirmar antes de vender (`CREDITOS.md`). Quem escolhe o som do golpe é `scripts/sons_golpes.gd`.
Harpa do Bardo: `harpa_{c,d,e}_{1,2}.ogg` (acordes de dó, ré e mi maior) e `harpa_{ataque,cura,defesa}.ogg`, síntese própria (`tools/gerar_sons_harpa.py`); sempre no tom, sem variação.
Elementos (duas versões de cada, ElevenLabs): `raio_cai`, `gelo_brota`, `fogo_brota`, `agua_onda`, `agua_jorro`, `terra_brota`, `sombra_brota`; servem para qualquer efeito novo do elemento (`Fx.play_em(nome, pos, volume, variação, tom)`).
