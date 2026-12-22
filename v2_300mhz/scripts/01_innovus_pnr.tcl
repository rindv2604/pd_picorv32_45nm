# scripts/01_innovus_pnr.tcl (Innovus 23.x Legacy UI - v2 PPA Optimized 300 MHz)
# Batch: INNOVUS_EXIT=1 innovus -no_gui -init scripts/01_innovus_pnr.tcl -log logs/innovus.log -cmd logs/innovus.cmd
# GUI:   innovus -init scripts/01_innovus_pnr.tcl -log logs/innovus.log -cmd logs/innovus.cmd
if {[info exists env(PROJECT_DIR)] && $env(PROJECT_DIR) ne ""} {
    set BASE_DIR $env(PROJECT_DIR)
} else {
    set BASE_DIR [pwd]
}
if {[info exists env(PDK_DIR)] && $env(PDK_DIR) ne ""} {
    set PDK_DIR $env(PDK_DIR)
} else {
    set PDK_DIR "/home/rindv/my_lab/lib/pdk45"
}
set LIB_ROOT "$PDK_DIR/gsclib045_svt_v4.8"

file mkdir "$BASE_DIR/outputs/pnr" "$BASE_DIR/reports/pnr" "$BASE_DIR/db" "$BASE_DIR/logs"

#===============================================================================
# STAGE 1: IMPORT & PPA MODE (flowEffort extreme + powerEffort high)
#===============================================================================
source "$BASE_DIR/scripts/picorv32.globals"
init_design

setMultiCpuUsage -localCpu 4
setDesignMode -process 45 -flowEffort extreme -powerEffort high -topRoutingLayer Metal7 -bottomRoutingLayer Metal2

checkDesign -all -outDir "$BASE_DIR/reports/pnr/01_check_design"
check_timing -verbose > "$BASE_DIR/reports/pnr/01_check_timing.rpt"
timeDesign -prePlace -outDir "$BASE_DIR/reports/pnr/01_timing_prePlace"
saveDesign "$BASE_DIR/db/01_init.enc"

#===============================================================================
# STAGE 2: COMPACT FLOORPLAN (util 0.68 vs 0.60 baseline) & PIN PLACEMENT
#===============================================================================
floorPlan -site CoreSite -r 1.0 0.68 10.0 10.0 10.0 10.0

# Metal3 = HORIZONTAL (Left/Right) | Metal4 = VERTICAL (Top/Bottom)
setPinAssignMode -pinEditInBatch true
editPin -fixOverlap 1 -spreadDirection clockwise -side LEFT   -layer Metal3 -spreadType SIDE \
    -pin {clk resetn trap mem_ready mem_valid mem_instr mem_rdata[*] mem_addr[*]}
editPin -fixOverlap 1 -spreadDirection clockwise -side RIGHT  -layer Metal3 -spreadType SIDE \
    -pin {mem_wdata[*] mem_wstrb[*] mem_la_read mem_la_write mem_la_addr[*] mem_la_wdata[*] mem_la_wstrb[*]}
editPin -fixOverlap 1 -spreadDirection clockwise -side TOP    -layer Metal4 -spreadType SIDE \
    -pin {pcpi_valid pcpi_insn[*] pcpi_rs1[*] pcpi_rs2[*] pcpi_wr pcpi_rd[*] pcpi_wait pcpi_ready}
editPin -fixOverlap 1 -spreadDirection clockwise -side BOTTOM -layer Metal4 -spreadType SIDE \
    -pin {irq[*] eoi[*] trace_valid trace_data[*]}
setPinAssignMode -pinEditInBatch false

checkPinAssignment
saveDesign "$BASE_DIR/db/02_floorplan.enc"

#===============================================================================
# STAGE 3: POWER PLANNING & SPECIAL ROUTE
#===============================================================================
clearGlobalNets
globalNetConnect VDD -type pgpin -pin VDD -inst *
globalNetConnect VSS -type pgpin -pin VSS -inst *
globalNetConnect VDD -type tiehi -inst *
globalNetConnect VSS -type tielo -inst *

# gsclib045_tech.lef: Metal9 = HORIZONTAL (top/bottom) | Metal8 = VERTICAL (left/right)
addRing -nets {VDD VSS} -type core_rings -follow core \
    -layer {top Metal9 bottom Metal9 left Metal8 right Metal8} \
    -width {top 2.0 bottom 2.0 left 2.0 right 2.0} \
    -spacing {top 1.0 bottom 1.0 left 1.0 right 1.0} \
    -offset {top 2.0 bottom 2.0 left 2.0 right 2.0} \
    -center 1

addStripe -nets {VDD VSS} -layer Metal8 -direction vertical \
    -width 1.5 -spacing 1.0 -set_to_set_distance 30 -start_offset 10
