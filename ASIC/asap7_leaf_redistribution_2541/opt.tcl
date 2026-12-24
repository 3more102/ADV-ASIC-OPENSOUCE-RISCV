set_thread_count 1
set plat [file normalize multiVT]
foreach f [lsort [glob $plat/lib/NLDM/*]] {read_liberty $f}
read_db fresh.odb
read_sdc flow.sdc
create_clock -name clk -period [expr {1e6/2538}] [get_ports clk]
set_clock_uncertainty 50 [get_clocks clk]
set_propagated_clock [all_clocks]
source $plat/setRC.tcl
set db [ord::get_db];set b [ord::get_db_block];set orig [dict create];set affected [dict create]
foreach i [$b getInsts] {dict set orig [$i getName] [list [$i getLocation] [$i getOrient] [[$i getMaster] getName]]}
foreach {sink oldname newname} {_12871_ clknet_leaf_34_clk clknet_leaf_27_clk _11981_ clknet_leaf_34_clk clknet_leaf_27_clk _13362_ clknet_leaf_34_clk clknet_leaf_27_clk _13367_ clknet_leaf_34_clk clknet_leaf_27_clk _11836_ clknet_leaf_36_clk clknet_leaf_33_clk _11708_ clknet_leaf_36_clk clknet_leaf_33_clk _12164_ clknet_leaf_36_clk clknet_leaf_33_clk _11966_ clknet_leaf_36_clk clknet_leaf_32_clk _11245_ clknet_leaf_37_clk clknet_leaf_32_clk _11464_ clknet_leaf_37_clk clknet_leaf_32_clk _11894_ clknet_leaf_54_clk clknet_leaf_53_clk _12446_ clknet_leaf_54_clk clknet_leaf_53_clk _12491_ clknet_leaf_54_clk clknet_leaf_53_clk _12472_ clknet_leaf_54_clk clknet_leaf_53_clk _12434_ clknet_leaf_56_clk clknet_leaf_53_clk _13380_ clknet_leaf_56_clk clknet_leaf_53_clk _12438_ clknet_leaf_56_clk clknet_leaf_53_clk _12436_ clknet_leaf_56_clk clknet_leaf_53_clk} {
 set i [$b findInst $sink];set a [$i findITerm CLK];set old [$a getNet];set new [$b findNet $newname]
 if {[$old getName] ne $oldname || $new eq "NULL"} {error "unexpected clock sink $sink"}
 $a disconnect;$a connect $new
 dict set affected $oldname $old;dict set affected $newname $new
 puts "INTERNAL_CLOCK_REBALANCE $sink $oldname $newname"
}
foreach {leaf vt drive} {27 L 12 33 L 12 32 L 12 53 SL 12} {
 set i [$b findInst clkbuf_leaf_${leaf}_clk];set m [$db findMaster BUFx${drive}_ASAP7_75t_${vt}]
 if {$m eq "NULL" || ![$i swapMaster $m]} {error "missing buffer"}
 puts "DEST_LEAF_RESIZE [$i getName] [$m getName]"
}
detailed_placement -max_displacement {2 2}
check_placement -verbose
set moved 0
foreach i [$b getInsts] {
 set now [list [$i getLocation] [$i getOrient] [[$i getMaster] getName]]
 if {$now eq [dict get $orig [$i getName]]} {continue}
 incr moved
 puts "CHANGED [$i getName] [dict get $orig [$i getName]] -> $now"
 foreach t [$i getITerms] {set n [$t getNet];if {$n ne "NULL"} {dict set affected [$n getName] $n}}
}
puts "CHANGED_INSTANCES $moved NETS [dict size $affected]"
dict for {name n} $affected {set w [$n getWire];if {$w ne "NULL"} {odb::dbWire_destroy $w}}
write_db changed.odb
set_routing_layers -signal M2-M7 -clock M4-M7
global_route -allow_congestion -guide_file changed.guide
estimate_parasitics -global_routing
foreach f {2538 2540 2545} {
 create_clock -name clk -period [expr {1e6/$f}] [get_ports clk]
 set_clock_uncertainty 50 [get_clocks clk]
 set_propagated_clock [all_clocks]
 puts "GLOBAL_POINT $f"
 report_worst_slack -max -digits 6
 report_worst_slack -min -digits 6
 report_tns -digits 6
}
report_checks -path_delay max -group_count 12 -format full_clock_expanded -digits 6
report_checks -path_delay min -group_count 8 -format full_clock_expanded -digits 6
write_db changed_global.odb
write_def changed_global.def
write_verilog changed_global.v
exit
