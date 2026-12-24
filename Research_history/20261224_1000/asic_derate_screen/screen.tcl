set_thread_count 1
foreach f [lsort [glob multiVT/lib/NLDM/*]] {read_liberty $f}
read_db base.odb
source multiVT/setRC.tcl
read_sdc flow.sdc
set_propagated_clock [all_clocks]
read_spef base.spef
set b [ord::get_db_block];set db [ord::get_db]
proc check {label} {
 foreach {percent f} {2 2500 0 2536} {
  foreach type {early late} {
   set ratio [expr {$type eq "early" ? 1.0-$percent/100.0 : 1.0+$percent/100.0}]
   set_timing_derate -$type -cell_delay $ratio
   set_timing_derate -$type -net_delay $ratio
  }
  create_clock -name clk -period [expr {1e6/$f}] [get_ports clk]
  set_clock_uncertainty 50 [get_clocks clk]
  set_propagated_clock [all_clocks]
  puts "SCREEN $label DERATE $percent TARGET $f"
  report_worst_slack -max -digits 6
  report_worst_slack -min -digits 6
  report_tns -digits 6
 }
}
check BASE
# Exact endpoints of min paths 1/2 and the shared reset max path.
foreach n {_12467_ _10141_ _11941_ _12082_ _11506_ hold1 _08704_} {
 set i [$b findInst $n];set orig [$i getMaster];set old [$orig getName]
 foreach newvt {R L SL} {
  set new [regsub {_[RLS]+$} $old "_$newvt"]
  if {$new eq $old} {continue}
  set dest [$db findMaster $new]
  if {$dest eq "NULL" || [$dest getWidth]!=[$orig getWidth] || [$dest getHeight]!=[$orig getHeight]} {continue}
  if {![$i swapMaster $dest]} {error "swap failed $n"}
  check "$n $old -> $new"
  if {![$i swapMaster $orig]} {error "restore failed $n"}
  check "RESTORE $n"
 }
}
exit
