# Efeitos sonoros (todos CC0, domínio público)

Arquivos convertidos para OGG mono e com volume igualado. Os sons de fundo foram cortados e emendados para repetir sem corte.

| Arquivos | Origem (OpenGameArt, CC0) |
|---|---|
| passo_terra_*, passo_pedra_* | "Fantozzi's Footsteps (Grass/Sand & Stone)" — https://opengameart.org/content/fantozzis-footsteps-grasssand-stone |
| golpe_*, monstro_*, bruto_*, colosso_*, sombra_*, lodo_*, clique_*, moedas, metal, pano | "RPG Sound Pack" (artisticdude) — https://opengameart.org/content/rpg-sound-pack |
| acerto_*, madeira_*, pedra_*, sino_gongo, estrondo, portao_abre, portao_golpe, forja, agua | "100 CC0 SFX" (rubberduck) — https://opengameart.org/content/100-cc0-sfx |
| amb_vento | "Mild wind background noise" — https://opengameart.org/content/mild-wind-background-noise |
| amb_passaros | "Park ambiences" — https://opengameart.org/content/park-ambiences |
| amb_vila | "Amb morning sounds (perfect loop)" — https://opengameart.org/content/amb-morning-sounds-perfect-loop |
| passo_neve_* | "42 Snow and Gravel Footsteps" (Corsica_S, extraídos por qubodup) — https://opengameart.org/content/42-snow-and-gravel-footsteps |
| passo_folhas_*, passo_madeira_*, passo_cascalho, passo_lama | "Different steps on wood, stone, leaves, gravel and mud" (TinyWorlds) — https://opengameart.org/content/different-steps-on-wood-stone-leaves-gravel-and-mud |
| passo_areia_*, passo_agua_* | "Water Splash and sand footsteps" (Peludo) — https://opengameart.org/content/water-splash-and-sand-footsteps |
| impacto_carne_* | "Punch" (qubodup) — https://opengameart.org/content/punch |
| impacto_pesado_* | "10 Impact/Shield Blocks" (StarNinjas), com os agudos abafados — https://opengameart.org/content/10-impactshield-blocks |
| amb_grilos | "Crickets ambient noise (loopable)" — https://opengameart.org/content/crickets-ambient-noise-loopable |

Os passos foram cortados um a um e igualados no volume; a areia foi recortada de uma gravação contínua.

O sino grande do Sino-Brasa e alguns sons de magia continuam sintetizados no código (scripts/fx.gd).

## Harpa do Bardo (harpa_*)

Síntese própria (cordas dedilhadas por código, `tools/gerar_sons_harpa.py`): acordes de dó, ré e mi maior e as três Harmonias. Sem material de terceiros.

## Sons das magias e das armas (mg_*)

Montados aqui a partir de sons CC0 (camadas misturadas, afinação mudada, cortados e com volume igualado). Tocam no lugar do efeito, em todos os jogadores do coop (scripts/hab_arma.gd, `SONS`).

| Arquivo | Efeito no jogo | Camadas (origem) |
|---|---|---|
| mg_corte_brasa | Lâmina do Sino: Corte do Sino | spell_fire_04 [A] + Wind Spell Impact 2 [B] |
| mg_explosao_brasa | Lâmina do Sino: Sino Rachado | low_frequency_explosion_000 [B] + Fire Spell Impact 1 [B] + bell_ding4 grave [C] |
| mg_casco | Tenaz do Carapaçu: Casco Partilhado | Earth Spell Impact 4 [B] + item_gem_04 [A] |
| mg_muralha | Tenaz do Carapaçu: Muralha de Carapaça | Earth Spell Impact 5 [B] + low_frequency_explosion_001 [B] + metal_02 [A] |
| mg_afundar | Malho do Lodo: Afundar | impact_punch_heavy_000 [B] + slime_000 [B] + Earth Spell Impact 2 [B] |
| mg_mare_lodo | Malho do Lodo: Maré de Lodo | Water Spell Impact 3 [B] + slime_001 [B] + low_frequency_explosion_001 [B] |
| mg_fio_curador | Fuso de Cinza: Fio Curador | Healing Spell Impact 3 [B] |
| mg_tear | Fuso de Cinza: Tear da Vida | Healing Spell Impact 11 [B] + bell_ding1 [C] |
| mg_coragem | Badalo do Arauto: Toque de Coragem | bell_ding2 [C] + Wind Spell Impact 3 [B] |
| mg_dobre | Badalo do Arauto: Dobre do Arauto | bell_ding4 bem grave [C] + low_frequency_explosion_000 [B] |
| mg_chuva | Maça da Fonte: Chuva Morna | Water Spell Impact 1 [B] + Cure3 [D] |
| mg_fonte | Maça da Fonte: Nascente e a fonte da passiva | Healing Spell Impact 6 [B] + Water Spell Impact 2 [B] |
| mg_profano_acumulo | Cetro de Brasa Negra: carga na ponta | Fire Spell Impact 3 e Healing Spell Impact 4 invertidos e graves [B] + Ghost breath [E] |
| mg_profano_orbe | Cetro: o orbe voando | Wind Spell Impact 1 grave [B] + spell_02 [A] |
| mg_profano_explosao | Cetro: explosão profana | explosion_crunch_003 [B] + Fire Spell Impact 2 grave [B] + Ghost breath [E] |
| mg_profano_morte | Cetro: inimigo se desfazendo em cinza | Sand spell [F] + Ghost breath [E] |
| mg_chama_profana | Cetro: chama roxa presa no alvo | spell_fire_07 grave [A] |
| mg_chama | passiva de queimar (Martelo-Brasa) | spell_fire_06 [A] |
| mg_gelo | passiva do Racha-Névoa | Ice Spell Impact 4 [B] + gelo partindo [G] |
| mg_sal_1..3 | passiva da Lança de Sal-Cristal | item_gem_01..03 [A] |
| mg_critico | crítico da Lâmina do Sino | BlastImpact_02 [B] + blade_02 [A] |
| mg_fio | fio da passiva do Fuso de Cinza | Healing Spell Impact 9 [B] |
| mg_respingo_1..3 | respingo do Malho do Lodo | creature_slime_01/02/04 [A] |
| mg_badalada | badalada a cada 5 golpes do Badalo | bell_ding3 [C] |
| mg_onda_sal | onda da Lança Maré-de-Sal | Water Spell Impact 4 [B] |

