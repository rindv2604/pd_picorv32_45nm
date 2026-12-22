#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$(readlink -f "$0")")"
command -v innovus >/dev/null 2>&1 || { echo "[ERROR] Chay 'csh' va 'source ~/.ddi23_setup.csh' truoc!"; exit 1; }
mkdir -p logs
export PROJECT_DIR="$(pwd)"
export PDK_DIR="${PDK_DIR:-/home/rindv/my_lab/lib/pdk45}"
export INNOVUS_EXIT=1
innovus -no_gui -init scripts/01_innovus_pnr.tcl -log logs/innovus.log -cmd logs/innovus.cmd
./check_results.sh
