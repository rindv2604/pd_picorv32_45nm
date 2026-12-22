if {[info exists env(PROJECT_DIR)] && $env(PROJECT_DIR) ne ""} { set BASE_DIR $env(PROJECT_DIR) } else { set BASE_DIR [pwd] }
if {[info exists env(PDK_DIR)] && $env(PDK_DIR) ne ""}         { set PDK_DIR  $env(PDK_DIR)     } else { set PDK_DIR "/home/rindv/my_lab/lib/pdk45" }

file mkdir "$BASE_DIR/outputs/syn" "$BASE_DIR/reports/syn" "$BASE_DIR/logs"

set LIB_ROOT "$PDK_DIR/gsclib045_svt_v4.8"
set SLOW_LIBS [list \
    "$LIB_ROOT/gsclib045/timing/slow_vdd1v0_basicCells.lib" \
    "$LIB_ROOT/gsclib045_hvt/timing/slow_vdd1v0_basicCells_hvt.lib" \
    "$LIB_ROOT/gsclib045_lvt/timing/slow_vdd1v0_basicCells_lvt.lib" \
]
set LEF_FILES [list \
    "$LIB_ROOT/gsclib045/lef/gsclib045_tech.lef" \
    "$LIB_ROOT/gsclib045/lef/gsclib045_macro.lef" \
    "$LIB_ROOT/gsclib045_hvt/lef/gsclib045_hvt_macro.lef" \
    "$LIB_ROOT/gsclib045_lvt/lef/gsclib045_lvt_macro.lef" \
]
set QRC_TECH "$LIB_ROOT/gsclib045/qrc/qx/gpdk045.tch"

set_attribute max_cpus_per_server 4 /
set_attribute information_level 2 /
set_attribute library $SLOW_LIBS /
set_attribute lef_library $LEF_FILES /
set_attribute qrc_tech_file $QRC_TECH /

# Bt Clock Gating trc khi elaborate
set_attribute lp_insert_clock_gating true /

read_hdl -v2001 "$BASE_DIR/rtl/picorv32.v"
elaborate picorv32
check_design -unresolved

# Cu hình Clock Gating + Ti u Leakage (t đy non-critical sang HVT)
set_attribute lp_clock_gating_min_flops 4 /designs/picorv32
set_attribute max_leakage_power 0 /designs/picorv32

read_sdc "$BASE_DIR/constraints/picorv32.sdc"
report timing -lint > "$BASE_DIR/reports/syn/timing_lint.rpt"

set_attribute syn_generic_effort high /
set_attribute syn_map_effort     high /
set_attribute syn_opt_effort     high /
set_attribute remove_assigns     true /

syn_gen
syn_map
syn_opt

change_names -verilog

write_hdl > "$BASE_DIR/outputs/syn/picorv32_syn.v"
write_sdc > "$BASE_DIR/outputs/syn/picorv32_syn.sdc"

report timing -num_paths 10 > "$BASE_DIR/reports/syn/timing.rpt"
report area                 > "$BASE_DIR/reports/syn/area.rpt"
report gates                > "$BASE_DIR/reports/syn/gates.rpt"
report power                > "$BASE_DIR/reports/syn/power.rpt"
report clock_gating         > "$BASE_DIR/reports/syn/clock_gating.rpt"
report qor                  > "$BASE_DIR/reports/syn/qor.rpt"

exit