Origens (todas CC0 no OpenGameArt):
- [A] "80 CC0 RPG SFX" (rubberduck) — https://opengameart.org/content/80-cc0-rpg-sfx
- [B] "150 Combat Sound Effects" (untamedpixels; reúne sons CC0 de lentikula, Kenney, CoMiGo e Kronbits, ver o LICENSES.txt do pacote) — https://opengameart.org/content/150-combat-sound-effects
- [C] "Bell dings/chimes" (PWL) — https://opengameart.org/content/bell-dingschimes
- [D] "Cure Magic" (Someoneman) — https://opengameart.org/content/cure-magic
- [E] "Ghost breath" (qubodup) — https://opengameart.org/content/ghost-breath
- [F] "Sand spell" (qubodup) — https://opengameart.org/content/sand-spell
- [G] "Ice breaking/shattering" (IgnasD) — https://opengameart.org/content/ice-breakingshattering

Clima que muda o mapa: `amb_chuva`, `amb_fogo` e `amb_fervura` foram sintetizados por código para este projeto (ruído filtrado, estalos e bolhas), sem gravação de terceiros.

## Bichos e mato (bichos_vila.gd, enemy.gd, natureza_viva.gd)

| arquivo | uso | origem |
|---|---|---|
| galinha_1, galinha_2, galinha_susto | galinhas da vila | feitos por código para o jogo |
| corvo_1 | corvos no caminho | "crow caw" (zeroisnotnull), CC0 — https://opengameart.org/content/crow-caw |
| corvo_2 | corvos no caminho | "crow" (fvcalderan), CC0 — https://opengameart.org/content/crow |
| asas, mato | bando levantando voo; arbusto que mexe | "various sound effects" (spring-spring), CC0 — https://opengameart.org/content/various-sound-effects-0 |
| gato | gato da vila | "cat purr & meow" (kerzoven), CC0 — https://opengameart.org/content/cat-purr-meow |
| cao_1, cao_2 | Caramelo, o cachorro | "dog barking (mono)" (haeldb), OGA-BY 3.0 ou CC0 (usado como CC0) — https://opengameart.org/content/dog-barking-mono |
| carneiro | carneiro com medo do lobo | "sheep baa" (antumdeluge), CC0 — https://opengameart.org/content/sheep-baa |

## Orbes e portais (drops.gd, impactos.gd, portal_vfx.gd, portais.gd)

| arquivo | uso | origem |
|---|---|---|
| orbe_xp | orbe de XP pega (o tom sobe pegando várias seguidas) | gerados para o jogo no ElevenLabs (conta do autor do jogo), cortados, afinados e nivelados por código |
| orbe_cristal_1..3 | gelo, sal, cristais, escama (afinados no mesmo dó do orbe_xp) | idem |
| orbe_brasa_1..3 | brasa, enxofre, âmbar; cristal da Chuva de Brasas | idem |
| orbe_coisa_1..3 | madeira, pedra, couro, comida e o resto | idem |
| portal_abre_1..2, portal_fecha_1..2 | portal abrindo (1,25 s) e fechando (0,7 s) | idem |
| portal_passa_1..2 | alguém atravessando | idem |
| portal_zumbido | laço do portal aberto mais perto | idem |

**Antes de vender o jogo** (vale também para o trovão, abaixo): a conta do ElevenLabs está no plano "pay as you go". A ajuda deles, lida em 27/12/2026, garante uso comercial para o que foi feito com assinatura paga e não fala desse plano. Confirmar com o ElevenLabs, ou assinar um plano pago e gerar de novo.

## Golpes e habilidades das classes (sons_golpes.gd, HabArma.SONS)

