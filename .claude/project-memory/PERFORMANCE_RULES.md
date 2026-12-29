# PERFORMANCE_RULES — VFX
**Hardware de referência:** RX 580 8 GB · Xeon E5-2670 v3 · 8 GB RAM · meta 60 FPS (16,6 ms) em Média e Alta.
Nunca afirmar que a meta foi atingida sem medição real (`tests/desempenho.tscn`) nessa máquina ou declarar que a medição foi em outra.

## Orçamento por efeito (ponto de partida; ajustar com medição)
| Item | Limite |
|---|---|
| Partículas vivas por efeito | ≤ 64 (normal), ≤ 150 (suprema/chefe), soma na tela ≤ ~600 |
| Emissores por efeito | ≤ 4 (`CPUParticles3D`); considerar `GPUParticles3D` só acima de ~200 partículas |
| Quads transparentes grandes sobrepostos (overdraw) | ≤ 3 cobrindo > 25% da tela ao mesmo tempo |
| Luzes dinâmicas de VFX | ≤ 2 OmniLight simultâneas por efeito, `shadow_enabled = false`, vida ≤ 0,3 s (como `Fx.faiscas`) |
| Flipbook | 4×4 em 1024² (256 px/quadro); 512² para efeitos pequenos |
| Textura simples | 256² (partícula) a 1024² (anéis/decalques grandes) |
| Shader de VFX | `unshaded`; sem `SCREEN_TEXTURE`/refração em Baixa; ruído por textura, não por loop de FBM pesado |
| Duração | tudo com fim (`queue_free`); nada de efeito permanente esquecido |

## Boas práticas
- Reaproveitar material/textura em cache (`Efeitos.material`/`tex`), não criar `StandardMaterial3D` por partícula.
- Aditivo só no núcleo/flash; fumaça em mistura alfa com pouco alfa.
- Respeitar `Qualidade.atual()`: em "baixa" cortar partículas pela metade e tirar luz/distorção. GPUParticles e luzes pontuais já recebem `amount_ratio`, sombra e alcance da Qualidade ao entrar na cena (não sobrescrever `amount_ratio` depois do add_child).
- Tecido (`capa_viva.gd`): um despacho de cálculo por capa e por quadro, ~600 subpassos por segundo (300 na Baixa); no processador, 0,07 ms por capa (medido na nuvem, não na RX 580). Fora da tela ou a mais de 45 m da câmera não calcula.
- Coop: difundir só os parâmetros (tipo, posição, cor), nunca nós.
- Medir com `tests/desempenho.tscn` (ms/quadro, draw calls) antes/depois em efeitos médios e completos.

