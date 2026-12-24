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


set common [concat $load $tt {clkbuf_leaf_53_clk L}]
cap_batch base53 $common
cap_batch capture44 [concat $common {clkbuf_leaf_44_clk SL}]
foreach node {clkbuf_2_0_0_clk clkbuf_2_1_0_clk clkbuf_2_2_0_clk clkbuf_3_7__f_clk} {
 foreach v {R L} {cap_batch "$node/$v" [concat $common [list $node $v]]}
}
cap_batch capture48 [concat $common {clkbuf_leaf_48_clk R clkbuf_leaf_44_clk SL}]
cap_batch capture44_38 [concat $common {clkbuf_leaf_38_clk L clkbuf_leaf_44_clk SL}]
cap_batch capture44_41 [concat $common {clkbuf_leaf_41_clk R clkbuf_leaf_44_clk SL}]
cap_batch leaf40_relief [concat $common {clkbuf_leaf_40_clk L _11435_ R _11440_ R}]
check RESTORED
exit
