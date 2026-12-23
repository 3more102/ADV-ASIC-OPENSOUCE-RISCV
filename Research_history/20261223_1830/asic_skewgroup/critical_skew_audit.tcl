set_thread_count 2
set platform $::env(PLATFORM)
read_liberty $platform/lib/NangateOpenCellLibrary_typical.lib
read_db carry1000.odb
source $platform/setRC.tcl
read_spef carry1000.spef
set freq 2040
create_clock -name clk -period [expr {1000.0/$freq}] [get_ports clk]
set_clock_uncertainty 0.050 [get_clocks clk]
set_input_delay -clock clk -max 0.20 [get_ports {reset instr_valid instr[*] mem_ready mem_rdata[*]}]
set_input_delay -clock clk -min 0.08 [get_ports {reset instr_valid instr[*] mem_ready mem_rdata[*]}]
set_output_delay -clock clk -max 0.20 [all_outputs]
set_output_delay -clock clk -min 0.08 [all_outputs]
set_load 0.01 [all_outputs]
set_propagated_clock [all_clocks]
puts "PATH _13330_ to min"
report_checks -to [get_pins _13330_/D] -path_delay min -format full_clock_expanded -digits 6
puts "PATH _13330_ to max"
report_checks -to [get_pins _13330_/D] -path_delay max -format full_clock_expanded -digits 6
puts "PATH _13330_ from min"
report_checks -from [get_pins _13330_/Q] -path_delay min -format full_clock_expanded -digits 6
puts "PATH _13330_ from max"
report_checks -from [get_pins _13330_/Q] -path_delay max -format full_clock_expanded -digits 6
puts "PATH dup__13473_ to min"
report_checks -to [get_pins dup__13473_/D] -path_delay min -format full_clock_expanded -digits 6
puts "PATH dup__13473_ to max"
report_checks -to [get_pins dup__13473_/D] -path_delay max -format full_clock_expanded -digits 6
puts "PATH dup__13473_ from min"
report_checks -from [get_pins dup__13473_/Q] -path_delay min -format full_clock_expanded -digits 6
puts "PATH dup__13473_ from max"
report_checks -from [get_pins dup__13473_/Q] -path_delay max -format full_clock_expanded -digits 6
puts "PATH _13331_ to min"
report_checks -to [get_pins _13331_/D] -path_delay min -format full_clock_expanded -digits 6
puts "PATH _13331_ to max"
report_checks -to [get_pins _13331_/D] -path_delay max -format full_clock_expanded -digits 6
puts "PATH _13331_ from min"
report_checks -from [get_pins _13331_/Q] -path_delay min -format full_clock_expanded -digits 6
puts "PATH _13331_ from max"
report_checks -from [get_pins _13331_/Q] -path_delay max -format full_clock_expanded -digits 6
puts "PATH _13329_ to min"
report_checks -to [get_pins _13329_/D] -path_delay min -format full_clock_expanded -digits 6
puts "PATH _13329_ to max"
report_checks -to [get_pins _13329_/D] -path_delay max -format full_clock_expanded -digits 6
puts "PATH _13329_ from min"
report_checks -from [get_pins _13329_/Q] -path_delay min -format full_clock_expanded -digits 6
puts "PATH _13329_ from max"
report_checks -from [get_pins _13329_/Q] -path_delay max -format full_clock_expanded -digits 6
exit
