#!/bin/bash
set -e
cd "$(dirname "$0")"
export SRC=$PWD/speed_eco PDK_DIR="${PDK_DIR:-$HOME/my_lab/lib/pdk45}" INNOVUS_EXIT=1
mkdir "$1"
cd "$1"
export PROJECT_DIR=$PWD
cp -r "$SRC"/{constraints,rtl,scripts} .
mkdir -p db logs reports/pnr outputs/pnr
cp -r "$SRC"/outputs/syn outputs/
cat >eco.tcl <<'TCL'
source $env(SRC)/db/07_final.enc
set BASE_DIR $env(PROJECT_DIR)
set PDK_DIR $env(PDK_DIR)
set LIB_ROOT "$PDK_DIR/gsclib045_svt_v4.8"
setMultiCpuUsage -localCpu 2
update_constraint_mode -name func_mode -sdc_files [list $BASE_DIR/../../results/v3_1ghz/outputs/pnr/1000.sdc]
set_analysis_view -setup {view_setup} -hold {view_hold}
setAnalysisMode -analysisType onChipVariation -cppr both
defIn $BASE_DIR/../via2.def
TCL
sed -n '/^clearDrc/,$p' scripts/01_innovus_pnr.tcl >>eco.tcl
innovus -no_gui -init eco.tcl -log logs/eco.log >logs/pnr.out 2>&1
test -s outputs/pnr/picorv32.gds
echo DONE
