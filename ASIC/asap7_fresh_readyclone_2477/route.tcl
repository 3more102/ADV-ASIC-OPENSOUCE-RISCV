set_thread_count 3
set plat [file normalize multiVT]
foreach f [lsort [glob $plat/lib/NLDM/*]] {read_liberty $f}
read_db padded.global.odb
read_sdc flow.sdc
create_clock -name clk -period [expr {1e6/2477}] [get_ports clk]
set_clock_uncertainty 50 [get_clocks clk]
source $plat/setRC.tcl
set_propagated_clock [all_clocks]
set_global_routing_layer_adjustment M2-M7 0.25
set_routing_layers -signal M2-M7 -clock M4-M7
detailed_route -output_drc routed.drc -or_seed 11 -droute_end_iter 20
set blk [ord::get_db_block]
set removed 0
foreach o [$blk getObstructions] {
 set box [$o getBBox]
 if {[list [$box xMin] [$box yMin] [$box xMax] [$box yMax]] in {{16349 13338 16375 13374} {13523 54666 13567 54702} {46499 39546 46543 39582}}} {
  odb::dbObstruction_destroy $o;incr removed
 }
}
if {$removed!=3} {error "expected three temporary blockages, got $removed"}
write_db routed.odb
write_def routed.def
write_verilog routed.v
extract_parasitics -ext_model_file $plat/rcx_patterns.rules
write_spef routed.spef
read_spef routed.spef
foreach f {2400 2450 2470 2475 2476 2477 2478 2480 2490 2500} {
create_clock -name clk -period [expr {1e6/$f}] [get_ports clk]
set_clock_uncertainty 50 [get_clocks clk]
set_propagated_clock [all_clocks]
puts "FREQUENCY $f"
report_worst_slack -max -digits 6
report_worst_slack -min -digits 6
report_tns -digits 6
report_check_types -violators -max_slew -max_capacitance -min_pulse_width
}
report_checks -path_delay max -group_count 5 -format full_clock_expanded -digits 6
exit
