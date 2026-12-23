set_thread_count 2
set platform $::env(PLATFORM)
set mode $::env(MODE)
read_liberty $platform/lib/NangateOpenCellLibrary_typical.lib
read_db common.odb
# OpenROAD can retain a disconnected formal constant net after tie mapping.
# Remove only zero-terminal nets, never connected power or ground.
set blk [ord::get_db_block]
foreach net [$blk getNets] {
 if {([$net getSigType] eq "GROUND" || [$net getSigType] eq "POWER") && [llength [$net getITerms]]==0 && [llength [$net getBTerms]]==0} {
   puts "REMOVING_ORPHAN_CONSTANT_NET [$net getName]"
   odb::dbNet_destroy $net
 }
}
read_sdc ../flow.sdc
source $platform/setRC.tcl
set_propagated_clock [all_clocks]
set_routing_layers -signal metal2-metal6 -clock metal3-metal6
global_route
estimate_parasitics -global_routing
if {$mode == "joint"} {
 repair_timing -setup -max_passes 5 -max_utilization 65 -repair_tns 100
 detailed_placement
 global_route
 estimate_parasitics -global_routing
 repair_timing -hold -hold_margin 0.02 -max_buffer_percent 30 -max_utilization 65
 detailed_placement
 global_route
 estimate_parasitics -global_routing
}

report_checks -path_delay max -format full_clock_expanded -digits 6 > "$mode.global.setup.rpt"
report_checks -path_delay min -format full_clock_expanded -digits 6 > "$mode.global.hold.rpt"
report_worst_slack -max -digits 6
report_worst_slack -min -digits 6
report_tns -digits 6
report_design_area
check_setup -verbose
write_db "$mode.global.odb"
write_verilog "$mode.global.v"
exit