addStripe -nets {VDD VSS} -layer Metal9 -direction horizontal \
    -width 1.5 -spacing 1.0 -set_to_set_distance 30 -start_offset 10

sroute -connect { corePin floatingStripe } \
    -layerChangeRange { Metal1 Metal9 } \
    -blockPinTarget { nearestTarget } \
    -corePinTarget { firstAfterRowEnd } \
    -allowJogging 1 -crossoverViaLayerRange { Metal1 Metal9 } \
    -nets { VDD VSS } -allowLayerChange 1

verifyConnectivity -nets {VDD VSS} -type special -error 1000 -report "$BASE_DIR/reports/pnr/03_pg_conn.rpt"
verify_drc -limit 1000 -report "$BASE_DIR/reports/pnr/03_pg_drc.rpt"
saveDesign "$BASE_DIR/db/03_power.enc"

#===============================================================================
# STAGE 4: PLACEMENT & PRE-CTS PPA OPTIMIZATION
#===============================================================================
group_path -name reg2reg -from [all_registers] -to [all_registers]
setPathGroupOptions reg2reg -effortLevel high -weight 5
setPlaceMode -fp false -congEffort high -timingDriven 1 -clkGateAware 1
setOptMode -fixCap true -fixTran true -fixFanoutLoad true -opt_leakage_to_dynamic_ratio 0.5 -usefulSkew true

place_opt_design -out_dir "$BASE_DIR/reports/pnr/04_place_opt"

setTieHiLoMode -cell {TIEHI TIELO} -maxFanout 10 -maxDistance 20
addTieHiLo -cell {TIEHI TIELO} -prefix TIE

checkPlace "$BASE_DIR/reports/pnr/04_check_place.rpt"
reportCongestion -overflow > "$BASE_DIR/reports/pnr/04_congestion_preCTS.rpt"
timeDesign -preCTS -outDir "$BASE_DIR/reports/pnr/04_timing_preCTS"
saveDesign "$BASE_DIR/db/04_place.enc"

#===============================================================================
# STAGE 5: CTS (CCOpt + Useful Skew) & POST-CTS HOLD FIX
#===============================================================================
set_ccopt_property buffer_cells   {CLKBUFX2 CLKBUFX3 CLKBUFX4 CLKBUFX6 CLKBUFX8 CLKBUFX12 CLKBUFX16}
set_ccopt_property inverter_cells {CLKINVX2 CLKINVX3 CLKINVX4 CLKINVX6 CLKINVX8 CLKINVX12 CLKINVX16}
set_ccopt_property use_inverters  true
set_ccopt_property target_skew      0.06
set_ccopt_property target_max_trans 0.12
set_ccopt_property auto_limit_insertion_delay_factor 1.5

create_route_type -name CLK_TRUNK -top_preferred_layer Metal6 -bottom_preferred_layer Metal4
set_ccopt_property -net_type trunk route_type CLK_TRUNK

create_ccopt_clock_tree_spec -file "$BASE_DIR/reports/pnr/05_ccopt.spec"
source "$BASE_DIR/reports/pnr/05_ccopt.spec"

clock_opt_design

report_ccopt_clock_trees -file "$BASE_DIR/reports/pnr/05_ccopt_trees.rpt"
report_ccopt_skew_groups -file "$BASE_DIR/reports/pnr/05_ccopt_skew.rpt"

setOptMode -holdFixingCells {DLY1X1 DLY2X1 DLY3X1 DLY4X1 DLY1X4 DLY2X4 DLY3X4 DLY4X4}
setOptMode -holdTargetSlack 0.02

timeDesign -postCTS       -outDir "$BASE_DIR/reports/pnr/05_timing_postCTS_setup"
timeDesign -postCTS -hold -outDir "$BASE_DIR/reports/pnr/05_timing_postCTS_hold"
optDesign -postCTS -hold  -outDir "$BASE_DIR/reports/pnr/05_opt_postCTS_hold"
saveDesign "$BASE_DIR/db/05_cts.enc"

#===============================================================================
# STAGE 6: DETAIL ROUTING, POST-ROUTE TIMING + POWER RECLAIM + HOLD + DRV
#===============================================================================
setAnalysisMode -analysisType onChipVariation -cppr both

setNanoRouteMode -route_with_timing_driven true
setNanoRouteMode -route_with_si_driven true
setNanoRouteMode -route_detail_fix_antenna true
setNanoRouteMode -route_antenna_diode_insertion true
setNanoRouteMode -route_antenna_cell_name ANTENNA
setNanoRouteMode -route_detail_use_multi_cut_via_effort medium

routeDesign -globalDetail

setExtractRCMode -engine postRoute -effortLevel medium
extractRC

timeDesign -postRoute       -outDir "$BASE_DIR/reports/pnr/06_timing_postRoute_setup"
timeDesign -postRoute -hold -outDir "$BASE_DIR/reports/pnr/06_timing_postRoute_hold"

