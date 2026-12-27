# COMBAT_SYSTEM
_Base: main @ dff8108 (2026-12-20). Arquivos grandes: use `grep -n` + leitura por trecho._

## Fluxo do golpe do jogador (`scripts/player.gd`)
1. **Controles** (`game.gd`, remapeáveis): botão direito = combo (segurar repete), botão esquerdo = ataque pesado (segurar carrega), E e R = habilidades da classe, Q e C = Especial e Suprema da arma lendária, Tab = troca de arma, F = interagir. Os dois botões passam por `player._passo_dos_golpes`; `golpear(forte, carregado, segurado)` escolhe o golpe em `combos.gd`, toca o corpo e espera `tempo_do_acerto`.
2. `_attack(forte, so_dano, nome)`: dano, alcance e forma (arco, linha ou círculo) do golpe `nome` em `Combos.GOLPES`, conferidos por `Combos.acerta`. No convidado manda `Rede.acao.rpc_id(1, "atacar", ...)` com o nome do golpe e só faz o visual.
3. Dano em inimigo: `enemy.gd: take_hit(amount, from, el = "")` (`el` = elemento do golpe, ver "Elementos") → `reagir(...)`, `_die()` → `Combate.cadaver`. Colosso: `boss.gd`. Inimigos do Tripo: `inimigo_tripo.gd` (`morrer()`).
4. Dano em jogador: `player.gd: take_damage(amount, from)`. Estruturas/NPC/sino também têm `take_damage`.

## Armas e habilidades
- Tabela: `Game.WEAPONS` (`scripts/game.gd` ~l.146): `dano`, `alcance`, `recarga`, `cor`, `habilidade` (texto da passiva), `especial`/`suprema` (as 10 lendárias).
- Execução: `scripts/hab_arma.gd: usar(p, forte)` → efeitos de jogo (`_area_dano`, `aliados`, `fonte`) e `visual(main, [...], difundir)`.
- Especial = tecla Q (recarga); Suprema = C (enche com `Game.SUPREMA_GOLPES`). Recarga e fúria são de cada arma.
- Duas armas: `weapon_id` na mão e `arma_b` no cinto (com `arma_b_cd` e `furia_b`); `player.trocar_arma()` (Tab) troca as duas com o gesto de guardar e sacar, `player.equipar(id)` põe na mão e manda a antiga para o cinto. As duas vão no salvamento e na rede.
- Status em inimigo: `lentidao`, `burn`, `stun`, `mark` (enemy.gd). Combos entre ofícios: `combo_para`, `_aplicar_combo`.
- Comuns por bioma: `enemy.LOCAIS_DA_TERRA` + `do_bioma()` trocam os comuns nos acampamentos e na Fenda de cada terra; regiões e ruínas têm lista própria (`main.AREAS/NINHOS`, `ruinas.RUINAS`). `KINDS[k]["lento"]` = lentidão no jogador ao acertar; `"cuspe"` = cor da bola (atira de longe). Visual: `inimigo_tripo.VARIANTES` (modelo de outro tipo + `tinta`/`cor_brilho` no shader).

## Elementos (`scripts/elementos.gd`, só tabelas e contas)
- Seis: fogo, gelo, agua, raio, terra, sombra. `DADOS[el]["forte"]` = quem ele vence; ×`FORTE` (1,4) no alvo fraco, ×`FRACO` (0,75) em quem resiste (quem o vence, ou o mesmo elemento). Média geral ×1,0.
- Quem tem: toda arma (`Game.WEAPONS[id]["elemento"]`), monstros da terra (`DOS_INIMIGOS`; Enfumados não têm) e colossos (`DOS_COLOSSOS`). Torre e Sino batem com "fogo". A arma na mão dá o elemento a tudo o que o jogador causa: habilidade com elemento próprio passa `el` no `take_hit`. Dano exato, sem elemento: `take_hit(x, p, "neutro")` (testes).
- Variante do colosso: o tempo do dia escolhe (`Elementos.variante(kind, main.tempo)`: chuva = água, trovoada = raio, nevasca = gelo, chuva de cinzas = fogo, neblina = sombra, vendaval de poeira = terra; tempo limpo = o de sempre; O Silêncio não muda). `boss.variante` troca o `elemento` e o nome ("Carapaçu de Água").
- Efeitos: passar sempre `boss.kind_fx()` ("carapacu:fogo") no lugar de `kind` para VfxColossos e impactos; `VfxColossos.paleta()` entende os dois. Para olhar só o colosso: `kind.get_slice(":", 0)`.
- Tela: selo do elemento na barra de vida do inimigo e no espaço da arma, número de dano na cor ("Eficaz!"/"Resistiu"), "Fraco contra" na barra do colosso, inventário e bestiário. Teste: `tests/elementos_teste.tscn`; fotos: `tests/fotos_elementos.tscn`.

