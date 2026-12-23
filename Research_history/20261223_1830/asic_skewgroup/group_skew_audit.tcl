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
puts "PATH controlclone__13474_ to min"
report_checks -to [get_pins controlclone__13474_/D] -path_delay min -format full_clock_expanded -digits 6
puts "PATH controlclone__13474_ to max"
report_checks -to [get_pins controlclone__13474_/D] -path_delay max -format full_clock_expanded -digits 6
puts "PATH controlclone__13474_ from min"
report_checks -from [get_pins controlclone__13474_/Q] -path_delay min -format full_clock_expanded -digits 6
puts "PATH controlclone__13474_ from max"
report_checks -from [get_pins controlclone__13474_/Q] -path_delay max -format full_clock_expanded -digits 6
puts "PATH _12919_ to min"
report_checks -to [get_pins _12919_/D] -path_delay min -format full_clock_expanded -digits 6
puts "PATH _12919_ to max"
report_checks -to [get_pins _12919_/D] -path_delay max -format full_clock_expanded -digits 6
puts "PATH _12919_ from min"
report_checks -from [get_pins _12919_/Q] -path_delay min -format full_clock_expanded -digits 6
puts "PATH _12919_ from max"
report_checks -from [get_pins _12919_/Q] -path_delay max -format full_clock_expanded -digits 6
puts "PATH _12918_ to min"
report_checks -to [get_pins _12918_/D] -path_delay min -format full_clock_expanded -digits 6
puts "PATH _12918_ to max"
report_checks -to [get_pins _12918_/D] -path_delay max -format full_clock_expanded -digits 6
puts "PATH _12918_ from min"
report_checks -from [get_pins _12918_/Q] -path_delay min -format full_clock_expanded -digits 6
puts "PATH _12918_ from max"
report_checks -from [get_pins _12918_/Q] -path_delay max -format full_clock_expanded -digits 6
puts "PATH _13450_ to min"
report_checks -to [get_pins _13450_/D] -path_delay min -format full_clock_expanded -digits 6
puts "PATH _13450_ to max"
report_checks -to [get_pins _13450_/D] -path_delay max -format full_clock_expanded -digits 6
puts "PATH _13450_ from min"
report_checks -from [get_pins _13450_/Q] -path_delay min -format full_clock_expanded -digits 6
puts "PATH _13450_ from max"
report_checks -from [get_pins _13450_/Q] -path_delay max -format full_clock_expanded -digits 6
puts "PATH _13498_ to min"
report_checks -to [get_pins _13498_/D] -path_delay min -format full_clock_expanded -digits 6
puts "PATH _13498_ to max"
report_checks -to [get_pins _13498_/D] -path_delay max -format full_clock_expanded -digits 6
puts "PATH _13498_ from min"
report_checks -from [get_pins _13498_/Q] -path_delay min -format full_clock_expanded -digits 6
puts "PATH _13498_ from max"
report_checks -from [get_pins _13498_/Q] -path_delay max -format full_clock_expanded -digits 6
puts "PATH _13490_ to min"
report_checks -to [get_pins _13490_/D] -path_delay min -format full_clock_expanded -digits 6
puts "PATH _13490_ to max"
report_checks -to [get_pins _13490_/D] -path_delay max -format full_clock_expanded -digits 6
puts "PATH _13490_ from min"
report_checks -from [get_pins _13490_/Q] -path_delay min -format full_clock_expanded -digits 6
puts "PATH _13490_ from max"
report_checks -from [get_pins _13490_/Q] -path_delay max -format full_clock_expanded -digits 6
puts "PATH _13464_ to min"
report_checks -to [get_pins _13464_/D] -path_delay min -format full_clock_expanded -digits 6
puts "PATH _13464_ to max"
report_checks -to [get_pins _13464_/D] -path_delay max -format full_clock_expanded -digits 6
puts "PATH _13464_ from min"
report_checks -from [get_pins _13464_/Q] -path_delay min -format full_clock_expanded -digits 6
puts "PATH _13464_ from max"
report_checks -from [get_pins _13464_/Q] -path_delay max -format full_clock_expanded -digits 6
puts "PATH _13472_ to min"
report_checks -to [get_pins _13472_/D] -path_delay min -format full_clock_expanded -digits 6
puts "PATH _13472_ to max"
report_checks -to [get_pins _13472_/D] -path_delay max -format full_clock_expanded -digits 6
puts "PATH _13472_ from min"
report_checks -from [get_pins _13472_/Q] -path_delay min -format full_clock_expanded -digits 6
puts "PATH _13472_ from max"
report_checks -from [get_pins _13472_/Q] -path_delay max -format full_clock_expanded -digits 6
puts "PATH _13466_ to min"
report_checks -to [get_pins _13466_/D] -path_delay min -format full_clock_expanded -digits 6
puts "PATH _13466_ to max"
report_checks -to [get_pins _13466_/D] -path_delay max -format full_clock_expanded -digits 6
puts "PATH _13466_ from min"
report_checks -from [get_pins _13466_/Q] -path_delay min -format full_clock_expanded -digits 6
puts "PATH _13466_ from max"
report_checks -from [get_pins _13466_/Q] -path_delay max -format full_clock_expanded -digits 6
puts "PATH _14726_ to min"
report_checks -to [get_pins _14726_/D] -path_delay min -format full_clock_expanded -digits 6
puts "PATH _14726_ to max"
report_checks -to [get_pins _14726_/D] -path_delay max -format full_clock_expanded -digits 6
puts "PATH _14726_ from min"
report_checks -from [get_pins _14726_/Q] -path_delay min -format full_clock_expanded -digits 6
puts "PATH _14726_ from max"
report_checks -from [get_pins _14726_/Q] -path_delay max -format full_clock_expanded -digits 6
puts "PATH _14706_ to min"
report_checks -to [get_pins _14706_/D] -path_delay min -format full_clock_expanded -digits 6
puts "PATH _14706_ to max"
report_checks -to [get_pins _14706_/D] -path_delay max -format full_clock_expanded -digits 6
puts "PATH _14706_ from min"
report_checks -from [get_pins _14706_/Q] -path_delay min -format full_clock_expanded -digits 6
puts "PATH _14706_ from max"
report_checks -from [get_pins _14706_/Q] -path_delay max -format full_clock_expanded -digits 6
puts "PATH _13782_ to min"
report_checks -to [get_pins _13782_/D] -path_delay min -format full_clock_expanded -digits 6
puts "PATH _13782_ to max"
report_checks -to [get_pins _13782_/D] -path_delay max -format full_clock_expanded -digits 6
puts "PATH _13782_ from min"
report_checks -from [get_pins _13782_/Q] -path_delay min -format full_clock_expanded -digits 6
puts "PATH _13782_ from max"
report_checks -from [get_pins _13782_/Q] -path_delay max -format full_clock_expanded -digits 6
puts "PATH _13787_ to min"
report_checks -to [get_pins _13787_/D] -path_delay min -format full_clock_expanded -digits 6
puts "PATH _13787_ to max"
report_checks -to [get_pins _13787_/D] -path_delay max -format full_clock_expanded -digits 6
puts "PATH _13787_ from min"
report_checks -from [get_pins _13787_/Q] -path_delay min -format full_clock_expanded -digits 6
puts "PATH _13787_ from max"
report_checks -from [get_pins _13787_/Q] -path_delay max -format full_clock_expanded -digits 6
puts "PATH _12502_ to min"
report_checks -to [get_pins _12502_/D] -path_delay min -format full_clock_expanded -digits 6
puts "PATH _12502_ to max"
report_checks -to [get_pins _12502_/D] -path_delay max -format full_clock_expanded -digits 6
puts "PATH _12502_ from min"
report_checks -from [get_pins _12502_/Q] -path_delay min -format full_clock_expanded -digits 6
puts "PATH _12502_ from max"
report_checks -from [get_pins _12502_/Q] -path_delay max -format full_clock_expanded -digits 6
puts "PATH _12503_ to min"
report_checks -to [get_pins _12503_/D] -path_delay min -format full_clock_expanded -digits 6
puts "PATH _12503_ to max"
report_checks -to [get_pins _12503_/D] -path_delay max -format full_clock_expanded -digits 6
puts "PATH _12503_ from min"
report_checks -from [get_pins _12503_/Q] -path_delay min -format full_clock_expanded -digits 6
puts "PATH _12503_ from max"
report_checks -from [get_pins _12503_/Q] -path_delay max -format full_clock_expanded -digits 6
exit
