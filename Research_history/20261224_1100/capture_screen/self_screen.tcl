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
source self_targets.tcl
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
check BASE
foreach n [concat $clocks $captures] {
 set i [$b findInst $n];set orig [$i getMaster];set old [$orig getName]
 set iscap [expr {![string match "clkbuf*" $n]}]
 if {$iscap} {capture_slack $n}
 foreach newvt {R L SL} {
  set new [regsub {_[RLS]+$} $old "_$newvt"]
  if {$new eq $old} {continue}
  set dest [$db findMaster $new]
  if {$dest eq "NULL" || [$dest getWidth]!=[$orig getWidth] || [$dest getHeight]!=[$orig getHeight]} {continue}
  if {![$i swapMaster $dest]} {error "swap failed $n"}
  check "$n $old -> $new"
  if {$iscap} {capture_slack $n}
  if {![$i swapMaster $orig]} {error "restore failed $n"}
 }
}
check RESTORED
exit
