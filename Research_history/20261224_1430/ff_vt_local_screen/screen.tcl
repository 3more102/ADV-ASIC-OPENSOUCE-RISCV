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
 puts "LOCAL_VT $label"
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
# Actual newly exposed FF minimum paths from the 2538 fresh route.
foreach n {_11327_ _11007_ _11002_ _11499_ _12155_ _11342_ _10995_ _11492_ _11001_ _11498_ _11967_ _11357_ _11335_ _11046_ _11606_ _11376_ _12069_ _11014_ _11326_ _11006_ _12053_ _11030_ _12162_ _12057_} {
 set i [$b findInst $n]
 if {$i eq "NULL"} {error "missing $n"}
 set old [$i getMaster];set oldname [$old getName]
 set root [string range $oldname 0 [expr {[string last _ $oldname]-1}]]
 foreach vt {R L SL} {
  set dest [$db findMaster ${root}_${vt}]
  if {$dest eq "NULL" || [$dest getName] eq $oldname} {continue}
  if {![$i swapMaster $dest]} {error "swap failed $n"}
  check "$n $oldname -> [$dest getName]"
  if {![$i swapMaster $old]} {error "restore failed $n"}
 }
}
check RESTORED
exit