### Colossos elementais: ataques, pele e efeitos do elemento
- Ataques: `scripts/golpes_elementais.gd` (`boss.elementais`, só no anfitrião e só com `variante`). Três por elemento em `KIT`; o terceiro entra na fúria. Substituem o arremesso e a pancada grande (golpes com `troca` no kit, por `boss.luta.troca_elemental`; em quem ainda não tem kit, `_atirar_longe` e "area"); os outros golpes continuam. O corpo faz o gesto com um golpe do kit (`_do_kit`) e volta a andar no quadro `solta` dele: colosso que ganhar kit precisa de uma linha em `CORPO` (falta a Mãe-Lodo, que usa os clipes de antes). Cada ataque é uma função `_<nome>(alvo, furia)` que marca (`_ver`), agenda (`_depois`) e fere (`_na_hora`, `_frente`, `_zona`, `_ondas`, `_soltos`); devolve quanto dura, e nesse tempo ele não bate de perto. Dano de cada pedaço em `DANO` (fração do dano do colosso); dois golpes em menos de `RESPIRO` s valem pelo maior.
- **A mesma medida desenha e fere**: o que vai em `_ver(pos, [nome, medidas...])` chega a todas as máquinas por `impactos.efeito("elemento", ...)` → `VfxElementos.mostrar`. Mudou um raio ou um tempo aqui, muda lá sozinho. Empurrão da maré e do redemoinho: `GolpesElementais.empurrar`, em cada máquina, no próprio jogador (`player.empurrao`).
- Efeitos por acúmulo: `scripts/estados_elementais.gd`. No inimigo (`enemy.estados`, criado no primeiro golpe com elemento): queima, congela, encharca, eletrocuta, abala, enfraquece; comum enche rápido, colosso devagar e com efeito mais leve. No jogador (`player.males`, viaja em `foto_efeitos` índice 14): só vem dos golpes elementais (`ferir_jogador`), rolar apaga o fogo e os trajes de clima seguram frio e calor. `"neutro"` não acumula. O fogo comum da arma, da torre e do Sino é outro: `enemy.burn(segundos, quem)`, 3 de vida por segundo.
- Atordoar ou tirar o colosso do mundo no meio de um ataque elemental chama `elementais.interromper()`: o que ainda não caiu não cai mais.
- Equilíbrio: `tests/colosso_golpes.tscn -- 150 carapacu carapacu+fogo` mede o dano por segundo em quem luta grudado (Carapaçu 22, variantes 20 a 21; Eco 15, 17 a 18; Tecelão 15 a 19, 15 a 18; Arauto 21 a 23, 21 a 25; Sentinela 17, 19). Com 50 s a conta balança uns 3 pontos. Regras: `tests/elementos_teste.tscn`. Luta solta no mapa, com fúria, quedas e morte no meio do ataque: `tests/luta_elemental.tscn`. Coop: um trecho em `coop_host.gd`/`coop_cliente.gd`.