## Cena inteira (vila, mapa, ataques)
Medir com `tests/peso_vila.tscn` (reproduz a noite 8 dentro da muralha; o cabeçalho do script explica as variáveis): com tela dá desenhos, triângulos e quem são; sem tela (`--headless -d`) dá o tempo de script e física por função. A contagem de triângulos da sombra soma também o passe extra (`next_pass`), que a placa não desenha ali: na sombra, valem os desenhos e o censo. Na nuvem não há placa de vídeo: valem os triângulos, os desenhos e as proporções, não os ms da placa.
- **Quem anda no chão** usa `PassoRelevo.andar(main)` (`passo_relevo.gd`), não `move_and_slide()`: encostar no relevo custa ~0,3 ms por corpo a cada passo, e com 60 Enfumados o passo não cabe no quadro (a Godot repete até 8 passos por quadro e o FPS despenca). Voadores e encosta íngreme continuam na física.
- **Alcance da câmera** (`alcance_camera.gd`, chamado por `main._focar_vista`): `camera.far` é o chão mais fundo que aparece na tela, medido no relevo (35 a 80 m nos lugares medidos; o padrão da Godot, 4.000 m, desenhava os paredões escondidos debaixo da chapada e fazia cada pixel somar luzes que não o alcançam). Como a câmera do jogo só olha para baixo, tudo o que se vê está na frente desse chão. Câmera nova que olhe para longe liga `camera_cena` ou `camera_foto`, que soltam alcance e sombra no mesmo quadro. Mexeu no relevo, na câmera ou no zoom: `tests/alcance_camera.tscn`.
- **Sombra do sol e da lua**: uma passada só (`SHADOW_ORTHOGONAL`), com o alcance seguindo o meio da tela (`main._focar_vista` → `Iluminacao.focar_sombra`); em cena e modo foto, larga e em faixas (`Iluminacao.abrir_sombra`). Shader com janela, corte ou ruído pula a conta com `IN_SHADOW_PASS`.
- **Luz de fogo com sombra** (`Iluminacao.fogo(l, true)`): é refeita em seis vistas a cada quadro em que alguém anda por perto. Onde sempre há gente, `Iluminacao.so_quem_se_mexe` deixa nela só personagens (o Sino-Brasa usa).
- **Lanternas** (`lanternas.gd`): o mapa tem centenas, a placa calcula no máximo 7 luzes (5 na Média, 3 na Baixa), sem sombra, que vão para as mais perto do jogador. Lanterna nova: `Lanternas.marcar(pai, lugar)`, nunca uma `OmniLight3D` fixa por peça.
- **Fora da tela não anima**: `Vista.ve(no)` antes de mexer em ossos, material ou partícula. Chefes e colossos animam sempre.
- **Partículas de lugar fixo** entram no grupo `particulas_fixas` e o gerente (`particulas_fixas.gd`) cuida do `visible` delas; para apagar um fogo use `emitting`.
- **Malha**: `Modelos.leve(malha, n)` escolhe o nível de triângulos da importação (cada um tem a metade do anterior; quem passa até 1,25 vez do limite fica cheio). Ele apaga o retalho inteiro onde a malha vem em cacos (costura de textura em todo canto): pedra oca, estaca sem o crânio. Tabelas: `inimigo_tripo.TRIS`, `tripo.TRIS`/`TRIS_GENTE`, `lajes.TRIS_LONGE`. Chefes, colossos, praça do sino e portão ficam com a malha cheia; em conversa, bestiário e loja também (`Vista.em_previa`). Número novo só depois de comparar em foto com `tests/malhas_leves.tscn`.
- **Peça secundária repetida** (pedra, planta, ruína, peça de acampamento): versão `lev_<nome>.glb` ao lado do original, feita por `python3 tools/pedras_leves.py`: a forma em 250 a 2.000 triângulos e o resto na textura de normal, com as bordas pintadas (`fecha=` refaz a casca da pedra que vem em cacos; `folhas=` escolhe e cresce as folhas soltas de uma moita). `Modelos.multi` e `Tripo.objeto` com limite a usam sozinhos se a peça estiver em `Modelos.LEVES`, sem cortar de novo; com limite 0, `Tripo.objeto` põe a cheia. Modelo novo espalhado pelo mapa: comparar com a cheia em `tests/malhas_leves.tscn` antes de pôr um limite. Poucos vértices enganam conta feita ponto a ponto: `pedras.amostras` junta o meio das faces.
- **Troca de malha com a distância**: sem pulo e sem transparência, ponto a ponto no shader (`fosco_troca.gdshaderinc`: `troca` nas árvores e paredões, `ralo` na folhagem miúda), sempre além de 42 m da câmera. A do motor (`visibility_range_fade_mode`) pisca.
- Na Alta o LOD automático da Godot fica desligado (`"lod": 0.0` em `qualidade.gd`): o limite de triângulos vem dessas tabelas.
- HUD e placas dos lugares atualizam a 20 Hz (`main.HUD_CADA`): teste que lê o HUD espera uns quadros.
- Texturas dos modelos para build ou para teste com tela na nuvem: `python3 tools/texturas_do_build.py` e importar de novo (colossos ficam no tamanho cheio; construções em até 2048, 2,7 MB cada pintura).
