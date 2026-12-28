---
name: vfx-production-pipeline
description: Pipeline de produção de VFX do Brasas de Vaurel (Godot). Use quando o usuário pedir para criar ou alterar efeitos visuais, magias, feitiços, explosões, efeitos de armas, habilidades especiais, impactos, auras, efeitos de chefes/colossos, ou integrar efeitos com combate e animações. Também por /vfx-production-pipeline.
---
# Pipeline de VFX — Brasas de Vaurel

A sessão principal coordena. Especialistas em `.claude/agents/` são chamados pela ferramenta de subagentes, **um por vez quando há dependência**, com contexto mínimo. Subagentes não chamam outros subagentes.

## 0. Triagem (sempre, barata)
1. `git status --short` e `git diff --stat`; diffs só dos arquivos ligados ao pedido.
2. Ler `.claude/project-memory/VFX_ARCHITECTURE.md` (sempre) e, conforme o caso, `COMBAT_SYSTEM.md`, `ASSET_INDEX.md`, `PERFORMANCE_RULES.md`. `PROJECT_MAP.md` só se faltar orientação.
3. Classificar o nível:
   | Nível | Quando | Especialistas típicos | QA |
   |---|---|---|---|
   | **LEVE** (padrão) | ajustar cor, tempo, tamanho, partícula, material, shader existente; bug pequeno | nenhum (sessão principal faz) ou shader-engineer | checagem rápida (vfx-test leve) |
   | **MÉDIO** | efeito novo com camadas; ligar efeito a habilidade/animação | concept-artist → shader-engineer → combat-integrator | vfx-test médio |
   | **COMPLETO** | habilidade inteira (conceito, assets, shaders, animação, integração), mudança de arquitetura | vfx-director → concept-artist → 3d-artist → shader-engineer → combat-integrator | vfx-test completo + vfx-optimize |
   COMPLETO exige justificativa de uma linha. Se a dúvida for entre dois níveis, use o menor.
4. Se o pedido for grande ou ambíguo, chame **vfx-director** para o plano (só leitura). Caso contrário, planeje direto.

## Etapas (pule as que não agregam; diga quais pulou)
**A — Análise seletiva.** Achar o que reaproveitar: funções de `Efeitos`, `Fx`, `Combate`, tipos de `HabArma.visual`, texturas `fx_*`. Ler só os arquivos tocados (`grep -n` + trecho). Listar pontos de integração.

**B — Conceito** (concept-artist). Fases preparação / execução / impacto / dissipação com tempos; paleta em hex; silhueta; escala em metros; intensidade; direção; estilo realista estilizado, fosco. Prompts para gerador externo de imagens (provedor configurável em PROJECT_MAP.md § Integrações; sem API conectada, o usuário gera e envia). Saída: `docs/vfx/<slug>/conceito.md`.

**C — Camadas.** Decompor em componentes independentes, só os úteis: flash · núcleo de energia · energia/fogo externo · fumaça · poeira · detritos · onda de choque · residuais. Para cada camada: técnica (função existente / shader / partícula / malha), textura, cor, tempo de início e fim, aditivo ou alfa.

**D — Produção de assets** (3d-artist, só se o motor não resolver melhor por código). Malhas, animações, flipbooks 4×4, máscaras de erosão, texturas. Nunca sobrescrever originais.

**E — Shaders e partículas** (shader-engineer). Dissolução, erosão, distorção, emissão, transparência, animação de material, partículas. Componentes configuráveis e reutilizáveis.

**F — Reação do ambiente.** Avaliar poeira, fragmentos, marca no chão (`M.clarao`/`M.poca`/`M.lajes`, seguem o relevo), luz temporária (≤ 2, sem sombra, curta), onda de choque, reação de inimigos (`reagir`, `stun`, cadáver). Só se melhorar a leitura do golpe.

**G — Integração** (combat-integrator; carregar Skill `vfx-integrate`). Sincronia com `corpo.fracao_acerto()`, dano no anfitrião, visual no coop por `HabArma.visual(..., true)`/`Rede.sinal`.

**H — QA visual** (qa-engineer; Skill `vfx-test`). Comparar com o conceito: silhueta, cores, proporções, tempo, sincronia, clipping, estilo. Fotos quando houver Godot com tela/xvfb.

**I — Otimização** (Skill `vfx-optimize`, só MÉDIO/COMPLETO ou se o QA apontar custo). Partículas, overdraw, transparências, luzes, flipbooks, custo do shader, CPU/GPU. Meta: RX 580 / Xeon E5-2670 v3 / 8 GB / 60 FPS — não afirmar sem medir nessa máquina.

**J — Documentação.** Só o que mudou: novo componente reutilizável → VFX_ARCHITECTURE.md; novo asset → ASSET_INDEX.md; novo ponto de integração → COMBAT_SYSTEM.md; uma linha no CHANGELOG.md. Nada estrutural mudou → não mexer na memória.

## Contrato de delegação (copie no prompt do especialista)
```
Tarefa: <uma frase>  Nível: <LEVE|MÉDIO|COMPLETO>
Ler: <2–5 arquivos/documentos exatos>
Decisões já tomadas: <paleta, tempos, camadas, o que reutilizar>
Entregar: <arquivos esperados> + relatório curto (Feito/Arquivos/Decisões/Pendências)
Não fazer: <fora do escopo>
```
Passe ao próximo especialista só o relatório do anterior, não a conversa.

## Segurança
Branch própria a partir da `main`; PR para a `main`; merge só com os testes do GitHub passando; force push só com OK. Pedir autorização antes de: apagar/substituir assets originais, instalar ferramentas (inclusive baixar Godot/Blender/addons), mudar configuração crítica (`project.godot`, CI), mexer em sistemas centrais fora do escopo.
