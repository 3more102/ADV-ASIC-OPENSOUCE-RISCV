set_thread_count 3
set plat [file normalize platform]
foreach f [lsort [glob $plat/lib/NLDM/*]] {read_liberty $f}
read_db /tmp/asap7_pcclone_fresh/global_after_repair.odb
read_sdc flow_1900.sdc
create_clock -name clk -period [expr {1e6/2347}] [get_ports clk]
set_clock_uncertainty 50 [get_clocks clk]
source $plat/setRC.tcl
set_propagated_clock [all_clocks]
set_placement_padding -global -left 1 -right 1
detailed_placement
check_placement -verbose
set_global_routing_layer_adjustment M2-M7 0.25
set_routing_layers -signal M2-M7 -clock M4-M7
global_route
estimate_parasitics -global_routing
report_worst_slack -max -digits 6
report_worst_slack -min -digits 6
report_tns -digits 6
write_db padded.global.odb
write_verilog padded.global.v
exit
