# Magia Profana — Cetro de Brasa Negra (Especial C "Orbe Profano" / Suprema Tab "Eclipse Profano")
Ideia: a brasa corrompida pela névoa. Roxo frio que "apaga" o âmbar do mundo; o negro é fumaça (alfa), nunca aditivo. Fosco, pictórico, sem neon.

## Fases (s)
| Fase | Especial | Suprema |
|---|---|---|
| Preparação (acúmulo na ponta, partículas sugadas para dentro, orbe cresce 0→0,25 m; luz roxa fraca) | 0–0,6 | 0–1,0 (orbe 0→0,5 m, anel de runas/rachadura no chão sob o conjurador) |
| Execução (projétil, 18 m/s, até 16 m ≈ 0,9 s; rastro e fagulhas) | 0,6–1,5 máx. | 1,0–1,9 máx. (esfera 0,6 m) |
| Impacto (flash 0,08 s, núcleo, energia externa, onda no chão, hit-stop curto, luz 0,25 s) | +0–0,5 | +0–0,8 |
| Dissipação (fumaça sobe, cinzas/brasas negras, marca no chão some em fade) | +0,5–2,5 | +0,8–3,5 |

## Paleta
- `#EBDDFF` núcleo/flash (aditivo, só no centro e nos 0,08 s do flash)
- `#9A4BE0` energia principal (aditivo, alfa 0,5–0,6 de dia)
- `#4A1C7A` borda/energia externa e onda de choque (alfa normal, não aditivo)
- `#140C1C` negro: fumaça, miolo do orbe, marca no chão (mistura alfa 0,6–0,85)
- `#E08A2E` centelhas âmbar corrompidas (poucas, ~10% das partículas; liga ao mundo de brasas)

## Silhueta, escala, intensidade, movimento
- Câmera a 15 m: orbe = disco escuro com halo roxo claro e cauda curta afunilada (cometa). Contraste vem do miolo negro + aro lilás, que lê sobre o dia claro e a noite.
- Escala Especial: orbe 0,5 m; rastro 2 m; explosão 4 m de diâmetro (raio 2 m), fumaça até 3 m de altura. Suprema: orbe 1,0 m; explosão 7 m (raio 3,5 m); fumaça até 5 m.
- Intensidade: Especial média; Suprema alta (shake maior, 2 OmniLights, 150 partículas).
- Movimento: acúmulo converge para a ponta; voo reto na direção da mira; explosão irradia no plano do chão (onda) e a fumaça/cinza sobe (+Y), lenta.

## Camadas (textura existente · mistura · início–fim, Especial; Suprema ×1,75 nos tempos pós-acúmulo)
1. Acúmulo: `fx_brilho` `#9A4BE0` aditivo 0–0,6 (cresce); `fx_faisca` partículas `#9A4BE0`/`#E08A2E` sugadas, 16 vivas; `fx_fumaca_4x4` `#140C1C` alfa, miolo 0–0,6.
2. Projétil: miolo `fx_fumaca_4x4` `#140C1C` alfa (esfera ou billboard); halo `fx_brilho` `#9A4BE0` aditivo; centro `fx_brilho` `#EBDDFF` pequeno; rastro via `Efeitos.faixa` com `fx_rastro` `#4A1C7A` alfa e `fx_faisca` soltas (~20).
3. Flash: `fx_brilho` `#EBDDFF` aditivo, 0–0,08 s, tamanho 1,2× o raio; OmniLight `#9A4BE0`, 0,25 s, sem sombra.
4. Núcleo: `fx_impacto_4x4` `#9A4BE0` aditivo alfa ~0,55, 0–0,35 s.
5. Energia externa: `fx_impacto_4x4` `#4A1C7A` alfa, 0,05–0,5 s, 1,3× o núcleo.
6. Onda no chão: `Efeitos.chao` `fx_anel_choque` `#9A4BE0`, 0–0,5 s, raio 0→2 m (Suprema 3,5 m); segundo anel `#4A1C7A` atrasado 0,1 s.
7. Fumaça: `fx_fumaca_4x4` `#140C1C` alfa (+ `#4A1C7A` 30%), 0,1–2,0 s, sobe, 12 partículas (Suprema 30).
8. Residuais: `fx_faisca`/`fx_brasa` `#9A4BE0` e `#E08A2E`, 0,1–1,8 s, gravidade negativa leve, 24 (Suprema 60).
9. Marca no chão: `Efeitos.chao` `fx_rachadura` `#4A1C7A` + miolo `#140C1C`, alfa 0,7, 0,1 s → fade 0,8–2,5 s (Suprema até 3,5 s).
Total: ≤ 4 emissores, ≤ 64 partículas (Suprema ≤ 150), ≤ 3 quads grandes ao mesmo tempo. Novo tipo em `hab_arma.gd` para o coop.

