#!/usr/bin/env bash
# Hook PreToolUse (Bash) do Brasas VFX Studio: verificação determinística, sem IA e sem ler o projeto.
# Bloqueia (exit 2) comandos que o usuário exige autorizar antes: force push, push direto na main, merge de PR sem testes passando,
# reset/clean destrutivo e remoção de assets originais. A mensagem volta para o Claude pedir OK.
entrada="$(cat)"
cmd="$(printf '%s' "$entrada" | tr '\n' ' ')"

bloquear() {
  echo "Bloqueado pelo hook de segurança: $1. Peça autorização explícita ao usuário antes." >&2
  exit 2
}

if printf '%s' "$cmd" | grep -Eq 'git[^"]*push[^&;|"]*(--force|--force-with-lease|[[:space:]]-f([[:space:]]|"|$)|[[:space:]]\+)'; then
  bloquear "force push"
fi
if printf '%s' "$cmd" | grep -Eq 'git[^"]*push[^&;|"]*([[:space:]:]|HEAD:)(main|master)([[:space:]]|"|$)'; then
  bloquear "push direto na main"
fi
# Merge de PR: liberado pelo usuário em 22/12/2026, só com os testes do GitHub passando no último commit.
# Na dúvida (sem resposta, sem teste, repositório não escrito por extenso) bloqueia. O tempo dos dois gh
# somado fica abaixo do limite do hook (5 s): estourar o limite deixaria o comando passar sem conferência.
if printf '%s' "$cmd" | grep -Eq 'pulls/[^/[:space:]]+/merge'; then
  alvos="$(printf '%s' "$cmd" | grep -Eo 'repos/[A-Za-z0-9_.-]+/[A-Za-z0-9_.-]+/pulls/[0-9]+/merge' | sort -u)"
  todos="$(printf '%s' "$cmd" | grep -Eo 'pulls/[^/[:space:]]+/merge' | sort -u | wc -l)"
  if [ "$todos" -ne 1 ] || [ "$(printf '%s\n' "$alvos" | grep -c .)" -ne 1 ]; then
    echo "Bloqueado pelo hook de segurança: faça um merge por comando, com repos/<dono>/<repositório>/pulls/<número>/merge por extenso." >&2
    exit 2
  fi
  pr="${alvos%/merge}"
  sha="$(timeout 2 gh api "$pr" --jq .head.sha 2>/dev/null)"
  testes=""
  if [ -n "$sha" ]; then
    testes="$(timeout 2 gh api "${pr%/pulls/*}/commits/$sha/check-runs?per_page=100" --jq '[.check_runs[] | if .status == "completed" then .conclusion else .status end] | unique | join(",")' 2>/dev/null)"
  fi
  if [ "$testes" != "success" ]; then
    echo "Bloqueado pelo hook de segurança: merge só com os testes do GitHub passando (estado: ${testes:-não consegui conferir}). Espere ou conserte os testes." >&2
    exit 2
  fi
fi
if printf '%s' "$cmd" | grep -Eq 'git[^"]*(reset[[:space:]]+--hard|clean[[:space:]]+-[a-zA-Z]*f)'; then
  bloquear "operação destrutiva do Git (reset --hard / clean -f)"
fi
if printf '%s' "$cmd" | grep -Eq '(^|[[:space:];&|"])(rm|git[[:space:]]+rm)[[:space:]][^&;|"]*assets/'; then
  bloquear "remoção de assets originais"
fi
exit 0
