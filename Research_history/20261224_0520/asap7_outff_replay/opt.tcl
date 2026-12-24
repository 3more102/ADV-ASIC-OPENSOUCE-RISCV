set_thread_count 3
set plat [file normalize multiVT]
foreach f [lsort [glob $plat/lib/NLDM/*]] {read_liberty $f}
read_db base.odb
read_sdc flow.sdc
create_clock -name clk -period 393.7007874015748 [get_ports clk]
set_clock_uncertainty 50 [get_clocks clk]
set_propagated_clock [all_clocks]
source $plat/setRC.tcl
set db [ord::get_db];set b [ord::get_db_block]
set orig [dict create]
foreach i [$b getInsts] {dict set orig [$i getName] [list [$i getLocation] [$i getOrient] [[$i getMaster] getName]]}
# Move two output-only register cells closer to the fixed top pins;
# use an even number of row heights to preserve orientation.
foreach n {_12123_ _13393_} {
 set i [$b findInst $n];lassign [$i getLocation] x y
 puts "MOVE_FF $n $x $y -> $x [expr {$y+4860}]"
 $i setLocation $x [expr {$y+4860}]
}
foreach {n new} {clkbuf_leaf_49_clk BUFx12_ASAP7_75t_SL clkbuf_leaf_50_clk BUFx16f_ASAP7_75t_SL _08704_ AND2x2_ASAP7_75t_L _07365_ AND2x2_ASAP7_75t_L _07366_ AND2x2_ASAP7_75t_L _07368_ AND2x2_ASAP7_75t_L} {
 set i [$b findInst $n];set dest [$db findMaster $new]
 if {$dest eq "NULL"} {error "missing $new"}
 puts "CHANGE_MASTER $n [[$i getMaster] getName] $new"
 if {![$i swapMaster $dest]} {error "swap failed"}
}
detailed_placement -max_displacement {2 2}
check_placement -verbose
set affected [dict create];set moved 0
foreach i [$b getInsts] {
 set now [list [$i getLocation] [$i getOrient] [[$i getMaster] getName]]
 if {$now eq [dict get $orig [$i getName]]} {continue}
 incr moved
 puts "CHANGED [$i getName] [dict get $orig [$i getName]] -> $now"
 foreach t [$i getITerms] {
  set n [$t getNet];if {$n ne "NULL"} {dict set affected [$n getName] $n}
 }
}
puts "CHANGED_INSTANCES $moved NETS [dict size $affected]"
dict for {name n} $affected {set w [$n getWire];if {$w ne "NULL"} {odb::dbWire_destroy $w}}
write_db changed.odb
set_routing_layers -signal M2-M7 -clock M4-M7
global_route -allow_congestion -guide_file changed.guide
estimate_parasitics -global_routing
report_worst_slack -max -digits 6
report_worst_slack -min -digits 6
report_tns -digits 6
write_db changed_global.odb
exit
