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
4. **`scripts/rastro_arma.gd`** — fita que segue a ponta da arma durante o golpe.
5. **`scripts/hab_arma.gd`** — `visual(main, [tipo,pos,raio,cor,dur,...], difundir)`: catálogo de VFX por tipo ("anel", "impacto", "critico", "chama", ...). **Para VFX de habilidade nova, acrescente um `tipo` aqui** — já é difundido ao coop pelo sinal `fx_arma`.
6. **`scripts/impactos.gd`** — marca no chão antes de algo cair (pedregulho do colosso, Chuva de Brasas).
7. `scripts/fonte_cura.gd` — área persistente (exemplo de efeito com duração + lógica no anfitrião).

## Shaders (scripts/*.gdshader salvo indicação)
`fogo`, `facho`, `enfumado` (fumaça/vértice), `inimigo_tripo`, `contorno` (silhueta), `desfoque`, `barra_vida`, `agua`, `cachoeira`, `mar`, `ceu`, `chao`, `estrada`, `grama`, `fosco*` (estilo pictórico; include `fosco.gdshaderinc`, `fosco_corpo.gdshaderinc`), `shaders/camp_fort_painterly`, `shaders/cobble_paving_painterly`.
- **Ainda não existe**: shader genérico de dissolução/erosão, distorção (refração em tela), nem material de partícula com máscara de erosão. Criar um **componente configurável único** quando o primeiro efeito precisar (ex.: `scripts/vfx_dissolver.gdshader`) e registrar aqui.

## Partículas
- Hoje tudo é `CPUParticles3D` criado por código (one-shot, `queue_free` por timer). Não há cenas `.tscn` de VFX nem `GPUParticles3D`.
- Para efeitos novos maiores, uma cena `scenes/vfx/<nome>.tscn` é aceitável se for reutilizável; registre o padrão aqui na primeira vez.

## Padrões obrigatórios
- **Coop**: dano/lógica no anfitrião; o visual vai por `HabArma.visual(..., true)` ou `Rede.sinal.rpc(...)`. Efeito só visual roda em cada máquina.
- Chão: `Efeitos.chao`. Brancos aditivos de dia estouram → curas/ondas com alfa ~0.45–0.6.
- Estilo: realista estilizado, fosco/pictórico; evitar cartoon saturado. Cores do jogo: brasa laranja-âmbar como assinatura.
- Tudo que nasce precisa morrer: timer/tween + `queue_free`.

## Efeitos existentes (resumo)
Habilidades das 6 lendárias (Especial C / Suprema Tab) e passivas de todas as armas → `hab_arma.gd`; impacto/faíscas/hit-stop → `fx.gd`; telegraph e morte → `combate.gd`; Chuva de Brasas → `impactos.gd`; fogo de tocha/forja → `Fx.fogo` + `fogo.gdshader`.
