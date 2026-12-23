set_thread_count 2
set platform $::env(PLATFORM)
read_liberty $platform/lib/NangateOpenCellLibrary_typical.lib
read_db carry1000.odb
source $platform/setRC.tcl
read_spef carry1000.spef
set freq 10000
create_clock -name clk -period [expr {1000.0/$freq}] [get_ports clk]
set_clock_uncertainty 0.050 [get_clocks clk]
set_input_delay -clock clk -max 0.20 [get_ports {reset instr_valid instr[*] mem_ready mem_rdata[*]}]
set_input_delay -clock clk -min 0.08 [get_ports {reset instr_valid instr[*] mem_ready mem_rdata[*]}]
set_output_delay -clock clk -max 0.20 [all_outputs]
set_output_delay -clock clk -min 0.08 [all_outputs]
set_load 0.01 [all_outputs]
set_propagated_clock [all_clocks]
puts "ELECTRICAL_VIOLATORS_BEGIN"
report_check_types -violators -max_slew -max_capacitance -min_pulse_width
puts "ELECTRICAL_VIOLATORS_END"
report_check_types -max_slew -max_capacitance -min_pulse_width -digits 6
puts "SETUP_PATH"
report_checks -path_delay max -format full_clock_expanded -digits 6
puts "HOLD_PATH"
report_checks -path_delay min -format full_clock_expanded -digits 6
exit