## Desintegração do inimigo (morte pela magia)
- Duração 1,4 s (Suprema 1,8 s). Direção: de baixo para cima (limiar de erosão sobe com a altura local Y do corpo).
- Shader novo `vfx_dissolver.gdshader` (unshaded/fosco, ruído procedural barato, sem SCREEN_TEXTURE): parâmetros `progresso`, `altura_min/max`, `cor_borda`, `largura_borda`.
- Borda `#9A4BE0` com emissão (miolo `#EBDDFF` fino), corpo escurece para `#140C1C` perto da borda; ruído de escala média (pedaços grandes, não pó fino).
- Cinzas: `fx_fumaca` `#140C1C` + `fx_faisca` `#9A4BE0`/`#E08A2E` nascem na borda e sobem 2–3 m, ≤ 40 partículas. Sem cadáver ao fim; a sombra/marca de cinzas dura 1 s.

## Prompts para gerador externo (opcionais; fundo preto puro, sem texto/marca d'água)
1. Flipbook energia sombria, 1024×1024, grade 4×4 (16 quadros, esq→dir, cima→baixo), cada quadro 256 px: "Dark arcane energy burst, 16-frame sprite sheet in a 4x4 grid, frames evenly spaced and centered, orb of violet and black swirling energy that swells, tears into wispy tendrils and fades out, painterly matte style, soft edges, muted purple #9A4BE0 and deep purple #4A1C7A with smoky black voids, no bright neon, pure black background, no text, no watermark, no borders."
2. Máscara de erosão, 1024×1024, tileável, tons de cinza: "Seamless tileable grayscale noise for dissolve mask, medium-sized cloudy blotches with fine cracks, high contrast, smooth gradients, no pattern repetition visible, pure black and white range, no text, no watermark."
3. Orbe estático, 512×512: "Single dark magic sphere, black smoky core with a thin pale lilac rim light and violet halo, painterly matte, centered, pure black background, no text, no watermark."
4. Referência do efeito completo (imagem única, 1536×864): "Top-down 3/4 view from 15 meters of a dark violet-black magic orb exploding on a stone ground, flash, expanding shockwave ring, rising black smoke, purple embers and a few amber sparks, cracked scorch mark, painterly stylized realism, matte, not cartoon, not neon, misty fantasy highlands at dusk, no text, no watermark."

## Critérios de QA
- Cores: dominância roxa `#9A4BE0`/`#4A1C7A`; negro só em alfa; amber ≤ 10%; nada branco puro além do flash de 0,08 s; sem estouro de dia.
- Silhueta a 15 m: orbe legível como disco escuro com aro claro; explosão com diâmetro 4 m (±0,5) e 7 m (±1) na Suprema; Suprema claramente maior que a Especial.
- Tempos: acúmulo 0,6 s e 1,0 s (±0,1); voo ≈ 18 m/s e máx. 16 m; luz ≤ 0,3 s; tudo extinto em ≤ 3,5 s sem restos.
- Desintegração: sobe de baixo para cima, borda roxa visível, cinzas sobem; 1,4 s (±0,2).
- Marca no chão acompanha o relevo; coop: convidado vê o mesmo visual, dano só no anfitrião.
- Performance: dentro de PERFORMANCE_RULES (≤ 64 / ≤ 150 partículas, ≤ 2 luzes, sem SCREEN_TEXTURE).
