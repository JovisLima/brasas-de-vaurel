#!/usr/bin/env bash
# A quebra do Sino-Brasa no coop: anfitrião e convidado na mesma máquina (127.0.0.1), do lobby ao lobby. Uns 2 minutos.
# Uso: tests/queda_coop.sh <godot> [pasta dos registros]
G=${1:-godot}
D=${2:-/tmp}
cd "$(dirname "$0")/.."
PAPEL=anfitriao $G --headless --path . res://tests/queda_teste.tscn > "$D/queda_host.txt" 2>&1 &
HOST=$!
PAPEL=convidado $G --headless --path . res://tests/queda_teste.tscn > "$D/queda_cliente.txt" 2>&1
CLI=$?
wait $HOST
HST=$?
grep -hE "ok   |FALHA|QUEDA|SCRIPT ERROR" "$D/queda_host.txt" "$D/queda_cliente.txt"
if [ $CLI -ne 0 ] || [ $HST -ne 0 ] || grep -q "SCRIPT ERROR" "$D/queda_host.txt" "$D/queda_cliente.txt"; then exit 1; fi
