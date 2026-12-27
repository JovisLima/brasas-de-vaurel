# PROJECT_MAP — Vaurel: The Last Bell
_Base: main @ dff8108 (2026-12-20). Atualize só o trecho que mudar e registre no CHANGELOG.md._

## Motor
- **Godot 4.6** (detectado em `project.godot`: `config/features` = "4.6", "Forward Plus"). CI usa Godot 4.6.3 headless.
- GDScript. Sem C#, sem Unity. Não migrar.
- Cena principal: `res://scenes/main.tscn`. Autoloads: `Game` (dados/tabelas), `Fx` (som, partículas simples, tremor), `Save`, `Rede` (coop ENet), `Musica`.

## Pastas
| Pasta | O que tem |
|---|---|
| `scripts/` | Todo o código (~37 mil linhas, um arquivo por sistema) e a maioria dos `.gdshader`. `main.gd` (~5,9 mil linhas) monta o mundo — **não ler inteiro**, usar `grep`. |
| `shaders/` | 2 shaders pictóricos (forte do acampamento, calçamento). |
| `assets/efeitos/` | Texturas de VFX `fx_*.png` (ver ASSET_INDEX.md). |
| `assets/modelos/` | ~380 MB de `.glb` (Kenney, Quaternius, Tripo, Meshy). Não inventariar de novo; ver ASSET_INDEX.md. |
| `assets/sons/`, `assets/musica/` | Áudio CC0 ou gerado no ElevenLabs, ver CREDITOS.md (+ sons sintetizados em `scripts/fx.gd`). |
| `tests/` | Cenas de teste e de foto (`fotos_*.tscn`), `smoke_test.tscn` (CI), `desempenho.tscn`, `coop.sh`. |
| `tools/` | Scripts Python de importação/limpeza; `tools/blender/` (rig/anim de criaturas, roda dentro do Blender). |
| `docs/` | `arte_fosca.md` (estilo pictórico fosco). |

