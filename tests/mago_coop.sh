#!/usr/bin/env bash
# O Mago no coop: anfitrião e convidado na mesma máquina (127.0.0.1), os dois de cajado. Leva uns 2 minutos.
# Uso: tests/mago_coop.sh <godot> [pasta dos registros]
G=${1:-godot}
D=${2:-/tmp}
cd "$(dirname "$0")/.."
PAPEL=anfitriao $G --headless --path . res://tests/mago_coop.tscn > "$D/mago_host.txt" 2>&1 &
HOST=$!
PAPEL=convidado $G --headless --path . res://tests/mago_coop.tscn > "$D/mago_cliente.txt" 2>&1
CLI=$?
wait $HOST
HST=$?
grep -hE "ok   \[|FALHA|MAGO COOP|SCRIPT ERROR" "$D/mago_host.txt" "$D/mago_cliente.txt"
if [ $CLI -ne 0 ] || [ $HST -ne 0 ] || grep -q "SCRIPT ERROR" "$D/mago_host.txt" "$D/mago_cliente.txt"; then exit 1; fi
