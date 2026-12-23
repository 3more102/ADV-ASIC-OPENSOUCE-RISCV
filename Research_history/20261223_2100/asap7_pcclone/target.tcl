set_thread_count 2
set platform [file normalize platform]
foreach f [lsort [glob $platform/lib/NLDM/*]] {read_liberty $f}
read_db /tmp/asap7_x4_bundle_vt/target.odb
read_sdc flow_1900.sdc
source $platform/setRC.tcl
create_clock -name clk -period [expr {1000000.0/2195}] [get_ports clk]
set_clock_uncertainty 50 [get_clocks clk]
set_propagated_clock [all_clocks]
set_routing_layers -signal M2-M7 -clock M4-M7
set_global_routing_layer_adjustment M2-M7 0.25
set blk [ord::get_db_block];set db [ord::get_db]
set touched {}
for {set i 0} {$i<32} {incr i} {
 set n _[expr {12068+$i}]_;set old [$blk findInst $n];if {$old eq "NULL"} {error "missing $n"}
 set master [$db findMaster DFFHQx4_ASAP7_75t_L];set ni [odb::dbInst_create $blk $master pc_output_clone_$i]
 set internal [odb::dbNet_create $blk pc_internal_$i];$internal setSigType SIGNAL
 set out [[$old findITerm Q] getNet];if {[llength [$out getBTerms]]!=1} {error "expected one output $n"}
 lappend touched $out
 foreach t [$out getITerms] {$t disconnect;$t connect $internal}
 [$ni findITerm Q] connect $out
 foreach port {D CLK} {set net [[$old findITerm $port] getNet];[$ni findITerm $port] connect $net;lappend touched $net}
 lassign [$old getLocation] x y
 $ni setOrient [$old getOrient];$ni setLocation [expr {$x+540}] $y;$ni setPlacementStatus PLACED
 puts "PC_CLONE $i original=$n output=[$out getName] internal=[$internal getName]" 
}
foreach net [lsort -unique $touched] {set w [$net getWire];if {$w ne "NULL"} {odb::dbWire_destroy $w;puts "CLEARED [$net getName]"}}
detailed_placement
check_placement -verbose
global_route
estimate_parasitics -global_routing
report_worst_slack -max -digits 6
report_worst_slack -min -digits 6
report_checks -path_delay max -group_count 20 -format json >setup_paths.json
report_checks -path_delay min -group_count 20 -format json >hold_paths.json
write_db target.global.odb
write_verilog target.global.v
exit
