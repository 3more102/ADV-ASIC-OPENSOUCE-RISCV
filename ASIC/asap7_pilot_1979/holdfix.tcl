set_thread_count 1
set platform [file normalize platform]
foreach f [lsort [glob $platform/lib/NLDM/*]] {read_liberty $f}
report_units
read_db ../asap7_explore/routed.odb
read_sdc flow_1800.sdc
source $platform/setRC.tcl
set_propagated_clock [all_clocks]
set_routing_layers -signal M2-M7 -clock M4-M7
set blk [ord::get_db_block]
foreach name {_16919_ _16920_} {
 set i [$blk findInst $name];set it [$i findITerm D]
 set old [$it getNet];set w [$old getWire]
 if {$w ne "NULL"} {odb::dbWire_destroy $w}
 set ni [odb::dbInst_create $blk [[ord::get_db] findMaster BUFx2_ASAP7_75t_R] [format "holdfix_%s" $name]]
 set nn [odb::dbNet_create $blk [format "holdfix_%s_net" $name]]
 [$ni findITerm A] connect $old;[$ni findITerm Y] connect $nn
 $it disconnect;$it connect $nn
 lassign [$i getLocation] x y;$ni setLocation [expr {$x+270}] $y;$ni setPlacementStatus PLACED
 puts [list EXACT_HOLD_BUFFER $name [$old getName] [$nn getName]]
}
detailed_placement
set_global_routing_layer_adjustment M2-M7 0.25
global_route
estimate_parasitics -global_routing
report_worst_slack -max -digits 6
report_worst_slack -min -digits 6
report_tns -digits 6
write_db repaired.odb
write_verilog repaired.v
exit
