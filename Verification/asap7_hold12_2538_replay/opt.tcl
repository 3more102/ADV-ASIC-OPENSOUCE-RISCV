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
set master [$db findMaster BUFx2_ASAP7_75t_R]
if {$master eq "NULL"} {error "missing non-inverting buffer"}
set k 0
foreach n {_11007_ _11499_ _11342_ _11492_ _11498_ _11357_ _11046_ _11376_ _11014_ _11006_ _11030_ _12057_} {
 incr k
 set i [$b findInst $n];set t [$i findITerm D];set old [$t getNet]
 if {$i eq "NULL" || $old eq "NULL"} {error "missing endpoint"}
 set name hold_local_d${k}
 set buf [odb::dbInst_create $b $master $name]
 set net [odb::dbNet_create $b ${name}_net];$net setSigType SIGNAL
 [$buf findITerm A] connect $old
 [$buf findITerm Y] connect $net
 $t disconnect;$t connect $net
 lassign [$i getLocation] x y
 $buf setLocation $x $y;$buf setPlacementStatus PLACED
 dict set affected [$old getName] $old
 dict set affected [$net getName] $net
 puts "HOLD_INSERT $n D [$old getName] -> $name A/Y [$net getName]"
}
detailed_placement -max_displacement {2 2}
check_placement -verbose
set moved 0
foreach i [$b getInsts] {
 set now [list [$i getLocation] [$i getOrient] [[$i getMaster] getName]]
 if {[dict exists $orig [$i getName]] && $now eq [dict get $orig [$i getName]]} {continue}
 incr moved
 puts "CHANGED [$i getName] $now"
 foreach t [$i getITerms] {set n [$t getNet];if {$n ne "NULL"} {dict set affected [$n getName] $n}}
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
write_def changed_global.def
write_verilog changed_global.v
exit
