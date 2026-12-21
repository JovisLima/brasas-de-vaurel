# CHANGELOG da memória técnica / VFX
Formato: `AAAA-MM-DD · o que mudou · arquivos`. Uma linha por mudança relevante. Mais novo em cima.

- 2026-12-21 · Ensaio de balanceamento com bots (temporada inteira sem tela, relatório JSON) e resumo em Markdown; achados em `docs/ensaio_balanceamento.md`. Nenhum arquivo do jogo alterado · `tests/ensaio_bots.*`, `tools/relatorio_ensaio.py`, `docs/ensaio_balanceamento.md`
- 2026-12-21 · Tradução para o inglês: sistema de idiomas (Opções), `en.po` com ~1.800 frases, teste `tests/idioma.tscn` · `scripts/idioma.gd`, `assets/idiomas/en.po`, `scripts/game.gd`, `scripts/main.gd`
- 2026-12-21 · O Silêncio vira chefe final em 3 atos (Véu / Sinos Mudos / Última Badalada), Onda Muda e lágrimas de sombra em `impactos.cair` (tipos `onda`/`sombra`), Sinos Mudos = `anchor.gd` com `tipo = "mudo"` (sincronizados pela foto lenta), +35% de vida por jogador a mais · `scripts/boss.gd`, `anchor.gd`, `impactos.gd`, `main.gd`, `hud.gd`
- 2026-12-21 · Cetro de Brasa Negra (lendária 7) integrado: Orbe/Eclipse Profano no anfitrião, morte por magia desintegra (também no convidado), `fog_disabled` no `vfx_energia` · `game.gd`, `hab_arma.gd`, `player.gd`, `enemy.gd`, `main.gd`, `corpo.gd`, `equipamento.gd`, `tests/smoke_test.gd`, `tests/fotos_magia_profana.*`
- 2026-12-21 · Magia profana (só visual) + shaders-componente `vfx_dissolver` e `vfx_energia` · `scripts/magia_profana.gd`, `scripts/vfx_dissolver.gdshader`, `scripts/vfx_energia.gdshader`
- 2026-12-20 · Criada a infraestrutura do Brasas VFX Studio (agentes, memória técnica, 4 Skills, regras no CLAUDE.md, hook de segurança do Git). Nenhum arquivo do jogo alterado. Base: main @ dff8108 · `.claude/`, `CLAUDE.md`
