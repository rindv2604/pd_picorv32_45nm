#!/bin/bash
set -e
cd "$(dirname "$0")"
export SRC=$PWD/ghz PDK_DIR="${PDK_DIR:-$HOME/my_lab/lib/pdk45}" INNOVUS_EXIT=1
mkdir "$1"
cd "$1"
export PROJECT_DIR=$PWD
cp -r "$SRC"/{constraints,rtl,scripts} .
mkdir -p db logs reports/pnr outputs/pnr
cp -r "$SRC"/outputs/syn outputs/
cat >eco.tcl <<'TCL'
source $env(SRC)/db/06_route.enc
set BASE_DIR $env(PROJECT_DIR)
set PDK_DIR $env(PDK_DIR)
set LIB_ROOT "$PDK_DIR/gsclib045_svt_v4.8"
setMultiCpuUsage -localCpu 3
setAnalysisMode -analysisType onChipVariation -cppr both
setExtractRCMode -engine postRoute -effortLevel medium
extractRC
setOptMode -setupTargetSlack 0.015 -holdTargetSlack 0.010 -fixCap true -fixTran true -fixFanoutLoad true
optDesign -postRoute -setup -outDir "$BASE_DIR/reports/pnr/eco_setup"
ecoRoute -fix_drc
TCL
sed -n '/^setFillerMode/,$p' scripts/01_innovus_pnr.tcl >>eco.tcl
innovus -no_gui -init eco.tcl -log logs/eco.log >logs/pnr.out 2>&1
test -s outputs/pnr/picorv32.gds
echo DONE