## Armas com arquivo próprio (as seis elementais)
- Uma por elemento, cada uma de um tipo que as outras não têm. Raras, na forja nível 2: `montante_caldeira` (fogo), `punhos_rocha` (terra), `foice_nevoa` (sombra). Lendárias: `ancora_mare` (água, o Ivo faz), `presas_eco` (raio, relíquia do Eco) e `arco_sentinela` (gelo, relíquia da Sentinela).
- **Regras e números** (passivas, Especiais, Supremas, medidas da mira): `scripts/armas_elementais.gd`, só no anfitrião. `antes` mexe no dano em cada alvo, `depois` é a passiva do golpe inteiro, `usar` são as habilidades, `levar` anda com o próprio jogador (Passo do Eco: cada um anda no seu computador; o corte não passa de onde o corpo parou, `_ate_onde_foi`). Habilidade que espera ou corre pelo mapa usa `_espera` e `_varrer`, que aguentam o jogador ou o alvo sumirem no meio.
- **O que a arma parece** fica inteiro em `scripts/armas/<id>.gd` (o que o arquivo tem está no topo de `fichas.gd`): cor e recorte do corte, movimentos do corpo, efeito de cada golpe e um `_<tipo>(e)` para cada `HabArma.visual` dela.
- **Arma nova desse jeito**: id em `Fichas.IDS` + o arquivo; ficha em `Game.WEAPONS`; `Combos.ARMAS`, `GOLPES` e `LENDARIAS`; medida e lugar na mão e nas costas em `equipamento.gd`; tipo em `Corpo.TIPO_ARMA`; `SonsGolpes`; tipos dos efeitos em `VfxHabilidades` e `HabArma.SONS`; ícone (`tools/icones_elementais.gd`); textos no `en.po`.
- **Arma de tiro** (golpe com `"forma": "tiro"`, `scripts/tiro.gd`): `const ATIRA := true` e `saida`, `voo`, `chegou`, `fim` no arquivo dela trocam o projétil padrão. `alcance` na ficha é o do golpe comum; o golpe soma ou tira do dele. No arco, corda, puxada e flechas na mão são de `scripts/arco_jogador.gd`.
- Teste: `tests/armas_elementais_teste.tscn` (~1 min); o `smoke_test` chama o mesmo `conferir`. Fotos: `tests/palco_golpes.tscn -- <pasta> ancora_mare:todos,habilidades`.

## Baluarte (espada e escudo)
- Regras em `scripts/baluarte.gd` (um por jogador, em `player.baluarte`): aparar (`player.take_damage`), Investida de Escudo (E) e Muralha Viva (R), Contragolpe, Dança de Aço e Sede de Luta. Dano, tontura e provocação só no anfitrião; o convidado anda a própria investida e recebe o resto por `foto()`/`aplicar()`.
- Escudo: `scripts/escudo.gd` veste (no braço com arma de uma mão, nas costas com arma de duas; mesma função no jogador e na prévia) e `scripts/braco_escudo.gd` (último SkeletonModifier3D) leva o braço esquerdo à pose. Quem manda na guarda é `corpo.guarda` ("", "investida", "muralha"). Golpe novo que use o braço do escudo entra em `BracoEscudo.LIVRES`. `player.tem_escudo()` = escudo no braço agora.
- Armas: `espada_vigia` (a inicial, dada por `main.arma_da_classe`) e `espada_sal`. Os dois escudos e onde cada um aparece: `scripts/escudo.gd`; para onde o braço leva o escudo em cada momento, inclusive nas duas habilidades: `scripts/braco_escudo.gd` (`POSES`, `NAS_HABILIDADES`). Visual: `scripts/vfx_baluarte.gd` (tipos `aparo`, `investida`, `escudada`, `muralha_viva` e `pancada_escudo` de `HabArma.visual`).
- Muralha Viva: parado, o corpo inteiro vem do clipe `escudo_firme` (camada_golpes.gd, `PARADO_MURALHA`); andando, `BracoEscudo.TRONCO` põe o ombro na frente.
- Teste: `tests/classes_teste.tscn`; fotos: `tests/fotos_baluarte.tscn -- <pasta> [m|f] [guarda|efeitos]`.

## Bardo (harpa, acordes e Harmonias)
- Regras e números em `scripts/bardo.gd` (um por jogador, em `player.bardo`; qualquer classe recebe os bônus): C no botão do meio, ou no B do controle (ação `acorde`), D junto de R (`skill2`, Refrão), E junto de E (`skill`, Canção). Com a habilidade grande em recarga, a tecla toca só o acorde. `somar(letra)` monta a sequência e `HARMONIAS` diz as três: C C E ataque, C C D cura, C D E defesa.
- Quem decide dano, cura e bônus é o anfitrião; o convidado manda `acorde` [letra, direção], conta a própria sequência para a tela e recebe os bônus em `foto_efeitos` índice 15. O botão do meio é também a marca no mapa: com o Bardo ele só toca, e a marca fica no N. C C E depressa: o C que espera a recarga sai antes da habilidade apertada depois dele (`_depois_hab`). Acorde que o anfitrião recusa por recarga ainda conta na sequência, para os dois lados não divergirem.
- Harpa: `scripts/camada_harpa.gd` (`corpo.harpa`, SkeletonModifier3D antes do suaviza_corpo.gd). Nas costas; ao tocar vai para a mão, a arma cruza as costas e volta sozinha depois de `FICA` s ou na hora em que ele ataca. `corpo.feito(nome)` dá os tempos do gesto, venha ele da harpa ou da coreografia.
- Testes: `tests/bardo_teste.tscn` (sozinho) e `tests/bardo_coop.sh` (dois jogos ligados).

