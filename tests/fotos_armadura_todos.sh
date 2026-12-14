#!/bin/sh
# Fotos da armadura $2 (padrão couraca_ferro) em todos os ofícios do Tripo, na pasta $1.
for o in andarilho armadilheiro bardo batedor cacador curandeira fundidor sineiro; do
	xvfb-run -a -s "-screen 0 1280x720x24" godot --path . --rendering-driver opengl3 --resolution 900x900 res://tests/fotos_armadura.tscn -- "$1" "${2:-couraca_ferro}" $o
done
