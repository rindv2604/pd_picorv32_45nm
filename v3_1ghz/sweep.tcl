setMultiCpuUsage -localCpu 2
set root $env(PROJECT_DIR)
set dest [pwd]
set phase $env(STAGE)
if {$phase eq "postRoute"} {
 source $root/db/07_final.enc
 setAnalysisMode -analysisType onChipVariation -cppr both
 setExtractRCMode -engine postRoute -effortLevel medium
 extractRC
} else {
 source $root/scripts/picorv32.globals
 init_design
}
set fp [open $root/outputs/syn/picorv32_syn.sdc]
set template [read $fp]
close $fp
foreach mhz $env(FREQS) {
 set t [expr {1000.0/$mhz}]
 set sdc $dest/$mhz.sdc
 set f [open $sdc w]
 set nc 0
 set nio 0
 foreach line [split $template \n] {
  if {[string match "create_clock *" $line]} {
   incr nc
   puts $f [format {create_clock -name clk -period %.9f -waveform {0.0 %.9f} [get_ports clk]} $t [expr {$t/2}]]
   continue
  }
  if {[regexp {^set_(input|output)_delay } $line]} {
   incr nio [regsub -- {-max [0-9.eE+-]+ } $line [format "-max %.9f " [expr {$t*0.2}]] line]
  }
  if {[string match "set_driving_cell *" $line]} {regsub -- { -library [^ ]+} $line {} line}
  puts $f $line
 }
 if {$phase eq "postRoute"} { puts $f {set_propagated_clock [all_clocks]} }
 close $f
 if {$nc != 1 || $nio == 0} { error "SDC mismatch" }
 puts "POINT $mhz $t $nio"
 update_constraint_mode -name func_mode -sdc_files [list $sdc]
 set_analysis_view -setup {view_setup} -hold {view_hold}
 if {$mhz == 1000} {check_timing -verbose > $dest/check.rpt}
 timeDesign -$phase -outDir $dest/${mhz}_setup
 if {$phase eq "postRoute"} {
  timeDesign -postRoute -hold -outDir $dest/${mhz}_hold
 }
 if {$mhz == 1000 && $phase eq "postRoute"} {
  saveDesign $dest/verified_1GHz.enc
  report_power -outfile $dest/power_1GHz.rpt
  write_sdf -version 3.0 -precision 4 $dest/setup_1GHz.sdf -view view_setup
  write_sdf -version 3.0 -precision 4 $dest/hold_1GHz.sdf -view view_hold
 }
 puts "FINISHED $mhz"
}
puts "SWEEP_DONE"
exit
