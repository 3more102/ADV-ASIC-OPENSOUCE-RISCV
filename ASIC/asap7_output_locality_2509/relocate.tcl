set_thread_count 2
set plat [file normalize multiVT]
foreach f [lsort [glob $plat/lib/NLDM/*]] {read_liberty $f}
read_db routed.odb
read_sdc flow.sdc
create_clock -name clk -period 396.825396825 [get_ports clk]
set_clock_uncertainty 50 [get_clocks clk]
set_propagated_clock [all_clocks]
source $plat/setRC.tcl
set b [ord::get_db_block]
set dbu [$b getDbUnitsPerMicron]
set plan [open pin_plan.tcl r]
set rows [read $plan];close $plan
foreach row $rows {
 lassign $row name oldx newx
 if {$oldx==$newx} {continue}
 set bt [$b findBTerm $name];set net [$bt getNet]
 set w [$net getWire];if {$w ne "NULL"} {odb::dbWire_destroy $w}
 place_pin -pin_name $name -layer M5 -location [list [expr {double($newx)/$dbu}] [expr {63958.0/$dbu}]] -pin_size [list [expr {24.0/$dbu}] [expr {84.0/$dbu}]] -force_to_die_boundary
}
write_db pin_moved.odb
set_routing_layers -signal M2-M7 -clock M4-M7
global_route -allow_congestion -guide_file pin_moved.guide
estimate_parasitics -global_routing
puts "GRT2520"
report_worst_slack -max -digits 6
report_worst_slack -min -digits 6
report_tns -digits 6
write_db pin_moved_global.odb
exit