## Sistemas importantes (onde olhar)
- Combate e habilidades → COMBAT_SYSTEM.md.
- VFX → VFX_ARCHITECTURE.md.
- Estilo visual: "pictórico semi-realista fosco" (`scripts/fosco*.gdshader*`, `scripts/arte_fosca*.gd`, shader globals `fosco_*` em `project.godot`, `docs/arte_fosca.md`).
- Coop: anfitrião autoritativo. Dano/lógica só no anfitrião; convidados recebem visuais por `Rede.sinal.rpc(...)` (tratado em `scripts/comunicacao.gd`).
- Qualidade gráfica Alta/Média/Baixa: `scripts/qualidade.gd` (nível inicial pela placa; o nó `QualidadeVigia` ajusta sombra/alcance de luzes pontuais e `amount_ratio` de partículas que entram depois). Tela "Gráficos" (FPS, VSync, contador) em `main._open_graficos`. Luz/sol/lua: `scripts/iluminacao.gd`.
- Relatório de erros e contador de FPS: `scripts/diagnostico.gd` (filho do autoload Game; Logger da Godot → `user://relatorios/`, F8 salva relato com print). Teste: `tests/diagnostico_teste.tscn`.
- Clima que muda o mapa: `main.clima` (`scripts/clima_mapa.gd`) lê `main.tempo.atual`, leva neve/calor/molhado/queimado aos poucos (~40 s) e escreve as globais `clima_*`; todo shader de cenário recebe a neve, a fuligem e a água por `scripts/clima.gdshaderinc` (variáveis locais dele com prefixo `cl_`: nome igual a uniform do shader quebra o compilador). `main.clima.piso_em(pos)` diz o que há no chão (neve, gelo, poça, lama, queimado). Fogo: `main.incendios` (mato por semente+dia em todos os PCs; vila só no anfitrião, vai na foto lenta "clima"). Peixes: `main.peixes`. Teste: `tests/clima_teste.tscn`.
- Vila: raio da muralha em `main.MURO_RAIO` (nunca escrever o número), lugar de cada coisa em `planta_vila.gd` (no centro, dentro de `vila_arte.PRACA_RAIO`, somente o sino), bases de torre em `main.lugar_base_torre`, casas/bancas em `vila_arte.gd` (`LUGARES`, `BANCAS`; 7 m de cada lado do eixo dos portões ficam livres para os colossos), poço em `poco_vila.gd`. Se o raio mudar de novo, `ajuste_vila.gd` precisa converter as partidas salvas (campo `vila_raio`). Incêndio: `brigada.gd` (fases ao_poco, encher, ao_fogo, jogar; `AJUDA` = quanto cada balde apaga) com as poses `balde_*`, `encher`, `jogar` de `pose_oficio.gd`. Teste: `tests/vila_teste.tscn`.
- Ataque à vila: portão sem vida desaba inteiro, seja quem for que bateu (`muralha._derrubar`; `desabado`, `em_cima()`, `restaurar(fração)` no salvamento). De dia ninguém novo nasce para atacar, mas quem veio da noite continua até cair: `main.atacantes()`, `ataque_de_dia` e `vila_sob_ataque()` (vale no convidado). Monstro que nasce de dia precisa de `is_guard` ou `emboscada`, senão vai para os portões. Quem fica preso no caminho: `enemy._soltar_preso`. Testes: `tests/portao_colosso.tscn` (segundos) e `tests/ataque_vila.tscn` (mapa inteiro, ~2 min com `--fixed-fps 60`).
- NPCs da vila: `assets/modelos/tripo/npc_*.glb` já trazem os clipes (idle, walk, run, attack, falar, bracos...). `tripo.gd:_clipes_de_npc` usa sem converter; `vida_npc.gd` (SkeletonModifier3D) cuida de passo, gestos, olhar e conversa. Refazer: `tools/blender/npcs.py` (a linha PASSO vai para a tabela de `vida_npc.gd`); sem esqueleto: `npcs_esqueleto.py` antes. Conferir com `tests/video_npcs.tscn`.
- Mundo mais vivo: `moradores.gd` (rotina, ofícios com hora e lugar, fogueira) + `pose_oficio.gd` (poses por osso); `vila_viva.gd` (festa, medo, janelas, conserto do portão); `bichos_vila.gd` + `bicho_pequeno.gd` (galinhas, cachorro, gato, corvos, borboletas); `natureza_viva.gd` (globais de shader `vida_corpo_0..3` que os arbustos leem, anéis na água); `encontros.gd` (viajantes, Companhia do Lume, lobos). Tudo sai da semente + hora; o que precisa ser igual para todos fica em `Game.unlocks` (`festa:`, `conserto:`, `companhia:`, `viajante:`), que já é salvo e vai na rede. Teste: `tests/mundo_vivo.tscn`; fotos: `tests/fotos_mundo_vivo.tscn`.
- Vila na chuva (`main.fogos.chove()`): `fogos_vila.gd` (`main.fogos`) guarda cada chama da vila, apaga com a chuva e reacende depois: as altas por flecha dos vigias (`flecha_fogo.gd`, arco em `arco_vigia.gd`), as baixas por quem cuida delas. Chama nova na vila → `Fx.fogo` normal: entra sozinha se for da muralha, de uma construção ou de `vila_arte`; solta em `main`, pôr a meta `fogo_vila` no nó. Brasa pintada na textura do modelo esfria com `brasa_fria.gdshader` (material_overlay). `abrigo.gd` (`main.abrigo`): casa de cada um, porta que abre (`porta_vila.gdshader`), luz de dentro, loja atendida na porta. Torre apagada bate 60% e não queima; vigia molhado ataca mais devagar (`vigia.LENTO`). O anfitrião decide, o convidado recebe na foto lenta e pelo sinal `flecha_fogo`. Fotos: `tests/fotos_chuva_vila.tscn`.
- Quem anda pela vila (moradores, vendedores, vigias, caravana, bichos) passa por `multidao.gd` (`main.multidao`): obstáculos medidos na colisão, caminho em volta deles (`rota`) e distância entre corpos (`andar`). NPC novo que anda → `main.multidao.andar(...)`, nunca escrever `global_position` direto. Teste: `PARTE=dia|invasao|chuva` em `tests/multidao_teste.tscn` (conta encontrões e paredes atravessadas).
- Bichos de enfeite pelo mapa: `scripts/fauna_viva.gd` (tabelas `ESPECIES`, `MORADORES` por bioma, `NA_BEIRA`, `NO_MAR`, `NO_CEU`; só visual, sem rede). Uma MultiMesh por espécie, só a menos de 58 m do jogador; movimento em `viva.gdshader` (terra e aves), `viva_mar.gdshader` (desenha o que está debaixo d'água por cima do mar, que é quase opaco) e `vagalume.gdshader`. Modelos: 5 kits do Tripo, `assets/modelos/tripo/viva_*.glb`, uma malha por bicho e a textura dividida pelo kit; refazer com `tools/blender/fauna_viva.py` + `.json` (rumo de cada peça). Teste: `tests/fauna_viva.tscn`; fotos: `tests/fotos_fauna.tscn` (`PARTE=estudio` mostra todos em segundos, sem o mapa). Os peixes pequenos dos lagos continuam em `peixes.gd`.
- Relevo: efeito no chão deve seguir a altura do terreno (`Efeitos.chao` / `Efeitos.malha_chao`).
- Marcos e cantos: `scripts/marcos.gd` (tabela `MARCOS`: a construção grande de cada bioma; lugar pela semente, colisão da própria malha, baú em `main.chests`, descoberta a 34 m) e `scripts/cantos.gd` (tabela `RECEITAS`: conjuntos de peças por bioma, sem colisão; pinta a máscara `cantos` que `chao.gdshader` lê). Quem espalhar coisa grande pelo mapa consulta `main.marcos.pontos_ocupados()`. Fotos: `tests/fotos_biomas.tscn` com `PARTE=canto,marco,ponta`.
- Pedras: `scripts/pedras.gd` roda depois que o mapa está assentado. Modelo novo de pedra → conferir se o nome casa com `Modelos.PEDRAS` (MultiMesh) ou `PEDRAS_AVULSAS` (`Tripo.objeto`); forma vazada → `pedras.VAZADAS`. Quem troca o transform de uma pedra usa a lista `copias` do nó (sem tela a Godot não devolve o do MultiMesh). Teste: `tests/pedras_teste.tscn -- <semente>`; fotos: `tests/fotos_pedras.tscn`.
- Destaques: `scripts/destaques.gd` (`main.destaques`) marca o que se coleta ou aciona para abrir portais e locais. Item novo → uma linha em `montar()` com a função que diz o nível (0, FRACO, 1). Só visual, cada PC lê o estado que já vem da rede. `pedras.gd` tira as pedras de cima deles. Teste: `tests/destaques_teste.tscn -- <semente>`; fotos: `tests/fotos_destaques.tscn` (apagar `user://opcoes.cfg` antes: na Alta o lavapipe trava).
- Acampamentos: `scripts/acampamento_solido.gd` dá colisão às peças depois das pedras. Peça nova de acampamento → pôr o nome em `CERCAS` (caixa), `VAZADAS` (malha, com vão) ou `CHEIAS` (contorno). Só o jogador bate nelas. Teste: `tests/cercas_teste.tscn -- <semente>`.
- Andarilho raro (Ruína Andante): `scripts/ruina_andante.gd` (sorteio ao amanhecer, rota pelas estradas contornando a vila, presente e mascote pelo E; o convidado recebe na foto rápida, chave `ruina`). Visual em `inimigo_tripo.gd` (`ruina_andante`, `masc_ruina`, mesmo arquivo `and_ruina.glb`). Fotos: `tests/fotos_ruina.tscn`.
- Modelos do conector do Tripo: o `.glb` dele vem com meshopt, que a Godot não abre; exportar como `.obj` (zip) e passar por `tools/obj_tripo_para_glb.py`.
- Criaturas dos kits (`assets/modelos/tripo/kit_*.glb`): separar com `tools/separar_kits_criaturas.py`, esqueleto + clipes com `python3 tools/blender/kit_criaturas.py <entrada> <saída> [nomes]` (bpy; animação em `anim_fluida.py`: patas por IK presas ao chão, molas em rabo/orelhas). As linhas `PASSO` que ele imprime são a `"marcha"` (andar, correr) do tipo em `inimigo_tripo.TIPOS`; sem acertar esses números a pata patina. Conferir em vídeo: `tests/video_criaturas.tscn`; no mapa: `tests/fotos_kits.tscn`.
- Inimigos dos kits de dezembro (voador, serpente, planta, aranha e outros 12): `tools/separar_kit_inimigos.py <kits em obj> <saída>` (separa, vira para a frente, assa a textura) e depois `tools/blender/kit_inimigos.py <entrada> <saída> [nomes]`; a linha PASSO vira `marcha`.
- Criaturas antigas com esqueleto (fauna, comuns, chefes da Fenda, colossos): `python3 tools/blender/antigos.py assets/modelos/tripo <saída> [nomes]` refaz esqueleto e clipes a partir do próprio .glb do jogo; a linha `PASSO` vira `marcha` em `inimigo_tripo.TIPOS`. Os golpes dos colossos continuam em `anim_criaturas.py` (mesmo tempo, que o combate usa). Conferir com `tests/video_criaturas.tscn -- <tipos>`.
- Bandos soltos: `exploracao.BANDOS` / `BANDOS_PRAIA` (e `N_BANDOS_VAZIO` a mais nos trechos longe de tudo), área `bando:<terra>:<i>`; fazem ronda (`enemy.ronda`).
- Carregamento: `scripts/carregando.gd` só aparece quando `main` é a cena principal (nos testes é null). Etapa nova e demorada no `_ready` → `_carregou(fração, "texto")`.
- Menus: `scripts/movimento.gd` (`entrar`, `clarear`, `sair`; som em todo botão, sem ligar um a um). `menu.close()` vale na hora para o jogo, mas a tela leva 0,13 s para sumir: teste `is_open`, não `visible`.
- Classes (os "ofícios" do código): `Game.OFICIOS` diz o que cada uma faz; `scripts/classes.gd` diz quais vêm liberadas (`INICIAIS`) e o objetivo de cada bloqueada (`OBJETIVOS`, contados na conta por `Classes.somar`). Classe nova → linha em `Game.OFICIOS`, em `Classes` e a árvore em `progressao.gd`.
- Nível, árvore e classe são da partida, não da conta: `progressao.gd` (`abrir_partida(id)`, `retomar`, `travar_oficio`); o id da partida vem do anfitrião, então quem cai e volta retoma o que tinha. Da conta ficam o renome (soma do XP) e as classes liberadas. Nos testes: `ProgressaoScript.definir(oficio, xp, arvore)`.
- Primeiros minutos: `scripts/tutorial.gd` (aula dos controles, no Dia 1 depois da cinemática; o relógio espera) e `scripts/temporada_guiada.gd` (8 etapas; `ESTREIA` = dia em que Fenda, pedidos, clima, Caravana, resgates e eventos aparecem pela primeira vez na temporada guiada; etapa salva e enviada ao convidado). Seta do alvo: `marca_guia.gd`. HUD de novato: `hud.mostrar_aos_poucos`. Mensagens grandes entram em fila (`hud.show_message`, 3º argumento = passar na frente). Fotos: `tests/primeiros_minutos.tscn`.
- Item ganho: `scripts/ganhos.gd`; tipo novo de item → acrescentar em `main.observar_ganhos`.
- Idioma (Opções → "Idioma / Language"): português é o padrão; inglês via `scripts/idioma.gd` (Translation da Godot) + `assets/idiomas/en.po` (msgid = português). Texto novo: escrever em português e acrescentar a linha no `.po`; frases montadas com `%s`/`%d` casam sozinhas com o modelo. Teste: `tests/idioma.tscn` lista o que ficou em português.

## Testes
- CI: `.github/workflows/testes.yml` roda `tests/smoke_test.tscn` (+ teste coop) em todo PR.
- Fotos/visual: `tests/fotos_efeitos.tscn` (efeitos das armas), `tests/fotos_combate.tscn`, `tests/fotos_impacto.tscn`. Precisam de tela ou xvfb.
- Balanceamento: `tests/ensaio_bots.tscn -- --jogadores=N --dificuldade=<id> --semente=S --saida=x.json` (bots jogam a temporada inteira; ~20 min reais e ~4 GB cada) + `tools/relatorio_ensaio.py`. Achados em `docs/ensaio_balanceamento.md`.
- Desempenho: `tests/desempenho.tscn -- [saida.txt] [fotos/] [alta|media|baixa]` (ms/quadro, draw calls, triângulos).
- Godot não vem instalado no container; baixar o binário portátil é "instalar ferramenta" → pedir OK.

## Git
- Trabalho novo parte da `main` em branch própria e abre PR para a `main`. Merge liberado com os testes do GitHub passando (o hook confere; um por comando, `repos/<dono>/<repo>/pulls/<n>/merge`); force push só com OK do usuário.

## Integrações (estado real)
| Integração | Estado |
|---|---|
| GitHub | Disponível (`gh api` REST na nuvem; `git` local). |
| Blender | No PC do usuário (`C:\Users\Lima\Documents\blender-vaurel`), alcançado por Remote Control. `tools/blender/*.py` diz que roda "pelo console Python ou pelo addon MCP" — **Blender MCP não está configurado neste repositório**. |
| MCP do motor (Godot) | Nenhum. Testes via Godot headless/xvfb. |
| Gerador de imagens | Nenhum conectado. Provedor **configurável**: hoje o usuário gera fora (já usou Dreamina) e envia; agentes entregam prompts. Preencha aqui se um provedor for conectado: `provedor: —`, `como chamar: —`. |
| Meshy (3D por IA) | MCP do Meshy pode existir na sessão do Claude, mas consome créditos → só com pedido do usuário. |
