---
name: vfx-optimize
description: Otimização de efeitos visuais do Brasas de Vaurel para RX 580 / Xeon E5-2670 v3 / 8 GB a 60 FPS — partículas, overdraw, transparências, luzes dinâmicas, flipbooks, custo de shaders. Use quando pedirem para otimizar um VFX ou quando um teste apontar queda de FPS.
---
# Otimizar VFX

Base: `.claude/project-memory/PERFORMANCE_RULES.md`. Escopo: só os efeitos do pedido.

## Passos
1. Identificar os arquivos do efeito (diff ou `grep` pelo nome/tipo). Não auditar o projeto todo.
2. Comparar com o orçamento (tabela de PERFORMANCE_RULES.md):
   - partículas vivas e emissores (`Efeitos.particulas`, `Fx.burst`, `CPUParticles3D`);
   - quads transparentes grandes ao mesmo tempo (overdraw), aditivos;
   - `OmniLight3D`/`SpotLight3D` criadas (quantas, sombra, duração);
   - tamanho das texturas/flipbooks usadas;
   - shader: `SCREEN_TEXTURE`, laços de ruído, `discard`, amostras por pixel;
   - nós/materiais criados por quadro (deveriam vir do cache `Efeitos.material`).
3. Corrigir o que estourar, preservando silhueta e tempo do conceito. Ligar cortes a `Qualidade.atual()` ("baixa" = metade das partículas, sem luz/distorção).
4. Medir quando houver Godot: `godot --path . res://tests/desempenho.tscn -- saida.txt fotos/ media` antes e depois (tela/xvfb). No container o número **não** representa a RX 580: relatar como comparação relativa e pedir medição na máquina do usuário para afirmar 60 FPS.
5. Relatório: tabela antes/depois (partículas, luzes, overdraw estimado, ms se medido). Atualizar PERFORMANCE_RULES.md só se um limite mudar com base em medição.
