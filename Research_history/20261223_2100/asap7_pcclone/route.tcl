set_thread_count 2
set platform [file normalize platform]
foreach f [lsort [glob $platform/lib/NLDM/*]] {read_liberty $f}
report_units
read_db target.global.odb
read_sdc flow_1900.sdc
source $platform/setRC.tcl
set_propagated_clock [all_clocks]
set_global_routing_layer_adjustment M2-M7 0.25
set_routing_layers -signal M2-M7 -clock M4-M7
detailed_route -output_drc routed.drc -or_seed 149 -droute_end_iter 20
write_db routed.odb
write_verilog routed.v
extract_parasitics -ext_model_file $platform/rcx_patterns.rules
write_spef routed.spef
read_spef routed.spef
create_clock -name clk -period [expr {1000000.0/2195}] [get_ports clk]
set_clock_uncertainty 50 [get_clocks clk]
set_propagated_clock [all_clocks]
report_worst_slack -max -digits 6
report_worst_slack -min -digits 6
report_tns -digits 6
report_check_types -violators -max_slew -max_capacitance -min_pulse_width
report_checks -path_delay max -format full_clock_expanded -digits 6
report_design_area
exit
