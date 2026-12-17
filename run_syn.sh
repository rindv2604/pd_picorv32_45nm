#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$(readlink -f "$0")")"

if ! command -v genus >/dev/null 2>&1; then
    echo "[ERROR] Khong tim thay 'genus'. Hay chay lenh 'start' trong terminal truoc!"
    exit 1
fi

mkdir -p outputs/syn reports/syn logs
export PROJECT_DIR="$(pwd)"
export PDK_DIR="${PDK_DIR:-/home/rindv/my_lab/lib/pdk45}"

echo "=== Running Genus 23.1 Legacy UI Synthesis (top: picorv32) ==="
genus -legacy_ui -f scripts/00_genus_syn.tcl -log logs/genus.log

echo "=== Synthesis QoR Summary ==="
cat reports/syn/qor.rpt
ls -lh outputs/syn/
