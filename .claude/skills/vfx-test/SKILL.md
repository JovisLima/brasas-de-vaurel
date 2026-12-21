---
name: vfx-test
description: Testes visuais, funcionais e de desempenho de VFX no Brasas de Vaurel — comparar com o conceito, checar sincronia, coop, clipping e custo. Use depois de implementar ou alterar um efeito, ou quando pedirem para testar/validar um VFX.
---
# Testar VFX

Executor preferido: subagente **qa-engineer** (só lê e testa). Ajuste o tamanho do teste ao nível:

| Nível | Testes |
|---|---|
| LEVE | ler o diff; Godot headless `--import` + abrir a cena/rodar `tests/smoke_test.tscn` só se o script mudou; sem fotos |
| MÉDIO | + fotos do efeito (cena de teste existente ou nova em `tests/fotos_<slug>.tscn`), comparação com `docs/vfx/<slug>/conceito.md`, coop por leitura do sinal |
| COMPLETO | + `tests/coop.sh` quando a rede mudou, + `tests/desempenho.tscn` (Skill vfx-optimize) |

## Ambiente
- Godot não está instalado no container: baixar o binário portátil 4.6.x = instalar ferramenta → pedir OK ao usuário uma vez na sessão.
- Fotos: precisam de tela ou xvfb; `--rendering-driver opengl3`; salvar fora de `assets/`. Exemplo existente: `tests/fotos_efeitos.tscn` (campo em (0,0,100); não grava a conta do jogador).
- CI do GitHub roda `smoke_test` em todo PR; o teste coop do CI anda instável (passa localmente).

## Checklist
Silhueta · paleta · escala · intensidade · tempo de cada fase · sincronia com o golpe/dano · clipping (relevo, corpo, arma) · legível de dia e de noite · estilo fosco (sem cartoon) · coop (convidado vê o mesmo) · nada fica vivo depois do fim · erros no console.

## Relatório
Tabela curta item · ok/falha · evidência. Re-teste só o que falhou. Sem medição na RX 580, não afirmar 60 FPS.
