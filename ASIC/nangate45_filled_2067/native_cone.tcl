set_thread_count 1
set platform $::env(PLATFORM)
read_liberty $platform/lib/NangateOpenCellLibrary_typical.lib
read_db carry1000.odb
source $platform/setRC.tcl
read_spef carry1000.spef
set freq 2067
create_clock -name clk -period [expr {1000.0/$freq}] [get_ports clk]
set_clock_uncertainty 0.050 [get_clocks clk]
set_input_delay -clock clk -max 0.20 [get_ports {reset instr_valid instr[*] mem_ready mem_rdata[*]}]
set_input_delay -clock clk -min 0.08 [get_ports {reset instr_valid instr[*] mem_ready mem_rdata[*]}]
set_output_delay -clock clk -max 0.20 [all_outputs]
set_output_delay -clock clk -min 0.08 [all_outputs]
set_load 0.01 [all_outputs]
set_propagated_clock [all_clocks]
display_timing_cone _13439_/Q -fanout
save_image -area {0 0 250 250} -width 1400 native_timing_cone.png
exit
