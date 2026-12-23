set_thread_count 2
set platform [file normalize platform]
foreach f [lsort [glob $platform/lib/NLDM/*]] {read_liberty $f}
read_db /tmp/asap7_x4_bundle_vt/target.odb
read_sdc flow_1900.sdc
source $platform/setRC.tcl
set_propagated_clock [all_clocks]
set_routing_layers -signal M2-M7 -clock M4-M7
set_global_routing_layer_adjustment M2-M7 0.25
set blk [ord::get_db_block]
set changed {hold236 _12053_ hold28 _05848_ load_slew17 load_slew16 _06923_ hold137 hold14 hold237 _10681_ _05870_ _08247_ hold208 hold193 _08637_ _08648_}
set nets {}
foreach n $changed {set i [$blk findInst $n];foreach it [$i getITerms] {set net [$it getNet];if {$net ne "NULL" && [$net getSigType] ni {POWER GROUND CLOCK}} {lappend nets $net}}}
foreach net [lsort -unique $nets] {set w [$net getWire];if {$w ne "NULL"} {odb::dbWire_destroy $w;puts "REROUTE_ECO_NET [$net getName]"}}
global_route
estimate_parasitics -global_routing
report_worst_slack -max -digits 6
report_worst_slack -min -digits 6
write_db target.global.odb
write_verilog target.global.v
exit
