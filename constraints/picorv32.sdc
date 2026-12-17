# constraints/picorv32.sdc
set sdc_version 2.0
current_design picorv32

# 5.0 ns = 200 MHz (thong flow sach truoc, sau do co the siet xuong 3.0 / 2.5 ns)
set CLK_PERIOD 5.0
create_clock -name clk -period $CLK_PERIOD [get_ports clk]

set_clock_uncertainty -setup 0.20 [get_clocks clk]
set_clock_uncertainty -hold  0.05 [get_clocks clk]
set_clock_transition 0.10 [get_clocks clk]

set all_in_no_clk [remove_from_collection [all_inputs] [get_ports clk]]
set_input_delay  -max [expr {0.20 * $CLK_PERIOD}] -clock clk $all_in_no_clk
set_input_delay  -min 0.10                       -clock clk $all_in_no_clk

set_output_delay -max [expr {0.20 * $CLK_PERIOD}] -clock clk [all_outputs]
set_output_delay -min 0.05                       -clock clk [all_outputs]

set_driving_cell -lib_cell BUFX4 -pin Y $all_in_no_clk
set_load 0.02 [all_outputs]

set_max_transition 0.35 [current_design]
set_max_fanout     16   [current_design]