## Rugido dos chefes humanoides
- `enemy._desafiar`: no primeiro jogador que vê, ou que acerta de longe, a mais de `DESAFIO_PERTO` m, planta os pés e ruge (clipe `rugido`), uma vez só; a tontura corta. No convidado chega como `chefe_ruge` (impactos.gd) e, se a primeira foto do chefe ainda não chegou, espera por ela (`main.rugidos_rede`). Quem não tem o clipe só grunhe. Chefe novo com o esqueleto de 18 ossos: `tools/gesto_nos_brutos.py <clipe.glb> rugido <modelo.glb>`.

## Armas de tiro (`scripts/tiro.gd`)
- Golpe com `"forma": "tiro"` em `combos.gd` não fere em arco: solta um projétil. Os números (velocidade, raio, quantos, quantos atravessa, estouro, empurrão) e o que falta (`PADRAO_TIRO`) estão no topo de `tiro.gd`; quem muda isso por classe ou árvore é `player.dados_do_tiro`. O corpo toca o golpe como qualquer outro e, na hora do acerto, `player._attack` chama `Tiro.soltar`.
- Cada computador voa o seu, com os mesmos números: no anfitrião ele fere (`player._acertar`, o mesmo caminho do corpo a corpo, com passiva, crítico e Suprema), no convidado é só desenho e sai na hora do clique. Os outros recebem um `HabArma.visual` do tipo `"tiro"` por golpe.
- O projétil acha o alvo pelo trecho andado no quadro, só no andar de onde saiu (`Tiro.feriveis`, `Util.no_andar`: a Fenda e as Arenas ficam embaixo do mapa), segue a altura do relevo e não bate em parede. Poder que voa mas não é golpe da arma passa `"ao_acertar"` e `"ao_estourar"` (a Bola de Fogo do Mago). De perto (2,4 m) a arma de tiro também colhe árvore e pedra.
- Arma de tiro nova (arco, por exemplo): linha em `Combos.ARMAS` + golpes com `"forma": "tiro"` + movimentos + desenho em `vfx_tiro.gd` se não for o dardo do elemento.
- `op["arma"]` diz de que arma saiu: se o jogador trocou de arma com o projétil no ar, vale o elemento da que atirou, sem passiva nem Suprema da nova.
- Os projéteis de um golpe dividem `leva`: o segundo acerto não enche a Suprema outra vez (`op["segue"]`), e o que chega junto (90 ms) não repete tremor nem som (`op["quieto"]`).
- Mira (`player._mirar`): com arma de tiro, o clique aponta sempre para o cursor, e a ajuda do controle prefere quem está na linha a quem está mais perto.

## Mago (cajado e três elementos)
- Regras em `scripts/mago.gd` (um por jogador, em `player.mago`). E, Roda dos Elementos: um poder por vez, Bola de Fogo, Fileira de Gelo e Relâmpago em Cadeia; `proximo` diz de quem é a vez e viaja em `foto_efeitos` índice 16 e no tipo `mago_vez`. R, Conjunção (3º nó do Domínio): os três no mesmo círculo, em `R_TEMPOS`. O elemento dos dardos é o do próximo poder (`player.elemento_da_mao`).
- Dano só no anfitrião; o convidado vira a própria Roda e solta o desenho da Bola na hora. `Estados.por` põe o efeito do elemento sem encher medida; a passiva da classe enche 1,5× (`player.forca_elemental`). Gelo e chão em chamas não empurram (`ferir(..., empurra)`); o raio do fim da Conjunção joga do meio para fora.
- Sem cajado nem cetro os poderes saem com `SEM_CAJADO`. Com o Cetro de Brasa Negra o Mago atira com os golpes do Cajado da Tríade (`player.arma_dos_golpes`), e Q e C seguem os do cetro.
- Armas: `cajado_aprendiz` (a inicial) e `cajado_triade` (rara). Mira de lugar: forma `"alvo"` de `mira_disparo.gd`; mira do raio: `"leque"` com `"saltos"` e `"pulo"`.
- Testes: `tests/mago_teste.tscn` (regras), `tests/mago_coop.sh` (um Mago em cada lado da rede). Fotos: `tests/palco_mago.tscn` (sem mapa) e `tests/fotos_mago.tscn` (lobby e partida).

