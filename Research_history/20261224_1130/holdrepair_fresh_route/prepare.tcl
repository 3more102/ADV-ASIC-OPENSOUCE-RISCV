set_thread_count 2
foreach f [lsort [glob multiVT/lib/NLDM/*]] {read_liberty $f}
read_lef multiVT/lef/asap7_tech_1x_201209.lef
read_lef rvt_platform/lef/asap7sc7p5t_28_R_1x_220121a.lef
read_lef multiVT/lef/asap7sc7p5t_28_L_1x_220121a.lef
read_lef multiVT/lef/asap7sc7p5t_28_SL_1x_220121a.lef
read_def unrouted.def
read_sdc flow.sdc
create_clock -name clk -period [expr {1e6/2200}] [get_ports clk]
set_clock_uncertainty 50 [get_clocks clk]
set_propagated_clock [all_clocks]
source multiVT/setRC.tcl
set_global_routing_layer_adjustment M2-M7 0.25
set_routing_layers -signal M2-M7 -clock M4-M7
detailed_placement
check_placement -verbose
write_db placed.odb
write_def placed.def
write_verilog placed.v
global_route -allow_congestion
estimate_parasitics -global_routing
report_worst_slack -max -digits 6
report_worst_slack -min -digits 6
report_tns -digits 6
write_guides global.guide
write_db global.odb
exit
