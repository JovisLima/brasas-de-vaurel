# Vaurel: The Last Bell — regras para o Claude

- Jogo em **Godot 4.6** (GDScript). Não migrar de motor. Responder ao usuário em português.
- Trabalho novo: branch própria a partir da `main`, PR para a `main`. **Merge na `main` liberado pelo usuário (22/12/2026), só com os testes do GitHub passando. Force push e publicação só com OK dele.**
- Pedir autorização antes de: apagar/substituir assets originais, instalar ferramentas ou dependências (inclusive baixar Godot/Blender/addons/MCPs), mudar configurações críticas (`project.godot`, CI), mexer em sistemas centrais fora do escopo.
- Coop com anfitrião autoritativo: dano e lógica no anfitrião; convidado recebe só visual.
- Arquivos grandes (`scripts/main.gd`, `player.gd`, `enemy.gd`): `grep -n` + leitura por trecho, nunca inteiros.

## Memória técnica
`.claude/project-memory/` (PROJECT_MAP, VFX_ARCHITECTURE, COMBAT_SYSTEM, ASSET_INDEX, PERFORMANCE_RULES, CHANGELOG). Ler só o documento ligado à tarefa; antes, `git status --short` e `git diff --stat`. Depois de mudança estrutural, atualizar só o trecho afetado + uma linha no CHANGELOG.

## VFX (Brasas VFX Studio)
- Pedido de efeito visual, magia, explosão, efeito de arma, habilidade, impacto, aura, efeito de chefe ou integração de efeito com combate/animação → carregar a Skill **`vfx-production-pipeline`**. Auxiliares só quando a etapa pedir: `vfx-integrate`, `vfx-test`, `vfx-optimize`.
- A sessão principal coordena; especialistas em `.claude/agents/` (vfx-director, concept-artist, 3d-artist, shader-engineer, combat-integrator, qa-engineer). Subagentes não delegam entre si.
- Nível LEVE é o padrão; 1 a 3 especialistas por tarefa, em sequência quando houver dependência; QA depois da implementação e proporcional ao nível.
- Reutilizar antes de criar (`scripts/efeitos.gd`, `scripts/fx.gd`, `scripts/combate.gd`, `scripts/hab_arma.gd`, `assets/efeitos/`).
