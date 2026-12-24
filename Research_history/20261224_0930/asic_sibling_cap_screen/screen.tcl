set_thread_count 1
foreach f [lsort [glob multiVT/lib/NLDM/*]] {read_liberty $f}
read_db base.odb
source multiVT/setRC.tcl
read_sdc flow.sdc
create_clock -name clk -period [expr {1e6/2537}] [get_ports clk]
set_clock_uncertainty 50 [get_clocks clk]
set_propagated_clock [all_clocks]
read_spef base.spef
set b [ord::get_db_block];set db [ord::get_db]
proc check {label} {
 puts "SCREEN $label"
 report_worst_slack -max -digits 6
 report_worst_slack -min -digits 6
 report_tns -digits 6
}
check BASE
set branch [$b findNet clknet_3_6__leaf_clk]
set children {}
foreach t [$branch getITerms] {
 set i [$t getInst]
 if {[string match "clkbuf_leaf_*" [$i getName]] && [$i getName] ne "clkbuf_leaf_39_clk"} {lappend children [$i getName]}
}
foreach n [lsort -unique $children] {
 set i [$b findInst $n];set orig [$i getMaster];set old [$orig getName]
 foreach newvt {R L} {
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
