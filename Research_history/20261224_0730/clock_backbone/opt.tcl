set_thread_count 3
foreach f [lsort [glob multiVT/lib/NLDM/*]] {read_liberty $f}
read_db base.odb
read_sdc flow.sdc
create_clock -name clk -period [expr {1e6/2600}] [get_ports clk]
set_clock_uncertainty 50 [get_clocks clk]
source multiVT/setRC.tcl
set_propagated_clock [all_clocks]
set db [ord::get_db];set b [ord::get_db_block]
set orig [dict create]
foreach i [$b getInsts] {dict set orig [$i getName] [list [$i getLocation] [$i getOrient] [[$i getMaster] getName]]}
set affected [dict create]
proc create_clock_buffer {name master upstream x y} {
 global db b affected
 if {[string match PARENT:* $upstream]} {set upstream [[[$b findInst [string range $upstream 7 end]] findITerm Y] getNet]} else {set upstream [$b findNet $upstream]}
 if {$upstream eq "NULL"} {error "missing upstream"}
 set buf [odb::dbInst_create $b [$db findMaster $master] $name]
 set net [odb::dbNet_create $b ${name}_net];$net setSigType CLOCK
 [$buf findITerm A] connect $upstream
 [$buf findITerm Y] connect $net
 $buf setLocation $x $y; $buf setPlacementStatus PLACED
 dict set affected [$upstream getName] $upstream
 dict set affected [$net getName] $net
 return $net
}
proc local_output_clock {name master upstream x y sinks} {
 global db b affected
 set net [create_clock_buffer $name $master $upstream $x $y]
 foreach n $sinks {
  set i [$b findInst $n];set t [$i findITerm CLK];set old [$t getNet]
  if {$i eq "NULL" || $old eq "NULL"} {error "missing original output clock $n"}
  dict set affected [$old getName] $old
  $t disconnect; $t connect $net
  puts "CLOCK_REWIRE $n [$old getName] [$net getName]"
 }
 puts "CLOCK_CLUSTER $name $master [llength $sinks] $upstream"
}
source clusters.tcl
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
set_global_routing_layer_adjustment M2-M7 0.25
set_routing_layers -signal M2-M7 -clock M4-M7
global_route -allow_congestion -guide_file changed.guide
estimate_parasitics -global_routing
report_worst_slack -max -digits 6
report_worst_slack -min -digits 6
report_tns -digits 6
report_check_types -violators -max_slew -max_capacitance -min_pulse_width
write_db changed_global.odb
write_verilog changed_global.v
exit
