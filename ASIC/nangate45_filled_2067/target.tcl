set_thread_count 2
set platform $::env(PLATFORM)
read_liberty $platform/lib/NangateOpenCellLibrary_typical.lib
read_db /tmp/nangate2067_lastmarker_filled/filled.odb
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
foreach name {{_01470_} {_01700_} {_01749_} {bank_a[1][7]} {mem_wdata[19]} {mem_wdata[4]} {net78} {ra[24]} {result_q[0]} {shifted[1]} {wr_sel_q[17]}} {
 set net [$blk findNet $name]
 if {$net eq "NULL"} {
 set candidates {};foreach q [$blk getNets] {if {[string map [list [format %c 92] ""] [$q getName]] eq $name} {lappend candidates $q}}
 if {[llength $candidates]!=1} {error "missing or ambiguous net $name"}
 set net [lindex $candidates 0]
}
 set w [$net getWire];if {$w eq "NULL"} {error "unrouted net $name"}
 odb::dbWire_destroy $w
 puts "CLEARED_MARKER $name"
}
global_route
estimate_parasitics -global_routing
report_worst_slack -max -digits 6
report_worst_slack -min -digits 6
write_db target.global.odb
write_verilog target.global.v
exit
