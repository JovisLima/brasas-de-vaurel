#!/bin/sh
# Lote da segunda auditoria do estilo (15/12): acalma as cores da vila, das estradas e de miudezas.
# Uso: sh tools/acalmar_lote.sh <pasta com os .glb originais> <python com pygltflib/pillow/numpy>
# Escreve em assets/modelos/tripo/. Perfis em tools/acalmar_cor_glb.py.
ORIG=$1; PY=${2:-python3}
cd "$(dirname "$0")/.." || exit 1
for f in "$ORIG"/*.glb; do
	b=$(basename "$f" .glb)
	case $b in
	vil_sino_*) pf=sino ;;
	vil_forja|pr_fogueira|pr_fogareiro|est_braseiro|est_marco_brasa|est_lanterna_pedra|est_poste_lanterna|vil_torreta) pf=fogo ;;
	nat_pinheiro_pedreira|nat_arbusto) pf=folha_escura ;;
	nat_arvore7b) pf=folha_escura ;;
	nat_arvore7c) pf=folha_outono ;;
	vil_*|pr_*|est_*|nat_cogumelos|nat_flores|rec_sal_rosa|nat_coluna|rec_cristal_eco|pai_mesa_canion) pf=vila ;;
	nat_pinheiro_neve) pf=folha_escura ;;
	*) continue ;;
	esac
	"$PY" -I tools/acalmar_cor_glb.py $pf "$f" assets/modelos/tripo/$b.glb || echo "falhou: $b"
done
