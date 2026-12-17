#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$(readlink -f "$0")")"

if ! command -v innovus >/dev/null 2>&1; then
    echo "[ERROR] Khong tim thay 'innovus'. Hay chay lenh 'start' trong terminal truoc!"
    exit 1
fi

if [[ ! -f outputs/syn/picorv32_syn.v || ! -f outputs/syn/picorv32_syn.sdc ]]; then
    echo "[ERROR] Chua co outputs/syn/picorv32_syn.{v,sdc}. Hay chay ./run_syn.sh truoc!"
    exit 1
fi

mkdir -p outputs/pnr reports/pnr db logs
export PROJECT_DIR="$(pwd)"
export PDK_DIR="${PDK_DIR:-/home/rindv/my_lab/lib/pdk45}"
export INNOVUS_EXIT=1

echo "=== Running Innovus 23.1 Legacy UI P&R (Batch Mode) ==="
innovus -no_gui -init scripts/01_innovus_pnr.tcl -log logs/innovus.log -cmd logs/innovus.cmd

./check_results.sh
