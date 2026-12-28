---
name: vfx-integrate
description: Integração de efeitos visuais com personagens, armas, animações, habilidades, dano, colisões e inimigos no Brasas de Vaurel (Godot), incluindo sincronia com golpes e coop. Use quando um VFX precisa ser ligado ao combate ou a uma animação.
---
# Integrar VFX ao combate

Leia `.claude/project-memory/COMBAT_SYSTEM.md` (mapa e tabela de pontos de integração). Não leia `player.gd`/`enemy.gd`/`main.gd` inteiros: `grep -n` e trechos.

## Passos
1. **Onde nasce o efeito?** Escolha o ponto existente na tabela de COMBAT_SYSTEM.md (preparação, execução, impacto, habilidade, morte). Se nenhum servir, é mudança de sistema central → pedir OK.
2. **Quem decide?** Dano, alvo e acerto: anfitrião/solo. Visual: cada máquina.
   - Habilidade: acrescentar `tipo` em `HabArma.visual` e chamar com `difundir = true` (o sinal `fx_arma` leva ao convidado via `comunicacao.gd`).
   - Efeito puramente local (rastro, hit-stop): chamar direto em cada máquina, como `Combate.rastro`.
3. **Sincronia.** Preparação: do início do golpe até `tempo_do_acerto`. Impacto: no instante `corpo.fracao_acerto()` (o dano sai aí). Dissipação: depois. Projéteis: ver `faixa` em `efeitos.gd` e `enemy._spit`.
4. **Animação.** Golpe ou habilidade do jogador = um movimento com nome em `movimentos.gd` / `movimentos_hab.gd` (nome ligado em `combos.gd`); som e efeito entram nos avisos da coreografia ("corte", "acerto", "eventos"), não em timer próprio. Pose fora disso = camada em `corpo.gd` ou clipe novo do 3d-artist; dizer qual e por quê.
5. **Inimigos.** Reação: `enemy.reagir`, status `stun`/`lentidao`/`burn`/`mark`; morte: `enemy._die` → `Combate.cadaver` (lugar para dissolução/desintegração; colosso em `boss.gd`).
6. **Relevo.** Tudo no chão segue o terreno: `M.clarao`, `M.poca`, `M.lajes` (`vfx_malhas.gd`) ou `K.circulo` (`vfx_cortes.gd`), nunca quad plano.
7. **Verificar**: script sem erro, coop coerente (o convidado vê o mesmo), nada duplicado.

Atualize COMBAT_SYSTEM.md somente se criar ou mudar um ponto de integração.
