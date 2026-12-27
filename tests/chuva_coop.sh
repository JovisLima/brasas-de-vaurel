#!/usr/bin/env bash
# A vila na chuva no coop: anfitrião e convidado na mesma máquina (127.0.0.1). Leva uns 4 minutos.
# Uso: tests/chuva_coop.sh <godot> [pasta dos registros]
G=${1:-godot}
D=${2:-/tmp}
cd "$(dirname "$0")/.."
PAPEL=anfitriao $G --headless --path . res://tests/chuva_coop.tscn > "$D/chuva_host.txt" 2>&1 &
HOST=$!
PAPEL=convidado $G --headless --path . res://tests/chuva_coop.tscn > "$D/chuva_cliente.txt" 2>&1
CLI=$?
wait $HOST
HST=$?
grep -hE "ok   \[|FALHA|CHUVA|um dentro|SCRIPT ERROR" "$D/chuva_host.txt" "$D/chuva_cliente.txt"
if [ $CLI -ne 0 ] || [ $HST -ne 0 ] || grep -q "SCRIPT ERROR" "$D/chuva_host.txt" "$D/chuva_cliente.txt"; then exit 1; fi
