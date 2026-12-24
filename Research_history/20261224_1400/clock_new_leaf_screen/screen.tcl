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
 puts "DRIVE $label"
 report_worst_slack -max -digits 6
 report_worst_slack -min -digits 6
 report_tns -digits 6
}
check BASE
foreach n {49 54 56 51 34 37 36 42 43 55 65 60 67} {
 set i [$b findInst clkbuf_leaf_${n}_clk]
 if {$i eq "NULL"} {continue}
 set old [$i getMaster];set oldname [$old getName]
 foreach drive {4 5 6 8 10 12 12f 16f 24} {
  set dest [$db findMaster BUFx${drive}_ASAP7_75t_SL]
  if {$dest eq "NULL" || [$dest getName] eq $oldname} {continue}
  if {![$i swapMaster $dest]} {error "swap"}
  check "$n $oldname -> [$dest getName]"
  if {![$i swapMaster $old]} {error "restore"}
 }
}
check RESTORED
exit
