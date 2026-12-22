# scripts/02_check_and_fix.tcl (Innovus 23.1 Legacy UI)
if {[info exists env(PROJECT_DIR)] && $env(PROJECT_DIR) ne ""} {
    set BASE_DIR $env(PROJECT_DIR)
} else {
    set BASE_DIR [pwd]
}

proc check_all_qor {{tag "check"}} {
    global BASE_DIR
    setExtractRCMode -engine postRoute -effortLevel medium
    extractRC
    timeDesign -postRoute       -outDir "$BASE_DIR/reports/pnr/${tag}_setup"
    timeDesign -postRoute -hold -outDir "$BASE_DIR/reports/pnr/${tag}_hold"
    report_timing -late  -max_paths 10 -path_type full_clock -net > "$BASE_DIR/reports/pnr/${tag}_worst_setup.rpt"
    report_timing -early -max_paths 10 -path_type full_clock -net > "$BASE_DIR/reports/pnr/${tag}_worst_hold.rpt"
    report_constraint -all_violators > "$BASE_DIR/reports/pnr/${tag}_drv.rpt"
    clearDrc
    verify_drc -limit 1000 -report "$BASE_DIR/reports/pnr/${tag}_drc.rpt"
    verifyConnectivity -type all -error 1000 -report "$BASE_DIR/reports/pnr/${tag}_conn.rpt"
    verifyProcessAntenna -reportfile "$BASE_DIR/reports/pnr/${tag}_antenna.rpt"
}

proc strip_fillers {} {
    deleteFiller -prefix FILL
}

proc add_fillers_back {} {
    setFillerMode -corePrefix FILL -core {FILL64 FILL32 FILL16 FILL8 FILL4 FILL2 FILL1}
    addFiller
}

proc fix_setup_pass {} {
    global BASE_DIR
    strip_fillers
    group_path -name reg2reg -from [all_registers] -to [all_registers]
    setPathGroupOptions reg2reg -effortLevel high -weight 5
    setDesignMode -flowEffort extreme
    setAnalysisMode -analysisType onChipVariation -cppr both
    setDelayCalMode -SIAware true
    optDesign -postRoute -drv      -outDir "$BASE_DIR/reports/pnr/fix_drv"
    optDesign -postRoute -incr     -outDir "$BASE_DIR/reports/pnr/fix_setup_incr"
    optDesign -postRoute -targeted -outDir "$BASE_DIR/reports/pnr/fix_setup_targeted"
    ecoRoute -fix_drc
    extractRC
    timeDesign -postRoute -outDir "$BASE_DIR/reports/pnr/after_fix_setup"
}

proc fix_hold_pass {{target_slack 0.03}} {
    global BASE_DIR
    strip_fillers
    setOptMode -holdFixingCells {DLY1X1 DLY2X1 DLY3X1 DLY4X1 DLY1X4 DLY2X4 DLY3X4 DLY4X4}
    setOptMode -holdTargetSlack $target_slack
    optDesign -postRoute -hold -incr -outDir "$BASE_DIR/reports/pnr/fix_hold_incr"
    optDesign -postRoute -drv        -outDir "$BASE_DIR/reports/pnr/fix_hold_drv"
    ecoRoute -fix_drc
    extractRC
    timeDesign -postRoute -hold -outDir "$BASE_DIR/reports/pnr/after_fix_hold"
}

proc fix_drc_pass {{aggressive 0}} {
    global BASE_DIR
    strip_fillers
    setNanoRouteMode -route_detail_fix_antenna true
    setNanoRouteMode -route_antenna_diode_insertion true
    setNanoRouteMode -route_antenna_cell_name ANTENNA
    if {$aggressive} {
        editDelete -regular_wire_with_drc
        routeDesign -globalDetail
    } else {
        ecoRoute -fix_drc
    }
    add_fillers_back
    clearDrc
    verify_drc -limit 1000 -report "$BASE_DIR/reports/pnr/after_fix_drc.rpt"
    verifyConnectivity -type all -error 1000 -report "$BASE_DIR/reports/pnr/after_fix_conn.rpt"
    verifyProcessAntenna -reportfile "$BASE_DIR/reports/pnr/after_fix_antenna.rpt"
}
