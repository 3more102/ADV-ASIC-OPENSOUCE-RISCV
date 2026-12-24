set_thread_count 2
foreach f [lsort [glob multiVT/lib/NLDM/*]] {read_liberty $f}
read_db base.odb
source multiVT/setRC.tcl
read_spef base.spef
read_sdc flow.sdc
create_clock -name clk -period [expr {1e6/2537}] [get_ports clk]
set_clock_uncertainty 50 [get_clocks clk]
set_propagated_clock [all_clocks]
set_global_routing_layer_adjustment M2-M7 0.25
set_routing_layers -signal M2-M7 -clock M4-M7
set b [ord::get_db_block]
set orig [$b findNet clknet_leaf_39_clk]
set dest [$b findNet clknet_leaf_38_clk]
global_route -start_incremental
foreach n {_13152_ _12451_} {
 set i [$b findInst $n];set t [$i findITerm CLK]
 if {[$t getNet] ne $orig} {error "unexpected old leaf $n"}
 $t disconnect; $t connect $dest
 puts "REASSIGN_INTERNAL_CLOCK $n clknet_leaf_39_clk clknet_leaf_38_clk"
}
foreach n [list $orig $dest] {set w [$n getWire];if {$w ne "NULL"} {odb::dbWire_destroy $w}}
global_route -end_incremental
estimate_parasitics -global_routing
report_worst_slack -max -digits 6
report_worst_slack -min -digits 6
report_tns -digits 6
write_db changed_global.odb
write_verilog changed_global.v
exit
