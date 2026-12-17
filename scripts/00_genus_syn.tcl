# scripts/00_genus_syn.tcl (Genus 23.1 Legacy UI)
# Run: genus -legacy_ui -f scripts/00_genus_syn.tcl -log logs/genus.log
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

file mkdir "$BASE_DIR/outputs/syn" "$BASE_DIR/reports/syn" "$BASE_DIR/logs"

set SLOW_LIB  "$PDK_DIR/gsclib045_svt_v4.8/gsclib045/timing/slow_vdd1v0_basicCells.lib"
set TECH_LEF  "$PDK_DIR/gsclib045_svt_v4.8/gsclib045/lef/gsclib045_tech.lef"
set MACRO_LEF "$PDK_DIR/gsclib045_svt_v4.8/gsclib045/lef/gsclib045_macro.lef"
set QRC_TECH  "$PDK_DIR/gsclib045_svt_v4.8/gsclib045/qrc/qx/gpdk045.tch"

set_attribute max_cpus_per_server 4 /
set_attribute information_level 2 /

# 1. Timing + physical library
set_attribute library $SLOW_LIB /
set_attribute lef_library [list $TECH_LEF $MACRO_LEF] /
set_attribute qrc_tech_file $QRC_TECH /

# 2. Read RTL & elaborate top picorv32
read_hdl -v2001 "$BASE_DIR/rtl/picorv32.v"
elaborate picorv32
check_design -unresolved

# 3. Read SDC & lint check (Legacy UI)
read_sdc "$BASE_DIR/constraints/picorv32.sdc"
report timing -lint > "$BASE_DIR/reports/syn/timing_lint.rpt"

# 4. Synthesis (Genus 23.1 -legacy_ui requires syn_gen / syn_map / syn_opt)
set_attribute syn_generic_effort medium /
set_attribute syn_map_effort     high /
set_attribute syn_opt_effort     high /
set_attribute remove_assigns     true /

syn_gen
syn_map
syn_opt

# 5. Clean Verilog naming for Innovus
change_names -verilog

# 6. Write outputs & reports
write_hdl > "$BASE_DIR/outputs/syn/picorv32_syn.v"
write_sdc > "$BASE_DIR/outputs/syn/picorv32_syn.sdc"

report timing -num_paths 10 > "$BASE_DIR/reports/syn/timing.rpt"
report area                 > "$BASE_DIR/reports/syn/area.rpt"
report gates                > "$BASE_DIR/reports/syn/gates.rpt"
report power                > "$BASE_DIR/reports/syn/power.rpt"
report qor                  > "$BASE_DIR/reports/syn/qor.rpt"

exit
