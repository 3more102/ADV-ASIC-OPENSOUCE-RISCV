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
 puts "BATCH $label"
 report_worst_slack -max -digits 6
 report_worst_slack -min -digits 6
 report_tns -digits 6
}
proc try_batch {label entries} {
 global b db
 set saved {}
 foreach {n vt} $entries {
  set i [$b findInst $n];set orig [$i getMaster];set old [$orig getName]
  set new [regsub {_[RLS]+$} $old "_$vt"]
  if {$old eq $new} {continue}
  set dest [$db findMaster $new]
  if {$dest eq "NULL" || [$dest getWidth]!=[$orig getWidth] || [$dest getHeight]!=[$orig getHeight] || ![$i swapMaster $dest]} {error "invalid master $n $new"}
  lappend saved [list $i $orig]
 }
 check $label
 foreach item $saved {lassign $item i orig; if {![$i swapMaster $orig]} {error "restore"}}
}
check BASE
set pc {_10691_ L _10692_ SL _10693_ L _10704_ L _10705_ SL _10706_ L _10678_ L _10679_ SL _10680_ L}
set carry {_10514_ L _10515_ SL _10546_ L _10547_ SL _10537_ L _10538_ SL _10518_ L _10519_ SL _10529_ L _10530_ SL _05849_ L _05860_ SL}
set tree {_06360_ L _06371_ L}
try_batch pc $pc
try_batch carry $carry
try_batch both [concat $pc $carry]
try_batch pc_minimal {_10691_ L _10692_ SL _10693_ L}
try_batch launchL {_13086_ L}
try_batch launchSL {_13086_ SL}
try_batch all_L [concat $pc $carry $tree {_13086_ L}]
try_batch all_SL [concat $pc $carry $tree {_13086_ SL}]
try_batch no_launch [concat $pc $carry $tree]
try_batch launch_pc [concat $pc {_13086_ L}]
check RESTORED
exit
