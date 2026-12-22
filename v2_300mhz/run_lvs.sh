#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$(readlink -f "$0")")"
command -v pegasus >/dev/null 2>&1 || { echo "[ERROR] Khong tim thay 'pegasus'!"; exit 1; }
PROJ="$(pwd)"
PDK_DIR="${PDK_DIR:-/home/rindv/my_lab/lib/pdk45}"
LIB_ROOT="$PDK_DIR/gsclib045_svt_v4.8"

mkdir -p reports
LVS_DIR="$(mktemp -d "$PROJ/reports/lvs.XXXXXX")"
cat << CDL > "$LVS_DIR"/gsclib045_allvt.cdl
.INCLUDE "$LIB_ROOT/gsclib045/cdl/gsclib045.cdl"
.INCLUDE "$LIB_ROOT/gsclib045_hvt/cdl/gsclib045_hvt.cdl"
.INCLUDE "$LIB_ROOT/gsclib045_lvt/cdl/gsclib045_lvt.cdl"
CDL

cd "$LVS_DIR"
pegasus -lvs \
    -run_dir . \
    -ui_data \
    -top_cell picorv32 \
    -source_top_cell picorv32 \
    -source_verilog "$PROJ/outputs/pnr/picorv32_lvs.v" \
    -source_cdl "$LVS_DIR/gsclib045_allvt.cdl" \
    -gds "${LVS_GDS:-$PROJ/outputs/pnr/picorv32.gds}" \
    "$PDK_DIR/gpdk045_v_6_0/pvs/pvlLVS.rul" \
    2>&1 | tee run_lvs.log

grep -Eq "Run Result[[:space:]]*:[[:space:]]*MATCH[[:space:]]" run_lvs.log
