#!/usr/bin/env bash
# Hook PreToolUse (Bash) do Brasas VFX Studio: verificação determinística, sem IA e sem ler o projeto.
# Bloqueia (exit 2) comandos que o usuário exige autorizar antes: force push, push/merge na main,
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
if printf '%s' "$cmd" | grep -Eq 'pulls/[0-9]+/merge'; then
  bloquear "merge de pull request"
fi
if printf '%s' "$cmd" | grep -Eq 'git[^"]*(reset[[:space:]]+--hard|clean[[:space:]]+-[a-zA-Z]*f)'; then
  bloquear "operação destrutiva do Git (reset --hard / clean -f)"
fi
if printf '%s' "$cmd" | grep -Eq '(^|[[:space:];&|"])(rm|git[[:space:]]+rm)[[:space:]][^&;|"]*assets/'; then
  bloquear "remoção de assets originais"
fi
exit 0