## Mira das habilidades de disparo (`scripts/mira_disparo.gd` + `mira_chao.gdshader`)
- Segurar a tecla mira, soltar dispara (`player._passo_da_mira`); Rolar, Atacar, botão direito ou B cancelam sem gastar recarga. Só local: nada da mira vai para a rede, fora a pose ("mira" em `anim_atual`).
- Habilidade nova que seja disparo: devolver as medidas em `HabArma.mira_de` (arma) ou `player.dados_da_mira` (ofício): "faixa" (alcance, meia, raio se explode no primeiro), "leque" (alcance, cos, max; com "saltos" e "pulo" vira cadeia) ou "alvo" (um lugar no chão a "dist" metros, com raio). O dano deve usar as mesmas medidas (`MiraDisparo.prever`).
- Depois de disparar, `_trava_t` segura o corpo virado para o disparo; `corpo.passo_livre` faz as pernas andarem de lado ou de costas. Fotos e vídeo: `tests/fotos_mira.tscn`.

## Animação
- `scripts/corpo.gd`: corpo do jogador por código/IK + clipes do Meshy. `golpear(forte, especial, nome)` devolve o nome do golpe; `fracao_acerto()` = fração do golpe em que o dano sai (**ponto de sincronia do VFX de impacto**); `em_golpe()`, `em_coreografia()`, `preparar(nome)` (pose do pesado segurado).
- **`scripts/coreografia.gd`** (SkeletonModifier3D depois de `porte_arma.gd`): os golpes de todas as armas e o gesto de todas as habilidades do jogador. Os movimentos são quadros-chave em texto: `movimentos.gd` (armas; formato explicado no topo) e `movimentos_hab.gd` (habilidades). Ele faz as curvas, atrasa a arma em relação ao corpo, alinha o fio ao corte, solta as pernas quando o jogador anda e avisa os momentos: "comeca", "corte", "acerto", os de "eventos" e "prepara" → `player.evento_do_golpe` → som e efeito.
- **`scripts/combos.gd`**: `ARMAS` (combo, pesado e carregado de cada arma), `GOLPES` (dano, tempo, alcance, forma, atordoamento de cada golpe), `LENDARIAS` e `OFICIOS` (movimento de cada habilidade). **Arma nova**: linha em `Combos.ARMAS` + golpes em `GOLPES` + som em `sons_golpes.gd` + movimentos e efeitos num arquivo dela (`scripts/armas/<id>.gd`, ver "Armas com arquivo próprio"; as antigas estão em `movimentos.gd` e `vfx_golpes.gd`); conferir com `tests/palco_golpes.tscn` e `tests/fotos_combos.tscn` (mede velocidade da arma, pulso e chão).
- `scripts/camada_golpes.gd`: clipes CC0 de golpe (`GOLPES` por tipo). Só para quem bate sem nome de golpe (testes, boneco antigo); o jogador usa a coreografia. Golpe não desloca o personagem (pedido do usuário).
- `scripts/porte_arma.gd`: como a arma é levada fora da luta (parado, andando, correndo, montado, menus): sempre em pé, porque a câmera do jogo desce 53° e uma arma a mais de 37° do prumo já aparece caída. No punho (`Equipamento.punho`), +Y corre pelo cabo até a ponta e **+X é o lado dos dedos, para onde olha o fio** (o `fio` do `corpo.gd` é esse lado). Ação nova que ocupe o braço da arma entra em `_livre()`. Arma ou pose nova: rodar `tests/armas_na_mao.tscn`.
- `scripts/camada_acoes.gd`: gestos fora do combate (`Corpo.agir(nome, ponto)`); a arma some enquanto a mão segura outra coisa. Golpe, esquiva e habilidade cortam o gesto (`Corpo.parar_acao`).
- `scripts/suaviza_corpo.gd`: passagem entre ações do jogador; uma ação nova do corpo precisa aparecer em `acao_agora()` (e em `DURA`, se quiser tempo próprio), sem mistura própria.
- Clipes do jogador: `.glb` do Meshy (13–14 animações) via `Tripo._clipes_proprios`; Kenney em `assets/modelos/personagens/animacoes/` (attack, death, idle, punch, run, walk).
- Conjurar não é um gesto só: cada habilidade tem o seu movimento em `movimentos_hab.gd`, e o efeito sai no "acerto" dele.
- Monstros: `Modelos.tocar_monstro()` → `acao(nome)` no visual (ex.: `enfumado_visual.gd`).
- Golpe que dá a volta no corpo usa `Movimentos._volta_inteira`: os 360° se dividem pelos quadros do golpe. Numa passagem só, a curva faz a volta em 0,1 s e o corpo parece piscar.

