set_thread_count 1
set plat [file normalize multiVT]
foreach f [lsort [glob $plat/lib/NLDM/*]] {read_liberty $f}
read_db changed.odb
read_guides changed.guide
read_sdc flow.sdc
create_clock -name clk -period [expr {1e6/2230}] [get_ports clk]
set_clock_uncertainty 50 [get_clocks clk]
source $plat/setRC.tcl
set_propagated_clock [all_clocks]
set_routing_layers -signal M2-M7 -clock M4-M7
detailed_route -output_drc routed.drc -droute_end_iter 20 -or_seed 11 -verbose 1
write_db routed.odb
write_def routed.def
write_verilog routed.v
extract_parasitics -ext_model_file $plat/rcx_patterns.rules
write_spef routed.spef
read_spef routed.spef
report_worst_slack -max -digits 6;report_worst_slack -min -digits 6;report_tns -digits 6
exit
