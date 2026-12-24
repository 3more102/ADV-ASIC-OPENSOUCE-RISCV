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
source ss_path_targets.tcl
proc check {label} {
 puts "SCREEN $label"
 report_worst_slack -max -digits 6
 report_worst_slack -min -digits 6
 report_tns -digits 6
}
proc capture_slack {n} {
 puts "LOCAL $n"
 report_checks -to [get_pins "$n/D"] -path_delay min -group_count 1 -endpoint_count 1 -format summary -digits 6
}

proc cap_batch {label pairs} {
 global b db
 set saved {}
 foreach {n vt} $pairs {
  set i [$b findInst $n];set old [$i getMaster];set oldname [$old getName]
  set dest [$db findMaster [regsub {_[RLS]+$} $oldname "_$vt"]]
  if {$dest eq "NULL" || [$dest getWidth]!=[$old getWidth] || [$dest getHeight]!=[$old getHeight] || ![$i swapMaster $dest]} {error "invalid $n"}
  lappend saved [list $i $old]
 }
 check $label
 foreach pair $saved {lassign $pair i old;if {![$i swapMaster $old]} {error "restore"}}
}
check BASE
set load {_11422_ R _11421_ R _11940_ R _12431_ L _10977_ R _11505_ R _11420_ R}
set tt {_11415_ R _12451_ R _13152_ R}
cap_batch leaf52 $load
cap_batch leaf52_tt [concat $load $tt]
cap_batch leaf52_allsafe [concat $load $tt {clkload52 R clkload91 R clkload93 R}]
foreach n {56 55 54 53 51 49 48 44 41 40 38 71 68 67 65 63 62 61 60 57 50} {
 foreach v {R L} {
  set i [$b findInst clkbuf_leaf_${n}_clk]
  if {[string match "*_$v" [[$i getMaster] getName]]} {continue}
  cap_batch "leaf${n}_$v" [concat $load $tt [list clkbuf_leaf_${n}_clk $v]]
 }
}
check RESTORED
exit