## Pontos de integração com VFX
| Momento | Onde ligar |
|---|---|
| Preparação / telegraph | `Combate.brilho_preparo`, `Combate.aviso_colosso`, `enemy._telegraph` |
| Execução do golpe | avisos da coreografia → `VfxGolpes.evento` / `VfxHabilidades.gesto` e `SonsGolpes.evento` (chamados por `player.evento_do_golpe` em cada máquina) |
| Impacto | instante `corpo.fracao_acerto()`; `enemy.reagir` → `VfxImpacto.golpe` (corpo a corpo, por arma) ou `Fx.faiscas` (torre/vigia), `Fx.pausa_acerto`, `HabArma.visual` |
| Habilidade | `hab_arma.usar` → `visual` (novo `tipo`, desenhado em `vfx_habilidades.gd`) |
| Morte do inimigo | `enemy._die` → `Combate.cadaver` (lugar da desintegração) |
| Coop | sinal `fx_arma` (`comunicacao.gd`); colossos: `Rede.efeito` tipos "colosso_luta" (kits) e "colosso_evento" (`boss._evento`) |

## Colossos — golpes e efeitos
- **Com conjunto próprio** (`GolpesColossos.KITS`: os sete): `boss.luta` (`scripts/luta_colosso.gd`) sorteia pela distância, anda batendo, marca o chão, fere e solta. Dados em `scripts/golpes_colossos.gd` (zonas RODA/LINHA/CONE, descanso, corrente, fase, `vila`, `troca` = dá lugar ao golpe do elemento). Os números e o significado de cada campo estão no topo do arquivo.
- **Visual por golpe**: `scripts/vfx_golpes/<colosso>.gd`, com `prepara(x)` e `acerta(x)`; `x` é a `Cena` de `vfx_golpes/base.gd` (osso, mãos, pontos no chão, aviso, poeira, tremor, som). O anfitrião manda `Rede.a_todos(&"efeito", ["colosso_luta", ...])` só com nome, lado, zonas e números; cada máquina desenha o seu.
- **Fora dos golpes**, no mesmo módulo: `em_furia(x)` (o que escapa do corpo na fase 2), `morre(x)` (clipe "morrer" + o que o corpo vira: shaders `corpo_morte`/`corpo_miolo`, `x.quebra`) e `acontece(x)` (momento da luta que não é golpe: "concha", "engasga", "seca", "afinado", "toque", "rompe"; quem dispara é `boss._evento(nome)`, que manda `colosso_evento` aos convidados). A fúria é o golpe "furia" (no Silêncio, "ato").
- **Som**: `x.som`, `x.voz` e `x.esforco` usam `Fx.play_colosso` (12 vozes, alcance 170 m). Cada módulo tem `ESFORCO` (tom da voz e do vento antes da pancada) e `PASSO` (som e tremor do passo, chamado por `rastros.gd`). Ouvir: `tests/palco_colossos.tscn -- <pasta> som=1 eco:todos`.
- **Quem leva o golpe** é jogado para o lado da pancada e a câmera vai junto (`luta_colosso.Tranco`, em cada máquina, só no próprio jogador, com as zonas da mensagem; rolar escapa). A morte abre a câmera por 7 s e dá um instante de câmera lenta quando se joga sozinho (`main.colosso_caiu`, `Fx.camera_lenta`).
- **Clipes** em `tools/blender/golpes_*.py` (o `bate` do clipe é o mesmo do kit), montados por `tools/blender/antigos.py` sempre a partir do `.glb` ORIGINAL (o do histórico do git, não o já processado: separar peça já separada deixa tampa velha no meio).
- Regra que não é dano (Tecelão puxa Enfumados, Arauto confunde quem ouve) sai do golpe `corrente` do kit: `luta.comecar("invocar"|"toll", self, false)` → `boss.ao_bater(nome)` na pancada.
- Arauto: o sino da maça é peça solta do `.glb` (ossos `maca` e `sino`); os elos entre os dois são `scripts/corrente_arauto.gd` (`"corrente": true` em `inimigo_tripo.TIPOS`), só visual, sem mensagem de rede.
- Regra que não é dano (Mãe-Lodo se divide, O Silêncio troca de ato e chama Enfumados): mesmo caminho, golpes `corrente` `dividir`, `ato`, `invocar`. Troca de ato: `boss.ato_falta` → `_silencio_process` interrompe o golpe em curso e começa o `ato`.
- Poça que fica depois do golpe: campo `poca` do kit (Vector2 raio, segundos) → `boss._por_poca` (lentidão, no anfitrião) e "colosso_poca" (desenho, em cada máquina).
- Fase 2: `boss._enfurecer` e, no convidado, `boss.aplicar_rede` (fase 1→2) → `boss._virar_fase`: o golpe "furia" interrompe o que ele fazia e, na pancada dele, entra a `aura`.
- Morte: `enemy._remove` (colosso) e `main._aplicar_inimigos` (convidado) → `VfxColossos.morte(visual, kind, main)` no lugar de `Combate.cadaver`. Drops/vitória iguais.
- **Arenas** (a 150 m embaixo do mapa): `main.colosso_da_vez()` é o colosso com quem este jogador luta, o guardião da Arena ou o da noite; câmera, barra de vida e música perguntam a ele, não a `main.colossus`. O convidado recebe fase e concha dos guardiões em `"arenas"` da foto rápida. O relevo do mapa não vale lá: altura do chão só por `Malhas._no_chao` com o pé do colosso.
- Efeito que dura mais que o colosso: na `Cena`, use `x.onde()`, `x.kind()`, `x.eixos()`; `x.chefe` pode já ter saído do mundo. Conferir com `tests/palco_colossos.tscn -- <pasta> sumindo=1 eco:todos` (`--headless --fixed-fps 30`): nenhum SCRIPT ERROR.
- Conferir: `tests/palco_colossos.tscn -- <pasta> [dia|noite] cam=jogo eco:soco,rasteira` (foto de cada golpe) e `tests/colosso_golpes.tscn -- 60 eco` (dano por segundo, golpes por minuto, quanto andou).

