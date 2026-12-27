# VFX_ARCHITECTURE
_Base: main @ dff8108 (2026-12-20)._

## Camadas existentes (reutilize antes de criar)
1. **`scripts/efeitos.gd`** (preload como `Efeitos`; estático, só visual) — base para efeitos novos:
   - `tex(nome)`, `material(nome, cor, aditivo, billboard)` → StandardMaterial3D sem luz, cacheável.
   - `imagem(raiz,pos,nome,tam,dur,cor,aditivo,de)` quad que cresce e some.
   - `folha(...)` flipbook 4×4 (16 quadros, esq→dir, cima→baixo), `laco` opcional.
   - `chao(raiz,pos,nome,raio,dur,...)` decalque que **segue o relevo** (`malha_chao`). Nunca usar quad plano no chão.
   - `particulas(raiz,pos,nome,cor,n,vel,tam,vida,grav,aditivo,raio,espalha)` → CPUParticles3D one-shot.
   - `faixa(...)` (projétil/onda em linha), `fio(a,b,...)` (ligação), `feixe(...)` (coluna de luz), `presa(alvo,...)` (efeito preso a um nó: aura/status), `bolha_casco(...)` (escudo).
   - Texturas brancas são tingíveis pela `cor`; as coloridas (fogo, lodo, fumaça, onda, rachadura, casco) recebem branco.
2. **`scripts/fx.gd`** (autoload `Fx`) — som (`play`, `play_em`), `burst`, `smoke`, `embers`, `fogo` (com luz opcional), `faiscas` (com clarão OmniLight curto), `float_text`, `numero`, `pausa_acerto` (hit-stop), `shake`.
3. **`scripts/combate.gd`** (preload `Combate`) — rastro do golpe (arco), `cor_da_arma`, cadáver que tomba/afunda, borda de dano na tela, aviso do colosso no chão, `brilho_preparo`/`apagar_preparo` (telegraph no material).
4. **`scripts/rastro_arma.gd`** — fita fina que segue a ponta da arma na parte rápida do golpe. O corte em si (a meia-lua) é de `vfx_golpes.gd`.
5. **`scripts/hab_arma.gd`** — `visual(main, [tipo,pos,raio,cor,dur,...], difundir)`: a porta de entrada de todo efeito de habilidade, passiva e proteção, já difundida ao coop pelo sinal `fx_arma`. O desenho de cada tipo fica em `vfx_habilidades.gd` (`TIPOS`) e o som em `HabArma.SONS`: **habilidade nova = um tipo nos dois**.
6. **`scripts/impactos.gd`** — marca no chão antes de algo cair (pedregulho do colosso, Chuva de Brasas).
7. **`scripts/magia_profana.gd`** (preload; só visual) — `acumulo`, `orbe`/`apagar_orbe`, `explosao`, `desintegrar` (Cetro de Brasa Negra; reaproveitável para qualquer magia sombria).
8. `scripts/fonte_cura.gd` — área persistente (exemplo de efeito com duração + lógica no anfitrião).

## Camadas reutilizáveis (2026-12-21)
- **`scripts/vfx_camadas.gd`** (preload `C`): `paleta(cor, extra)` → {nucleo, energia, borda, fumaca, acento}; `explosao_camadas(raiz,pos,raio,pal,escala,op)`, `aneis`, `onda_ar`, `coluna`, `aura(alvo,...)`, `faiscas_rasantes`, `fumaca`, `residuos`, `luz` curta, `emissor`/`rampa`/`sorteio`/`curva` em cache, `n(qtd)` corta em Qualidade baixa. `escala` 1 = Especial, 2 = Suprema. **Comece efeitos novos por aqui.**
- **`scripts/vfx_colossos.gd`**: visual dos colossos por `paleta(kind)` (sem roxo): `aviso` (camada do círculo de preparo; `Combate.aviso_colosso(..., kind)` → `impactos._marca` pinta a borda e chama), `golpe`/`rugido`/`badalo`/`concha` (impacto no instante do dano), `fase` (enfurecer: explosão + coluna + ondas + `aura` "AuraFase2" ≤ 24 partículas presa ao visual), `morte` (`MagiaProfana.desintegrar` com a paleta, 3,5 s, + explosão final). Coop: o anfitrião manda `impactos.efeito("colosso", pos, [acao, raio, kind])` (canal `Rede.efeito`) → `VfxColossos.rede` (som/tremor só no convidado); fase/concha/morte o convidado detecta sozinho (`boss.aplicar_rede`, `main._aplicar_inimigos`).
- **`scripts/vfx_impacto.gd`**: impacto dos golpes corpo a corpo por tipo de arma (`Corpo.TIPO_ARMA`) e couro do alvo: faíscas (lâmina/machado/lança; +6 em couraçado = `Combate.PESADOS`/colosso), lampejo `impacto_4x4` (alfa, não aditivo), lascas do machado, poeira (maça/martelo/soco/forte), rachadura no chão (forte de maça/martelo, 1 a cada 180 ms), anel fino nas raras. Cor: comum = metal quente, rara/lendária puxa a cor da arma. Chamado por `enemy.reagir` (anfitrião e convidado) quando quem bateu está a ≤ 4,5 m; cetro fica de fora. Nomes de textura em `Efeitos` vão **sem** o prefixo `fx_` (`Efeitos.DIR` já tem).

