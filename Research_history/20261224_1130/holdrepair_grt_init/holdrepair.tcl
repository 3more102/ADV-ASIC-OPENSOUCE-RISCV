set_thread_count 2
define_corners SS FF TT
foreach c {SS FF TT} {
 if {$c eq "TT"} {set libs [glob multiVT/lib/NLDM/*]} else {set libs [glob $::env(MODEL_ROOT)/$c/*]}
 foreach f [lsort $libs] {read_liberty -corner $c $f}
}
read_db base.odb
read_sdc flow.sdc
create_clock -name clk -period [expr {1e6/2200}] [get_ports clk]
set_clock_uncertainty 50 [get_clocks clk]
set_propagated_clock [all_clocks]
source multiVT/setRC.tcl
foreach c {SS FF TT} {read_spef -corner $c base.spef}
proc check {tag} {
 puts "MULTICORNER $tag"
 report_worst_slack -max -digits 6
 report_worst_slack -min -digits 6
 report_tns -digits 6
 foreach c {SS FF TT} {
  puts "CORNER_MAX $c"
  report_checks -corner $c -path_delay max -group_count 1 -format summary -digits 6
  puts "CORNER_MIN $c"
  report_checks -corner $c -path_delay min -group_count 1 -format summary -digits 6
 }
}
set_global_routing_layer_adjustment M2-M7 0.25
set_routing_layers -signal M2-M7 -clock M4-M7
check BEFORE
global_route -start_incremental
repair_timing -hold -hold_margin 0 -max_buffer_percent 5 -max_passes 2 -max_utilization 65 -verbose
global_route -end_incremental
estimate_parasitics -global_routing
check AFTER_ESTIMATED_GLOBAL
write_db hold_inserted.odb
write_verilog hold_inserted.v
write_def hold_inserted.def
exit
