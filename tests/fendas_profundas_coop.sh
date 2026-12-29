#!/usr/bin/env bash
# As Fendas Profundas no coop: anfitrião e convidado na mesma máquina (127.0.0.1). Leva uns 3 minutos.
# Uso: tests/fendas_profundas_coop.sh <godot> [pasta dos registros]
G=${1:-godot}
D=${2:-/tmp}
cd "$(dirname "$0")/.."
PAPEL=anfitriao $G --headless --path . res://tests/fendas_profundas_coop.tscn > "$D/fundo_host.txt" 2>&1 &
HOST=$!
PAPEL=convidado $G --headless --path . res://tests/fendas_profundas_coop.tscn > "$D/fundo_cliente.txt" 2>&1
CLI=$?
wait $HOST
HST=$?
grep -hE "ok   \[|FALHA|FUNDO COOP|SCRIPT ERROR" "$D/fundo_host.txt" "$D/fundo_cliente.txt" | uniq
if [ $CLI -ne 0 ] || [ $HST -ne 0 ] || grep -q "SCRIPT ERROR" "$D/fundo_host.txt" "$D/fundo_cliente.txt"; then exit 1; fi
