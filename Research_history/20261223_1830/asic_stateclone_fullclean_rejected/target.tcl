set_thread_count 1
set platform $::env(PLATFORM)
read_liberty $platform/lib/NangateOpenCellLibrary_typical.lib
read_db ../peak2040_pinplan_fresh/carry1000.odb
read_sdc ../flow.sdc
read_spef ../peak2040_pinplan_fresh/carry1000.spef

source $platform/setRC.tcl
create_clock -name clk -period 0.485436893 [get_ports clk]
set_clock_uncertainty 0.050 [get_clocks clk]
set_input_delay -clock clk -max 0.20 [get_ports {reset instr_valid instr[*] mem_ready mem_rdata[*]}]
set_input_delay -clock clk -min 0.08 [get_ports {reset instr_valid instr[*] mem_ready mem_rdata[*]}]
set_output_delay -clock clk -max 0.20 [all_outputs]
set_output_delay -clock clk -min 0.08 [all_outputs]
set_load 0.01 [all_outputs]
set_propagated_clock [all_clocks]
set_routing_layers -signal metal2-metal6 -clock metal3-metal6
set blk [ord::get_db_block]


proc local_output_clock {name upstream ports} {
 global blk
 set buf [odb::dbInst_create $blk [[ord::get_db] findMaster BUF_X4] $name]
 set net [odb::dbNet_create $blk ${name}_net];$net setSigType CLOCK
 [$buf findITerm A] connect [$blk findNet $upstream]
 [$buf findITerm Z] connect $net
 set sx 0;set sy 0
 foreach n $ports {set i [$blk findInst $n];lassign [$i getLocation] x y;incr sx $x;incr sy $y;set ck [$i findITerm CK];$ck disconnect;$ck connect $net}
 set count [llength $ports];$buf setLocation [expr {$sx/$count}] [expr {$sy/$count}];$buf setPlacementStatus PLACED
}
# Nangate SDFF_X1 has lower characterized CK->Q for light load. Scan is permanently disabled by physical LOGIC0 tie cells.
proc equivalent_scan_ff {name master} {
 global blk
 set old [$blk findInst $name]
 if {[[$old getMaster] getName] ni {DFF_X1 DFF_X2}} {error "Expected DFF $name"}
 set conns {};foreach p {D CK Q QN} {set t [$old findITerm $p];set net [$t getNet];lappend conns [list $p $net];if {$net!="NULL"} {$t disconnect}}
 lassign [$old getLocation] x y;set ori [$old getOrient];odb::dbInst_destroy $old
 set inst [odb::dbInst_create $blk [[ord::get_db] findMaster $master] $name]
 $inst setOrient $ori;$inst setLocation $x $y;$inst setPlacementStatus PLACED
 foreach c $conns {lassign $c p net;if {$net!="NULL"} {[$inst findITerm $p] connect $net}}
 set t [odb::dbInst_create $blk [[ord::get_db] findMaster LOGIC0_X1] scan_off_${name}]
 set n [odb::dbNet_create $blk scan_off_${name}_net];[$t findITerm Z] connect $n
 foreach p {SE SI} {[$inst findITerm $p] connect $n}
 $t setLocation [expr {$x+3040}] $y;$t setPlacementStatus PLACED
 puts "SCAN_OFF_EQUIV $name"
}
# Educational design has no fixed package pinout. Only move selected top-edge output pins on SAME metal2 tracks, preserving input/clock pins, die, timing constraints, and logical port names.
# Split western loads of a duplicated control-state register; exact D and CK, same DFF_X2.
set old [$blk findInst dup__13473_]
set ni [odb::dbInst_create $blk [[ord::get_db] findMaster DFF_X2] dup__13473_west]
set nn [odb::dbNet_create $blk dup__13473_west_Q]
# Remove stale wires on precisely three changed old nets (D, CK, Q).
foreach p {D CK Q} {
 set n [[$old findITerm $p] getNet]
 set w [$n getWire]
 if {$w ne "NULL"} {odb::dbWire_destroy $w;puts "CLEARED_CHANGED_NET [$n getName]"}
}
foreach p {D CK} {[$ni findITerm $p] connect [[$old findITerm $p] getNet]}
[$ni findITerm Q] connect $nn
foreach {n pin} {_08780_ A2 _09169_ A3 _12234_ A _08792_ A1} {set t [[$blk findInst $n] findITerm $pin];$t disconnect;$t connect $nn}
$ni setLocation 238260 414400
$ni setPlacementStatus PLACED
puts "CONTROL_STATE_DFF_EXACT_CLONE western four loads"
detailed_placement
global_route
estimate_parasitics -global_routing
report_worst_slack -max -digits 6
report_worst_slack -min -digits 6
report_checks -path_delay max -group_count 20 -format json > global_paths.json
repair_timing -hold -hold_margin 0.005 -max_utilization 65 -max_buffer_percent 3
detailed_placement
global_route
estimate_parasitics -global_routing
report_worst_slack -max -digits 6
report_worst_slack -min -digits 6
report_checks -path_delay max -group_count 30 -format json > repaired_paths.json
write_db target.global.odb
write_verilog target.global.v
exit
