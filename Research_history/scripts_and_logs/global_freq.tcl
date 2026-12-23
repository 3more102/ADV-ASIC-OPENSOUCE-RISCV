set_thread_count 2
set platform $::env(PLATFORM)
set mode $::env(MODE)
read_liberty $platform/lib/NangateOpenCellLibrary_typical.lib
read_db "$mode.global.odb"
source $platform/setRC.tcl
set_routing_layers -signal metal2-metal6 -clock metal3-metal6
global_route
estimate_parasitics -global_routing
foreach freq {300 330 350 375 400 425 450 475 500 525 550 575 600 625 650 675 700 750 800} {
 set period [expr {1000.0/$freq}]
 create_clock -name clk -period $period [get_ports clk]
 set_clock_uncertainty 0.050 [get_clocks clk]
 set_input_delay -clock clk -max 0.20 [get_ports {reset instr_valid instr[*] mem_ready mem_rdata[*]}]
 set_input_delay -clock clk -min 0.08 [get_ports {reset instr_valid instr[*] mem_ready mem_rdata[*]}]
 set_output_delay -clock clk -max 0.20 [all_outputs]
 set_output_delay -clock clk -min 0.08 [all_outputs]
 set_load 0.01 [all_outputs]
 set_propagated_clock [all_clocks]
 puts "FREQUENCY $freq"
 report_worst_slack -max -digits 6
 report_worst_slack -min -digits 6
 report_tns -digits 6
}
exit
