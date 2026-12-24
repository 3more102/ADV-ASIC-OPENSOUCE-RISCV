set_thread_count 3
set plat [file normalize multiVT]
foreach f [lsort [glob $plat/lib/NLDM/*]] {read_liberty $f}
read_db imported.odb
read_guides fresh_input.guide
read_sdc flow.sdc
create_clock -name clk -period [expr {1e6/2537}] [get_ports clk]
set_clock_uncertainty 50 [get_clocks clk]
set_propagated_clock [all_clocks]
source $plat/setRC.tcl
set_routing_layers -signal M2-M7 -clock M4-M7
detailed_route -output_drc routed.drc -droute_end_iter 20 -or_seed 11 -verbose 1
write_db routed.odb
write_def routed.def
write_verilog routed.v
extract_parasitics -ext_model_file $plat/rcx_patterns.rules
write_spef routed.spef
read_spef routed.spef
foreach f {2536 2537 2538 2540 2545 2550} {
create_clock -name clk -period [expr {1e6/$f}] [get_ports clk]
set_clock_uncertainty 50 [get_clocks clk]
set_propagated_clock [all_clocks]
puts "FREQUENCY $f"
report_worst_slack -max -digits 6
report_worst_slack -min -digits 6
report_tns -digits 6
report_check_types -violators -max_slew -max_capacitance -min_pulse_width
}
report_checks -path_delay min -group_count 5 -format full_clock_expanded -digits 6
report_checks -path_delay max -group_count 10 -format full_clock_expanded -digits 6
exit
