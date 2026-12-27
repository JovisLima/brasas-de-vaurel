#!/usr/bin/env bash
# O Bardo no coop: anfitrião e convidado na mesma máquina (127.0.0.1). Leva uns 2 minutos.
# Uso: tests/bardo_coop.sh <godot> [pasta dos registros]
G=${1:-godot}
D=${2:-/tmp}
cd "$(dirname "$0")/.."
PAPEL=anfitriao $G --headless --path . res://tests/bardo_coop.tscn > "$D/bardo_host.txt" 2>&1 &
HOST=$!
PAPEL=convidado $G --headless --path . res://tests/bardo_coop.tscn > "$D/bardo_cliente.txt" 2>&1
CLI=$?
wait $HOST
HST=$?
grep -hE "ok   \[|FALHA|BARDO|SCRIPT ERROR" "$D/bardo_host.txt" "$D/bardo_cliente.txt"
if [ $CLI -ne 0 ] || [ $HST -ne 0 ] || grep -q "SCRIPT ERROR" "$D/bardo_host.txt" "$D/bardo_cliente.txt"; then exit 1; fi
