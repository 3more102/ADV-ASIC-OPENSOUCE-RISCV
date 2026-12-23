set_thread_count 3
set plat [file normalize platform]
foreach f [lsort [glob $plat/lib/NLDM/*]] {read_liberty $f}
read_db /tmp/asap7_pcclone_repair/routed.odb
read_sdc flow_1900.sdc
create_clock -name clk -period [expr {1e6/2372}] [get_ports clk]
set_clock_uncertainty 50 [get_clocks clk]
source $plat/setRC.tcl
set_propagated_clock [all_clocks]
set_global_routing_layer_adjustment M2-M7 0.25
set_routing_layers -signal M2-M7 -clock M4-M7
set blk [ord::get_db_block]
foreach name {{r2_sel_q[2]}} {
 set net [$blk findNet $name];if {$net eq "NULL"} {error "missing net $name"}
 set w [$net getWire];if {$w eq "NULL"} {error "no existing wire $name"}
 odb::dbWire_destroy $w; puts "REROUTE_MARKER_NET $name"
}
set layer [[[ord::get_db] getTech] findLayer M4]
set obs [odb::dbObstruction_create $blk $layer 19067 24426 19111 24462]
puts "TEMPORARY_ROUTING_BLOCKAGE [$obs getBBox]"
global_route
estimate_parasitics -global_routing
report_worst_slack -max -digits 6
report_worst_slack -min -digits 6
write_db padded.global.odb
write_verilog padded.global.v
exit
