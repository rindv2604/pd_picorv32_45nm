#!/bin/bash
set -e
cd "$(dirname "$0")"
target=${1:-1000}
run=${2:-ghz}
mkdir "$run"
cp -r scripts rtl constraints "$run/"
cd "$run"
export PROJECT_DIR="$PWD" PDK_DIR="${PDK_DIR:-$HOME/my_lab/lib/pdk45}" INNOVUS_EXIT=1
mkdir logs
period=$(awk -v f="$target" 'BEGIN {printf "%.9f",1000/f}')
sed -i "s/^set CLK_PERIOD .*/set CLK_PERIOD $period/" constraints/picorv32.sdc
genus -legacy_ui -f scripts/00_genus_syn.tcl -log logs/genus.log > logs/syn.out 2>&1
test -s reports/syn/qor.rpt
if [[ "${3:-pnr}" == pnr ]]; then
 innovus -no_gui -init scripts/01_innovus_pnr.tcl -log logs/innovus.log > logs/pnr.out 2>&1
 test -s outputs/pnr/picorv32.gds
fi
echo DONE
