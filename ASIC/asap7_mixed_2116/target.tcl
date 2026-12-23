set_thread_count 2
set platform [file normalize platform]
foreach f [lsort [glob $platform/lib/NLDM/*]] {read_liberty $f}
read_db /tmp/asap7_x4_slewfix/routed.odb
read_sdc flow_1900.sdc
source $platform/setRC.tcl
set_propagated_clock [all_clocks]
set_routing_layers -signal M2-M7 -clock M4-M7
set_global_routing_layer_adjustment M2-M7 0.25
set blk [ord::get_db_block]
foreach name {{result_q[12]} {r1_sel_q[4]}} {
 set net [$blk findNet $name];if {$net eq "NULL"} {error "missing net $name"}
 set w [$net getWire];if {$w eq "NULL"} {error "no existing wire $name"}
 odb::dbWire_destroy $w;puts "REROUTE_MARKER_NET $name"
}
global_route
estimate_parasitics -global_routing
report_worst_slack -max -digits 6
report_worst_slack -min -digits 6
write_db target.global.odb
write_verilog target.global.v
exit
