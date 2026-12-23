set_thread_count 4
set platform $::env(PLATFORM)
read_liberty $platform/lib/NangateOpenCellLibrary_typical.lib
read_db joint.global.odb
source $platform/setRC.tcl
create_clock -name clk -period 0.8 [get_ports clk]
set_clock_uncertainty 0.050 [get_clocks clk]
set_input_delay -clock clk -max 0.20 [get_ports {reset instr_valid instr[*] mem_ready mem_rdata[*]}]
set_input_delay -clock clk -min 0.08 [get_ports {reset instr_valid instr[*] mem_ready mem_rdata[*]}]
set_output_delay -clock clk -max 0.20 [all_outputs]
set_output_delay -clock clk -min 0.08 [all_outputs]
set_load 0.01 [all_outputs]
set_propagated_clock [all_clocks]
set_routing_layers -signal metal2-metal6 -clock metal3-metal6
set blk [ord::get_db_block]
proc clone_split {name groups} {
 global blk
 set inst [$blk findInst $name]
 if {$inst eq "NULL"} {error "missing gate $name"}
 set io {};set outpin "";set outnet ""
 foreach it [$inst getITerms] {
   set ty [[$it getMTerm] getIoType];set p [[$it getMTerm] getName];set n [$it getNet]
   if {$ty eq "INPUT"} {lappend io [list $p $n]}
   if {$ty eq "OUTPUT"} {if {$outpin ne ""} {error "multi output"};set outpin $p;set outnet $n}
 }
 if {[llength [$outnet getBTerms]]} {error "external terminal"}
 set items {}
 foreach it [$outnet getITerms] {
   if {[[$it getMTerm] getIoType] ne "INPUT"} continue
   set box [[$it getInst] getBBox]
   lappend items [list [expr {([$box xMin]+[$box xMax])/2}] [expr {([$box yMin]+[$box yMax])/2}] $it]
 }
 set N [llength $items];if {$N<$groups} {error "too few sinks"}
 set items [lsort -integer -index 0 $items]
 # Original gate retains nearest centroid group; the remaining equivalent
 # gates are cloned at each spatial group's centroid.
 set box [$inst getBBox];set ox [expr {([$box xMin]+[$box xMax])/2}];set oy [expr {([$box yMin]+[$box yMax])/2}]
 set lists {};set best -1;set bestdist 1e50
 for {set g 0} {$g<$groups} {incr g} {
  set group [lrange $items [expr {$g*$N/$groups}] [expr {($g+1)*$N/$groups-1}]]
  set sx 0;set sy 0;set nn [llength $group]
  foreach entry $group {lassign $entry x y it;incr sx $x;incr sy $y}
  set cx [expr {$sx/$nn}];set cy [expr {$sy/$nn}]
  set dist [expr {abs($cx-$ox)+abs($cy-$oy)}]
  if {$dist<$bestdist} {set bestdist $dist;set best $g}
  lappend lists [list $group $cx $cy]
 }
 for {set g 0} {$g<$groups} {incr g} {
  lassign [lindex $lists $g] group cx cy
  if {$g==$best} {puts "CLONE $name retain sinks=[llength $group]";continue}
  set new [odb::dbInst_create $blk [$inst getMaster] eco_${name}_$g]
  set net [odb::dbNet_create $blk eco_${name}_net$g]
  foreach input $io {lassign $input p source;[$new findITerm $p] connect $source}
  [$new findITerm $outpin] connect $net
  foreach entry $group {lassign $entry x y it;$it disconnect;$it connect $net}
  $new setLocation $cx $cy;$new setPlacementStatus PLACED
  puts "CLONE $name group=$g sinks=[llength $group]"
 }
}
global_route
global_route -start_incremental
clone_split max_cap274 2
clone_split _10950_ 2
clone_split _18205_ 2
clone_split max_cap389 2
clone_split max_cap390 2
clone_split max_cap393 2
detailed_placement
global_route -end_incremental
estimate_parasitics -global_routing
report_worst_slack -max -digits 6
report_worst_slack -min -digits 6
repair_timing -hold -hold_margin 0.005 -max_utilization 65 -max_buffer_percent 5
detailed_placement
global_route
estimate_parasitics -global_routing
report_worst_slack -max -digits 6
report_worst_slack -min -digits 6
write_db cloned.global.odb
write_verilog cloned.global.v
report_checks -path_delay max -format full_clock_expanded -digits 6 > cloned.global.setup.rpt
report_checks -path_delay min -format full_clock_expanded -digits 6 > cloned.global.hold.rpt
exit
write_db carry1000.odb
write_verilog carry1000.v
extract_parasitics -ext_model_file $platform/rcx_patterns.rules
write_spef carry1000.spef
read_spef carry1000.spef
report_worst_slack -max -digits 6
report_worst_slack -min -digits 6
report_tns -digits 6
report_check_types -violators -max_slew -max_capacitance -min_pulse_width
report_checks -path_delay max -format full_clock_expanded -digits 6
report_design_area
exit
