# CHANGELOG da memória técnica / VFX
Formato: `AAAA-MM-DD · o que mudou · arquivos`. Uma linha por mudança relevante. Mais novo em cima.

- 2026-12-21 · Efeitos das 6 lendárias refeitos em camadas no nível da magia profana; componente `vfx_camadas.gd` extraído de `magia_profana.gd` · `scripts/vfx_camadas.gd`, `scripts/vfx_lendarias.gd`, `hab_arma.gd`, `fonte_cura.gd`, `magia_profana.gd`, `tests/fotos_efeitos.gd`
- 2026-12-21 · Cetro de Brasa Negra (lendária 7) integrado: Orbe/Eclipse Profano no anfitrião, morte por magia desintegra (também no convidado), `fog_disabled` no `vfx_energia` · `game.gd`, `hab_arma.gd`, `player.gd`, `enemy.gd`, `main.gd`, `corpo.gd`, `equipamento.gd`, `tests/smoke_test.gd`, `tests/fotos_magia_profana.*`
- 2026-12-21 · Magia profana (só visual) + shaders-componente `vfx_dissolver` e `vfx_energia` · `scripts/magia_profana.gd`, `scripts/vfx_dissolver.gdshader`, `scripts/vfx_energia.gdshader`
- 2026-12-20 · Criada a infraestrutura do Brasas VFX Studio (agentes, memória técnica, 4 Skills, regras no CLAUDE.md, hook de segurança do Git). Nenhum arquivo do jogo alterado. Base: main @ dff8108 · `.claude/`, `CLAUDE.md`
