# PERFORMANCE_RULES — VFX
**Hardware de referência:** RX 580 8 GB · Xeon E5-2670 v3 · 8 GB RAM · meta 60 FPS (16,6 ms) em Média e Alta.
Nunca afirmar que a meta foi atingida sem medição real (`tests/desempenho.tscn`) nessa máquina ou declarar que a medição foi em outra.

## Orçamento por efeito (ponto de partida; ajustar com medição)
| Item | Limite |
|---|---|
| Partículas vivas por efeito | ≤ 64 (normal), ≤ 150 (suprema/chefe), soma na tela ≤ ~600 |
| Emissores por efeito | ≤ 4 (`CPUParticles3D`); considerar `GPUParticles3D` só acima de ~200 partículas |
| Quads transparentes grandes sobrepostos (overdraw) | ≤ 3 cobrindo > 25% da tela ao mesmo tempo |
| Luzes dinâmicas de VFX | ≤ 2 OmniLight simultâneas por efeito, `shadow_enabled = false`, vida ≤ 0,3 s (como `Fx.faiscas`) |
| Flipbook | 4×4 em 1024² (256 px/quadro); 512² para efeitos pequenos |
| Textura simples | 256² (partícula) a 1024² (anéis/decalques grandes) |
| Shader de VFX | `unshaded`; sem `SCREEN_TEXTURE`/refração em Baixa; ruído por textura, não por loop de FBM pesado |
| Duração | tudo com fim (`queue_free`); nada de efeito permanente esquecido |

## Boas práticas
- Reaproveitar material/textura em cache (`Efeitos.material`/`tex`), não criar `StandardMaterial3D` por partícula.
- Aditivo só no núcleo/flash; fumaça em mistura alfa com pouco alfa.
- Respeitar `Qualidade.atual()`: em "baixa" cortar partículas pela metade e tirar luz/distorção. GPUParticles e luzes pontuais já recebem `amount_ratio`, sombra e alcance da Qualidade ao entrar na cena (não sobrescrever `amount_ratio` depois do add_child).
- Tecido (`capa_viva.gd`): um despacho de cálculo por capa e por quadro, ~600 subpassos por segundo (300 na Baixa); no processador, 0,07 ms por capa (medido na nuvem, não na RX 580). Fora da tela ou a mais de 45 m da câmera não calcula.
- Coop: difundir só os parâmetros (tipo, posição, cor), nunca nós.
- Medir com `tests/desempenho.tscn` (ms/quadro, draw calls) antes/depois em efeitos médios e completos.
