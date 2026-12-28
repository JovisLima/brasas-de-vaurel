#!/usr/bin/env bash
# A ronda dos vigias no coop: anfitrião e convidado na mesma máquina (127.0.0.1). Leva uns 3 minutos.
# Uso: tests/patrulha_coop.sh <godot> [pasta dos registros]
G=${1:-godot}
D=${2:-/tmp}
cd "$(dirname "$0")/.."
PAPEL=anfitriao $G --headless --path . res://tests/patrulha_coop.tscn > "$D/patrulha_host.txt" 2>&1 &
HOST=$!
PAPEL=convidado $G --headless --path . res://tests/patrulha_coop.tscn > "$D/patrulha_cliente.txt" 2>&1
CLI=$?
wait $HOST
HST=$?
grep -hE "ok   \[|FALHA|RONDA|SCRIPT ERROR" "$D/patrulha_host.txt" "$D/patrulha_cliente.txt"
if [ $CLI -ne 0 ] || [ $HST -ne 0 ] || grep -q "SCRIPT ERROR" "$D/patrulha_host.txt" "$D/patrulha_cliente.txt"; then exit 1; fi
