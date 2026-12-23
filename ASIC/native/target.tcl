set_thread_count 2
set platform $::env(PLATFORM)
read_liberty $platform/lib/NangateOpenCellLibrary_typical.lib
read_db /tmp/nangate2067_reroute/carry1000.odb
read_sdc /tmp/RISCV_DATA_PACKAGE/ASIC/flow.sdc
source $platform/setRC.tcl
create_clock -name clk -period [expr {1000.0/2067}] [get_ports clk]
set_clock_uncertainty 0.050 [get_clocks clk]
set_input_delay -clock clk -max 0.20 [get_ports {reset instr_valid instr[*] mem_ready mem_rdata[*]}]
set_input_delay -clock clk -min 0.08 [get_ports {reset instr_valid instr[*] mem_ready mem_rdata[*]}]
set_output_delay -clock clk -max 0.20 [all_outputs]
set_output_delay -clock clk -min 0.08 [all_outputs]
set_load 0.01 [all_outputs]
set_propagated_clock [all_clocks]
set_routing_layers -signal metal2-metal8 -clock metal3-metal8
set blk [ord::get_db_block]
foreach name {_03415_} {
 set net [$blk findNet $name]
 if {$net eq "NULL"} {error "missing net $name"}
 set w [$net getWire];if {$w eq "NULL"} {error "unrouted net $name"}
 odb::dbWire_destroy $w
 puts "CLEARED_MARKER $name"
}
set layer [[[ord::get_db] getTech] findLayer metal3]
set obs [odb::dbObstruction_create $blk $layer 285370 233030 285430 233170]
puts "TEMPORARY_ROUTING_BLOCKAGE [$obs getBBox]"
global_route
estimate_parasitics -global_routing
report_worst_slack -max -digits 6
report_worst_slack -min -digits 6
write_db target.global.odb
write_verilog target.global.v
exit