- **`scripts/vfx_baluarte.gd`**: visual do Baluarte (aparo, investida, escudada, muralha que acompanha o jogador, pancada), no estilo dos golpes: escudos de luz (`K.escudo`) em roda, cortes e lajes.
- **`scripts/rastros.gd`** (`main.rastros`; só visual, local em cada PC): pegadas do jogador e da montaria (um MultiMesh em anel) e marcas dos colossos (malha que segue o relevo), com material levantando ao correr. O passo sai do osso do pé em `Skeleton3D.skeleton_updated`. Chão: `tipo_em(pos)` (bioma, praia, estrada e `main.clima.piso_em`, se existir). Desenho: `pegada.gdshader` (paralaxe, sem passos na Baixa) + `fx_pegadas.png` (feito por `tools/gerar_pegadas.py`). Limites por qualidade em `NIVEL`. Fotos: `tests/fotos_pegadas.tscn`.
- **`scripts/portal_vfx.gd`** (preload `PortalVfx`; só visual): portal de energia em vórtice. `criar(pai, {"forma": ARCO|SOLTO|VAZIO, "meio", "cor", "pos", "deitado", ...})`, `abrir(sim)`, `atravessar()`. O desenho do vórtice é um só (`portal_vortice.gdshaderinc`), usado nos três véus e na tela de quem atravessa (`portal_tela.gdshader`). Portal novo: criar com ele, com a frente (+Z) virada para o sul (`rotation.y` até ±0,55), que é de onde a câmera olha. O chão de pedra embaixo é `VilaArte.largo_no_relevo(no, raio, main.relevo.altura_malha)`, que acompanha o terreno (um disco reto afunda ou flutua).
- **`scripts/portais.gd`** (`main.portais`): acorda os portais perto do jogador, percebe a travessia pelo salto de posição (sem mensagem na rede), cobre a tela, cuida do portal da volta à vila (tecla Y) e, ao montar o mapa, tira as árvores que ficariam entre a câmera e um portal (`abrir_vista`, com `coleta_cenario.tirar`).
- **`scripts/orbe_vfx.gd`** (preload `OrbeVfx`; só visual): bolha de luz com símbolo facetado girando. `criar(pai, tipo, {"cor", "pos", "escala", "chao", "miolo"})`, `nascer()`, `crescer()`, `andou(delta)` (cauda), `murchar(pai)`, `estourar(raiz, pos, tipo, escala, quem)`. Serve para tudo o que se pega andando por cima (`drops.gd`, peças de artefato, cristal da Chuva de Brasas) e para os lumes das ruínas. Material novo que cai no chão: uma cor em `CORES` e um símbolo em `orbe_malhas.gd` (sem eles, sai um saquinho). Sem luz de verdade: a luz no chão é `orbe_chao.gdshader`.
- Fagulha comprida de quatro pontas para qualquer partícula: `PortalVfx.material_fagulha()` com `particle_flag_align_y`. Cores a partir de uma só: `PortalVfx.viva/clara/media`.

