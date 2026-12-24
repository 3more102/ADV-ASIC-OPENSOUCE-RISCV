set_thread_count 1
if {$::env(CORNER) eq "TT"} {set libs [glob multiVT/lib/NLDM/*]} else {set libs [glob $::env(CORNER_LIB_DIR)/*]}
foreach f [lsort $libs] {read_liberty $f}
read_db base.odb
source multiVT/setRC.tcl
read_sdc flow.sdc
create_clock -name clk -period [expr {1e6/$::env(FREQ_MHZ)}] [get_ports clk]
set_clock_uncertainty 50 [get_clocks clk]
set_propagated_clock [all_clocks]
read_spef base.spef
set b [ord::get_db_block];set db [ord::get_db]
proc check {label} {
 puts "LOCAL_CLOCK $label"
 report_worst_slack -max -digits 6
 report_worst_slack -min -digits 6
 report_tns -digits 6
 if {$::env(CORNER) eq "FF"} {
  puts "MIN_ENDPOINTS_BEGIN $label"
  report_checks -path_delay min -slack_max 0 -format end -group_count 10000 -digits 6
  puts "MIN_ENDPOINTS_END $label"
 }
}
check BASE
# Pareto candidates from the older 2538 fresh route; reassess only on
# actual native (not yet independently accepted) hold12 route.
foreach {n drive} {63 16f 63 12f 63 10 59 12 66 12 42 10 44 8 37 12} {
 set i [$b findInst clkbuf_leaf_${n}_clk];set old [$i getMaster];set oldname [$old getName]
 set dest [$db findMaster BUFx${drive}_ASAP7_75t_SL]
 if {$dest eq "NULL" || [$dest getName] eq $oldname} {continue}
 if {![$i swapMaster $dest]} {error "swap"}
 check "$n $oldname -> [$dest getName]"
 if {![$i swapMaster $old]} {error "restore"}
}
check RESTORED
exit