optDesign -postRoute       -outDir "$BASE_DIR/reports/pnr/06_opt_postRoute_setup"
optPower  -postRoute
optDesign -postRoute -hold -outDir "$BASE_DIR/reports/pnr/06_opt_postRoute_hold"
optDesign -postRoute -drv  -outDir "$BASE_DIR/reports/pnr/06_opt_postRoute_drv"
ecoRoute -fix_drc

saveDesign "$BASE_DIR/db/06_route.enc"

#===============================================================================
# STAGE 7: FILLER, FINAL VERIFY, EXTRACT RC, VT/POWER REPORT & LVS-CLEAN EXPORT
#===============================================================================
setFillerMode -corePrefix FILL -core {FILL64 FILL32 FILL16 FILL8 FILL4 FILL2 FILL1}
addFiller

clearDrc
verify_drc -limit 1000 -report "$BASE_DIR/reports/pnr/07_final_drc.rpt"
verifyConnectivity -type all -error 1000 -report "$BASE_DIR/reports/pnr/07_final_conn.rpt"
verifyProcessAntenna -reportfile "$BASE_DIR/reports/pnr/07_final_antenna.rpt"
summaryReport -outDir "$BASE_DIR/reports/pnr/07_summary"

# Fresh RC extraction immediately before final timing + power + rcOut/write_sdf
setExtractRCMode -engine postRoute -effortLevel medium
extractRC

timeDesign -postRoute       -outDir "$BASE_DIR/reports/pnr/07_final_setup"
timeDesign -postRoute -hold -outDir "$BASE_DIR/reports/pnr/07_final_hold"
report_power -outfile "$BASE_DIR/reports/pnr/07_final_power.rpt"

# Multi-Vt cell distribution summary (for PPA thesis table)
set all_cells [dbGet -e top.insts.cell.name]
set n_fill  [llength [lsearch -all -glob $all_cells "FILL*"]]
set n_hvt   [llength [lsearch -all -glob $all_cells "*HVT"]]
set n_lvt   [llength [lsearch -all -glob $all_cells "*LVT"]]
set n_logic [expr {[llength $all_cells] - $n_fill}]
set n_svt   [expr {$n_logic - $n_hvt - $n_lvt}]
set fp [open "$BASE_DIR/reports/pnr/07_vt_summary.rpt" w]
puts $fp "=== Multi-Vt Cell Breakdown (excluding $n_fill FILL cells) ==="
puts $fp [format "Total Logic Cells : %d (100.0%%)" $n_logic]
puts $fp [format "HVT Cells         : %d (%.1f%%)" $n_hvt [expr {100.0 * $n_hvt / $n_logic}]]
puts $fp [format "SVT Cells         : %d (%.1f%%)" $n_svt [expr {100.0 * $n_svt / $n_logic}]]
puts $fp [format "LVT Cells         : %d (%.1f%%)" $n_lvt [expr {100.0 * $n_lvt / $n_logic}]]
close $fp

rcOut -spef "$BASE_DIR/outputs/pnr/picorv32_max.spef" -view view_setup
rcOut -spef "$BASE_DIR/outputs/pnr/picorv32_min.spef" -view view_hold

write_sdf -version 3.0 -precision 4 "$BASE_DIR/outputs/pnr/picorv32_setup.sdf" -view view_setup
write_sdf -version 3.0 -precision 4 "$BASE_DIR/outputs/pnr/picorv32_hold.sdf"  -view view_hold

saveDesign "$BASE_DIR/db/07_final.enc"
saveNetlist "$BASE_DIR/outputs/pnr/picorv32_final.v"
saveNetlist "$BASE_DIR/outputs/pnr/picorv32_lvs.v" -phys -includePowerGround -excludeLeafCell \
    -excludeCellInst {FILL64 FILL32 FILL16 FILL8 FILL4 FILL2 FILL1}
defOut -floorplan -netlist -routing "$BASE_DIR/outputs/pnr/picorv32.def"

# Merge all 3 GDS libraries (SVT + HVT + LVT) for Pegasus LVS
streamOut "$BASE_DIR/outputs/pnr/picorv32.gds" \
    -mapFile "$PDK_DIR/gpdk045_v_6_0/soce/streamOut.map" \
    -merge [list \
        "$LIB_ROOT/gsclib045/gds/gsclib045.gds" \
        "$LIB_ROOT/gsclib045_hvt/gds/gsclib045_hvt.gds" \
        "$LIB_ROOT/gsclib045_lvt/gds/gsclib045_lvt.gds" \
    ] \
    -libName DesignLib -units 2000 -mode ALL

if {[info exists env(INNOVUS_EXIT)] && $env(INNOVUS_EXIT) == 1} {
    exit
}