| arquivo | uso | origem |
|---|---|---|
| el_terra, el_fogo, el_gelo, el_agua, el_raio, el_sombra, el_lodo, el_sino | o elemento da arma no ataque pesado, no carregado e no último golpe do combo; el_sino também na Badalada do Sineiro e el_terra na queda do Andarilho | gerados para o jogo no Mirelo (conta do autor do jogo), cortados e nivelados por código |
| carga | a energia subindo enquanto o ataque pesado é segurado | idem, tocado de trás para a frente |
| hab_onda_choque, hab_bigorna, hab_funda, hab_chuva_pedras, hab_circulo_sal, hab_socorro, hab_nevoa, hab_laco, hab_rede, hab_cancao, hab_refrao, hab_armar | uma habilidade de classe cada | idem |
| hab_muralha_viva | Muralha Viva e o golpe que a encerra (Baluarte) | idem |
| hab_reparo | Dobre Protetor | montado com el_sino e os sons madeira e pedra deste jogo |

**Antes de vender o jogo**: confirmar nos termos do Mirelo o uso comercial do que foi gerado nesta conta.

## Trovoada (tempo.gd)

| arquivo | uso | origem |
|---|---|---|
| trovao_1, trovao_2 | trovão que chega depois do relâmpago | gerados para o jogo no ElevenLabs (conta do autor do jogo, uso comercial liberado pelo plano pago), cortados e nivelados com ffmpeg |
| raio_cai_1/2, gelo_brota_1/2, fogo_brota_1/2, agua_onda_1/2, agua_jorro_1/2, terra_brota_1/2, sombra_brota_1/2 | ataques elementais dos colossos | gerados para o jogo no ElevenLabs (conta do autor do jogo, uso comercial liberado pelo plano pago), cortados e nivelados com ffmpeg |

## Chuva na vila (fogos_vila.gd, vigia.gd, abrigo.gd)

| arquivo | uso | origem |
|---|---|---|
| chiado_1 a 3 | chama que a chuva apaga | gerados para o jogo no Mirelo (mirelo.ai), cortados e nivelados |
| acende_1 a 3 | braseiro que pega fogo com a flecha ou a tocha | Mirelo, idem |
| arco_puxa_1 e 2, arco_solta_1 e 2, flecha_fogo_1 e 2 | arco dos vigias e a flecha acesa passando | Mirelo, idem |
| porta_abre_1 e 2, porta_fecha_1 e 2, bate_porta_1 e 2 | portas das casas na chuva | Mirelo, idem |

**Antes de vender o jogo:** pelos termos do Mirelo de 25/12/2026 (itens 2.1, 2.2 e 7.5), o plano grátis só permite uso não comercial e pede crédito visível ao Mirelo; uso comercial exige plano pago ou créditos comprados. Para tirar estes sons, basta apagar os nomes deles de `Fx.ARQUIVOS`: voltam os feitos por código em `Fx._build_sounds`.

## Colossos (vfx_golpes/<colosso>.gd)

Gerados para o jogo no ElevenLabs (efeitos sonoros v3, conta do autor do jogo, 27/12/2026), cortados, equalizados e nivelados aqui.

| Arquivos | Uso |
|---|---|
| eco_voz_1 a 3, sentinela_voz_1 e 2, carapacu_voz_1 a 3, tecelao_voz_1 a 3, arauto_voz_1 a 4, mae_lodo_voz_1 a 3, silencio_voz_1 a 3 | o esforço de cada um antes do golpe, e quando muda de alvo |
| <colosso>_furia, <colosso>_morte | a virada para a segunda fase e a morte de cada um |
| eco_rocha_1 e 2, eco_puxa | pedra bruta batendo no chão; o rugido do Eco ao contrário, enquanto ele puxa o ar |
| sentinela_laje_1 e 2, sentinela_sino | cantaria batendo; o sino dentro do peito |
| carapacu_pinca, carapacu_gelo_1 e 2, carapacu_desaba | pinça fechando, gelo que brota, a torre desmoronando |
| tecelao_fio_1 e 2, tecelao_queima | fio esticado que arrebenta; a teia inteira pegando fogo |
| arauto_martelo_1 e 2, arauto_sino | ferro no chão; o sino rachado |
| mae_lodo_jorro_1 e 2, mae_lodo_corpo | lodo que jorra; o corpo batendo na lama |
| silencio_corte_1 e 2, silencio_vazio | a garra rasgando; o ar sugado antes da onda muda |
| silencio_baque, colosso_vento_1 a 3 | feitos na conta (nota grave que desce; ruído filtrado), sem gravação |
| colosso_passo_1 a 3 | passo de colosso: nota grave feita na conta + terra de eco_rocha |

**Antes de vender o jogo:** os termos de efeitos sonoros do ElevenLabs (elevenlabs.io/sound-effects-terms) só liberam uso comercial nos planos que o permitem; confirmar o plano da conta.

## Sino do fundo da névoa (pistas.gd)

| Arquivo | Uso |
|---|---|
| sino_fundo | o sino que se ouve de noite, vindo do mar: feito na conta por `tools/pistas_dlc.py`, sem gravação (livre para uso comercial) |
