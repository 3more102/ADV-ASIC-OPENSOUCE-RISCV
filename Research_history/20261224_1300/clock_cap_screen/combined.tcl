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

cap_batch pair [concat $load $tt {clkbuf_leaf_48_clk R clkbuf_leaf_53_clk L}]
cap_batch triple [concat $load $tt {clkbuf_leaf_48_clk R clkbuf_leaf_53_clk L clkbuf_leaf_38_clk L}]
cap_batch quad [concat $load $tt {clkbuf_leaf_48_clk R clkbuf_leaf_53_clk L clkbuf_leaf_38_clk L clkbuf_leaf_44_clk R}]
cap_batch quad_alt [concat $load $tt {clkbuf_leaf_48_clk R clkbuf_leaf_53_clk L clkbuf_leaf_38_clk L clkbuf_leaf_41_clk R}]
cap_batch no38 [concat $load $tt {clkbuf_leaf_48_clk R clkbuf_leaf_53_clk L clkbuf_leaf_44_clk R}]
cap_batch all_dummies [concat $load $tt {clkbuf_leaf_48_clk R clkbuf_leaf_53_clk L clkload52 R clkload91 R clkload93 R}]
check RESTORED
exit
