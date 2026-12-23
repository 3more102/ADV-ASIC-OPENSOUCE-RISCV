set_thread_count 2
set platform $::env(PLATFORM)
read_liberty $platform/lib/NangateOpenCellLibrary_typical.lib
read_db joint.global.odb
read_sdc ../flow.sdc
source $platform/setRC.tcl
set_propagated_clock [all_clocks]
set_routing_layers -signal metal2-metal6 -clock metal3-metal6
global_route
estimate_parasitics -global_routing
set blk [ord::get_db_block]; set db [ord::get_db]
set master [$db findMaster BUF_X16]
set plans {}
foreach bt [$blk getBTerms] {
 if {[$bt getIoType] ne "INPUT"} continue
 set name [$bt getName]
 if {![regexp {^instr\[([0-9]+)\]$} $name -> bit]} continue
 set net [$bt getNet];set items {}
 foreach it [$net getITerms] {
  if {[[$it getMTerm] getIoType] ne "INPUT"} {error "unexpected driver on $name"}
  set box [[$it getInst] getBBox]
  lappend items [list [expr {([$box xMin]+[$box xMax])/2}] [expr {([$box yMin]+[$box yMax])/2}] $it]
 }
 if {[llength $items]<180} continue
 lappend plans [list $net $bit [lsort -integer -index 0 $items]]
}
global_route -start_incremental
foreach plan $plans {
 lassign $plan net bit items
 set N [llength $items]; set groups [expr {int(ceil($N/220.0))}]
 for {set g 0} {$g<$groups} {incr g} {
  set group [lrange $items [expr {$g*$N/$groups}] [expr {($g+1)*$N/$groups-1}]]
  set name frontbuf_b${bit}_g$g;set new [odb::dbNet_create $blk "${name}_net"]
  set inst [odb::dbInst_create $blk $master $name]
  set sx 0;set sy 0;set n 0
  foreach e $group {lassign $e x y it;incr sx $x;incr sy $y;incr n;$it disconnect;$it connect $new}
  $inst setLocation [expr {$sx/$n}] [expr {$sy/$n}];$inst setPlacementStatus PLACED
  [$inst findITerm A] connect $net;[$inst findITerm Z] connect $new
  puts "BUF $name sinks=$n"
 }
}
detailed_placement
global_route -end_incremental
estimate_parasitics -global_routing
repair_design -cap_margin 3 -slew_margin 3 -max_utilization 65
detailed_placement
global_route
estimate_parasitics -global_routing
repair_timing -hold -hold_margin 0.02 -max_buffer_percent 30 -max_utilization 65
detailed_placement
global_route
estimate_parasitics -global_routing
report_worst_slack -max -digits 6
report_worst_slack -min -digits 6
report_checks -path_delay max -format full_clock_expanded -digits 6
report_check_types -violators -max_slew -max_capacitance -min_pulse_width
write_db buffered.global.odb
write_verilog buffered.global.v
exit
