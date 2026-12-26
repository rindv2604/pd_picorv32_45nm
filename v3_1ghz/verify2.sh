#!/bin/bash
set -e
cd "$(dirname "$0")"
export PDK_DIR="${PDK_DIR:-$HOME/my_lab/lib/pdk45}"
lib=$PDK_DIR/gsclib045_svt_v4.8
deck=$PDK_DIR/gpdk045_v_6_0/pvs
gds=$(realpath "$1")
net=$(realpath "$3")
mkdir "$2"
cd "$2"
sha256sum "$gds" "$net" > inputs.sha256
mkdir drc lvs
cd drc
pegasus -drc -run_dir . -ui_data -gds "$gds" -top_cell picorv32 "$deck/pvlDRC.rul" >run.log 2>&1 || { tail -10 run.log; exit 1; }
grep -E "Total DRC|Total Result +[1-9]" result.sum || true
cd ../lvs
for cell in gsclib045 gsclib045_hvt gsclib045_lvt; do echo ".INCLUDE \"$lib/$cell/cdl/$cell.cdl\"" >>cells.cdl; done
pegasus -lvs -run_dir . -ui_data -top_cell picorv32 -source_top_cell picorv32 -source_verilog "$net" -source_cdl "$PWD/cells.cdl" -gds "$gds" "$deck/pvlLVS.rul" >run.log 2>&1 || { tail -10 run.log; exit 1; }
grep 'Run Result' run.log

grep -Eq 'Total DRC Results +: 0 ' ../drc/result.sum && grep -Eq 'Run Result +: +MATCH' run.log