## Cetro de Brasa Negra (magia profana) — integração
- Dados: `HabArma.PROFANO[0|1]` (acúmulo, alcance, vel, raio/dano, escala/raio do visual, desintegração). Lógica em `HabArma._orbe_profano` (anfitrião/solo): acúmulo → orbe anda por `process_frame` → 1º inimigo ou fim → `_area_profana`.
- Tipos de `HabArma.visual`: `profano_acumulo`, `profano_orbe` (de, ate, vel), `profano_explosao` (apaga o orbe do grupo `orbe_profano` mais perto, shake/hit-stop locais), `profano_morte`, `chama_profana` (passiva).
- Animação: movimentos `orbe_profano` e `eclipse_profano` (`movimentos_hab.gd`); o "acerto" deles é igual a `PROFANO[i]["acumulo"]` (0,6 / 1,0 s), então a estocada chega na ponta quando o orbe sai. No convidado chega por `anim_atual` ("golpe:<nome>:<n>").
- Morte por magia: `enemy.morte_profana > 0` no golpe → `_remove` chama `MagiaProfana.desintegrar` (não em colossos). Convidado: `profano_morte` marca meta `morte_profana` no inimigo da foto → `main._aplicar_inimigos` desintegra em vez de `Combate.cadaver`.
- Modelo emprestado: `Equipamento.MODELO_EMPRESTADO` (modelo de outra arma, tingido).
