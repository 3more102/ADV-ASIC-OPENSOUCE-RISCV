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

proc group {label pairs} {
 global b db
 set saved {}
 foreach {n drive} $pairs {
  set i [$b findInst clkbuf_leaf_${n}_clk]
  set old [$i getMaster];set new [$db findMaster BUFx${drive}_ASAP7_75t_SL]
  if {$new eq "NULL" || ![$i swapMaster $new]} {error "bad swap"}
  lappend saved [list $i $old]
 }
 check $label
 foreach pair $saved {lassign $pair i old;if {![$i swapMaster $old]} {error "restore"}}
}
check BASE
group pair_52_39 {52 12 39 10}
group four {52 12 39 10 66 10 64 12}
group output_seven {52 12 39 10 66 10 64 12 59 10 58 10 35 10}
group low_cap_six {52 10 39 10 66 10 64 12 59 10 58 10}
group skip_39 {52 12 66 10 64 12 59 10 58 10}
group low_cap {59 10 58 10 35 10}
check RESTORED
exit
