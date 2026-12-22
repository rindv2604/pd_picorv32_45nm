#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$(readlink -f "$0")")"
command -v genus >/dev/null 2>&1 || { echo "[ERROR] Chay 'csh' va 'source ~/.ddi23_setup.csh' truoc!"; exit 1; }
mkdir -p logs
export PROJECT_DIR="$(pwd)"
export PDK_DIR="${PDK_DIR:-/home/rindv/my_lab/lib/pdk45}"
genus -legacy_ui -f scripts/00_genus_syn.tcl -log logs/genus.log
cat reports/syn/qor.rpt
cat reports/syn/clock_gating.rpt