- **Tecido ao vivo** (`scripts/capa_viva.gd` + `capa_viva.glsl`, só visual, local em cada PC): as capas do jogador e a do Guarda do Sino. Um despacho de cálculo por capa e por quadro na placa de vídeo principal (`RenderingServer.call_on_render_thread`, pontos ligados por fios, 29×31), que escreve posições e normais em textura (`Texture2DRD`); `capa_viva.gdshader` lê no vértice e `capa_silhueta.gdshader` faz a silhueta. Reage a qualquer animação: só recebe onde estão as costas e as cápsulas do corpo (`DO_JOGADOR`, `DO_GUARDA`), depois da pose final (`Skeleton3D.skeleton_updated`). Jeito do pano em `CapaViva.jeito` (o do guarda, mais pesado, em `JEITO_GUARDA`); `sobe` e `assenta` seguram a capa no golpe pesado, sem eles ela fica em pé por cima da cabeça. O que estiver nas costas conta: arma ao escalar (o pano cai por cima), escudo do Baluarte e aljava do vigia (o pano fica preso embaixo): peça nova entra em `_ver_trajes`. `molhar(0..1)` escurece o pano encharcado. Para vestir outro personagem: `CapaViva.vestir(modelo, cor, brilho, corpo)` e um caimento em `capa_molde.json`. Fora da tela ou a mais de 45 m não calcula; sem `RenderingDevice` (testes sem tela, `gl_compatibility`) fica na pose parada.

## Caixa de peças 3D (2026-12-26) — `scripts/vfx_malhas.gd`
A base comum dos efeitos novos (colossos, armas, elementos). Só visual, estáticas, 1º argumento `raiz`; opções e padrões no topo do arquivo.
- `espinhos`, `linha_espinhos` (fila/leque), `flor` · `lajes`, `cratera`, `fenda` · `petalas`, `coluna`, `linguas` (fogo num corpo), `poeira`, `estilhacos`, `faiscas`, `clarao` · `rastro`, `solta`, `projetil` · `impacto` (receita pronta, cada camada liga/desliga).
- Paletas de sempre + chave **"materia"**: pedra, gelo, magma, lodo, bronze, fio, agua, raio, sombra (`scripts/vfx/materia.gdshaderinc`, função `pintar`).
- Shaders em `scripts/vfx/`: cada peça é um nó com o relógio `t` (Tween) no material; forma, movimento e fim saem do shader. `comum.gdshaderinc` tem `chao_em` (relevo pela textura global `fosco_altura`), `mola`, `sai`.
- Malhas: `godot --headless --path . -s tools/malhas_vfx.gd`; texturas de cálculo: `python3 tools/texturas_vfx.py` (sempre o mesmo resultado).
- Mostruário em foto: `tests/palco_pecas.tscn` (uma peça por vez, dia/noite, com boneco de escala). Colosso inteiro: `tests/palco_colossos.tscn`.

## Golpes e habilidades do jogador (2026-12-27)
Só visual, em cada máquina. A hora de cada camada vem dos avisos da coreografia (ver Animação em COMBAT_SYSTEM.md), então efeito, som e corpo saem juntos e o convidado vê o mesmo sem mensagem a mais.
- **`scripts/vfx_cortes.gd`** (preload `K`): peças de corte e luz, lista e opções no topo do arquivo. `do_golpe` faz a meia-lua no caminho exato da arma naquele golpe (posada por `Coreografia.arma_em`); `arco`, `estocada`, `aro`, `voa`, `vaga`, `mare`, `roda`, `raios`, `linhas` (+ `helice`, `espiral`), `circulo` (círculo riscado, um desenho por habilidade), `redemoinho`, `sino`, `escudo`, `gotas`, `estrela`, `junta`, `acesa` (arma ou corpo aceso; devolve `Luz`), `contorno` (0,15 s de luz em quem apanhou). Shaders em `scripts/vfx/`: `corte`, `onda`, `raio`, `linha`, `circulo`, `espectro`, `estrela`, `junta`, `acesa`, `redemoinho`, `orbe_sombra`, `chama`.
- **`scripts/vfx_golpes.gd`** (preload `G`): `ARMAS` = cor e recorte do corte de cada arma; `_corte` quando a lâmina entra na parte rápida, `_acerto` com a receita da arma (rochas do martelo, cristais da lança, raios do Racha-Névoa...), `Carga` enquanto o pesado é segurado. Arma nova: linha em `ARMAS` + receita em `_acerto`.
- **`scripts/vfx_habilidades.gd`**: 14 habilidades das lendárias, 15 das classes e as passivas (`tocar`), e o gesto de cada uma (`gesto`: mão, arma ou escudo acendem antes). Cada habilidade tem uma peça principal que nenhuma outra repete (lista no topo do arquivo). `aura(q, nome, ...)` prende proteção num aliado.
- **`scripts/sons_golpes.gd`**: assobio pelo peso da arma, elemento no pesado e no fim do combo, energia subindo no carregado.
- O corte passa por cima de quem ele acerta (`puxa` no `corte.gdshader`: desenha como se estivesse mais perto da câmera); o aro não, porque é ele que dá a volta nos corpos.
- Conferir: `tests/palco_golpes.tscn` (sem o mapa, segundos: uma foto por instante, dia/noite, `segura=` para o carregado, `=tipo/raio/duração` para um efeito solto) e `tests/filme_combate.tscn` (no mapa de verdade, com inimigos: fotos ou filme). Uso no topo de cada arquivo; folha de fotos: `tools/folha_fotos.py`.
- Armadilhas: sem tela (`--headless`) o Godot não compila shader, erro só aparece com xvfb; em OpenGL, passe com `blend_mul` sai 4× mais escuro quando há brilho na tela (`arte_fosca.camada` resolve); luz no chão tem de **pintar** (`clarao` com "tinge"), somada ela vira mancha branca de dia.

