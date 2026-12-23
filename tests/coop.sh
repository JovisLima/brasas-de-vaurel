#!/usr/bin/env bash
# Teste do coop: um anfitrião e um convidado na mesma máquina (127.0.0.1).
# Uso: tests/coop.sh <godot>
G=${1:-godot}
cd "$(dirname "$0")/.."
$G --headless --path . res://tests/coop_host.tscn > coop_host.txt 2>&1 &
HOST=$!
$G --headless --path . res://tests/coop_cliente.tscn > coop_cliente.txt 2>&1
CLI=$?
wait $HOST
HST=$?
grep -hE "ok   \[|DOMA|FALHA|COOP|SCRIPT ERROR" coop_host.txt coop_cliente.txt
if [ $CLI -ne 0 ] || [ $HST -ne 0 ] || grep -q "SCRIPT ERROR" coop_host.txt coop_cliente.txt; then exit 1; fi
