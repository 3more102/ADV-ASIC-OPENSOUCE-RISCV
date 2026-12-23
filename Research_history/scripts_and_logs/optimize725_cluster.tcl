set_thread_count 2
set platform $::env(PLATFORM)
read_liberty $platform/lib/NangateOpenCellLibrary_typical.lib
read_db ../timing725/electrical_eco.odb
read_sdc ../../flow.sdc
source $platform/setRC.tcl
read_spef ../timing725/electrical_eco.spef
set_propagated_clock [all_clocks]
set_routing_layers -signal metal2-metal6 -clock metal3-metal6
set blk [ord::get_db_block]
set db [ord::get_db]
set bt [$blk findBTerm {instr[20]}]
if {$bt eq "NULL"} {error "No exact instr[20] port"}
set old [$bt getNet]
set orig [$old getITerms]
puts "PORTBUF_ORIG_SINKS [llength $orig]"
set master [$db findMaster BUF_X16]
if {$master eq "NULL"} {error "Missing BUF_X16"}
# Balanced deterministic spatial groups: 4 x bands, two y subgroups per band.
set items {}
foreach it $orig {
 if {[[$it getMTerm] getIoType] ne "INPUT"} {error "unexpected port driver"}
 set box [[$it getInst] getBBox]
 lappend items [list [expr {([$box xMin]+[$box xMax])/2}] [expr {([$box yMin]+[$box yMax])/2}] $it]
}
set items [lsort -integer -index 0 $items]
set bands 4; set N [llength $items]
global_route -start_incremental
for {set band 0} {$band < $bands} {incr band} {
 set lo [expr {$band*$N/$bands}]; set hi [expr {($band+1)*$N/$bands-1}]
 set sub [lsort -integer -index 1 [lrange $items $lo $hi]]
 set S [llength $sub]
 for {set subband 0} {$subband<2} {incr subband} {
  set group [lrange $sub [expr {$subband*$S/2}] [expr {($subband+1)*$S/2-1}]]
  set id [expr {$band*2+$subband}]
  set new [odb::dbNet_create $blk portbuf_instr20_net$id]
  set inst [odb::dbInst_create $blk $master portbuf_instr20_$id]
  set sx 0;set sy 0;set n 0
  foreach entry $group {
   lassign $entry x y it
   incr sx $x; incr sy $y; incr n
   $it disconnect; $it connect $new
  }
  $inst setLocation [expr {$sx/$n}] [expr {$sy/$n}]
  $inst setPlacementStatus PLACED
  [$inst findITerm A] connect $old
  [$inst findITerm Z] connect $new
  puts "PORTBUF_GROUP $id sinks=$n"
 }
}
detailed_placement
global_route -end_incremental
estimate_parasitics -global_routing
report_worst_slack -max -digits 6
report_worst_slack -min -digits 6
detailed_route -output_drc electrical_eco.drc -or_seed 17 -droute_end_iter 15
write_db electrical_eco.odb
write_verilog electrical_eco.v
extract_parasitics -ext_model_file $platform/rcx_patterns.rules
write_spef electrical_eco.spef
read_spef electrical_eco.spef
report_worst_slack -max -digits 6
report_worst_slack -min -digits 6
report_tns -digits 6
report_check_types -violators -max_slew -max_capacitance -min_pulse_width
report_design_area
exit