## Shaders (scripts/*.gdshader salvo indicação)
`fogo`, `facho`, `enfumado` (fumaça/vértice), `inimigo_tripo`, `contorno` (borda), `silhueta` (jogador atrás de obstáculo), `capa_viva` e `capa_silhueta` (pano, ver Tecido ao vivo), `desfoque`, `barra_vida`, `agua`, `cachoeira`, `mar`, `ceu`, `chao`, `estrada`, `grama`, `fosco*` (estilo pictórico; include `fosco.gdshaderinc`, `fosco_corpo.gdshaderinc`), `shaders/camp_fort_painterly`, `shaders/cobble_paving_painterly`.
- **`brasa_fria`** (componente): passe em `material_overlay` que vira carvão a brasa pintada na textura do modelo em volta de até 4 pontos (`chamas`: xyz + quanto cada uma está apagada). `fogos_vila.gd` monta (`_pintar`, `_esfriar`).
- **`vfx_dissolver`** (componente): erosão/dissolução de qualquer malha preservando textura/cor/cor de vértice; iluminado e fosco, borda emissiva (`cor_borda`, `cor_miolo_borda`, `largura_borda`, `intensidade`), faixa queimada, ruído por textura, `direcao`; **por instância**: `progresso`, `altura_min/max` (um material em cache serve a vários corpos). Montagem a partir do material original: `MagiaProfana._dissolver_de` / `desintegrar(visual, dur, pal = {})` (pal: chaves da paleta + "queimado"; vazio = roxo). Altura medida no fragmento; malhas com ossos medem a caixa pelos ossos; o contorno (`material_overlay`) é tirado.
- `portal_arco`, `portal_solto`, `portal_vazio`, `portal_chao`, `portal_tela` (includes `portal_comum`, `portal_vortice`), `orbe`, `orbe_miolo`, `orbe_chao`, `orbe_rastro`, `centelha`: ver `portal_vfx.gd` e `orbe_vfx.gd` acima. `portal_chao` e `orbe_chao` pintam o chão lendo a profundidade da cena (seguem barranco e degrau sem malha própria).
- Ruído procedural sem asset: `MagiaProfana.ruido()` (FastNoiseLite sem emenda 128², em cache).
- **Ainda não existe**: distorção (refração em tela).

## Partículas
- Hoje tudo é `CPUParticles3D` criado por código (one-shot, `queue_free` por timer). Não há cenas `.tscn` de VFX nem `GPUParticles3D`.
- Para efeitos novos maiores, uma cena `scenes/vfx/<nome>.tscn` é aceitável se for reutilizável; registre o padrão aqui na primeira vez.

## Padrões obrigatórios
- **Coop**: dano/lógica no anfitrião; o visual vai por `HabArma.visual(..., true)` ou `Rede.sinal.rpc(...)`. Efeito só visual roda em cada máquina.
- Chão: `Efeitos.chao`. Brancos aditivos de dia estouram → curas/ondas com alfa ~0.45–0.6.
- Estilo: realista estilizado, fosco/pictórico; evitar cartoon saturado. Cores do jogo: brasa laranja-âmbar como assinatura.
- Tudo que nasce precisa morrer: timer/tween + `queue_free`.

## Efeitos existentes (resumo)
Golpes, habilidades das lendárias e das classes e passivas → "Golpes e habilidades do jogador"; hit-stop, tremor e números → `fx.gd`; faíscas do impacto → `vfx_impacto.gd`; telegraph e morte → `combate.gd`; Chuva de Brasas → `impactos.gd`; fogo de tocha/forja → `Fx.fogo` + `fogo.gdshader`; fogo num corpo → `vfx_malhas.linguas`.
