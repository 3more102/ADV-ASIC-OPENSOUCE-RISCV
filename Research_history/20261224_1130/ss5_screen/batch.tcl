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

proc hold {label} {
 puts "SCREEN $label"
 report_worst_slack -max -digits 6
 report_worst_slack -min -digits 6
 report_tns -digits 6
 if {$::env(CORNER) eq "FF"} {
  puts "HOLD_SUMMARY $label"
  report_checks -path_delay min -slack_max 0 -group_count 3000 -endpoint_count 1 -format summary -digits 6
  puts "HOLD_SUMMARY_END"
 }
}
proc change {n vt} {
 global b db
 set i [$b findInst $n];set old [$i getMaster];set name [$old getName]
 set new [regsub {_[RLS]+$} $name "_$vt"]
 set m [$db findMaster $new]
 if {$m eq "NULL" || [$m getWidth]!=[$old getWidth] || [$m getHeight]!=[$old getHeight] || ![$i swapMaster $m]} {error "swap $n"}
 return $old
}
hold BASE
change _10568_ SL
change _10569_ SL
change _10574_ SL
change _10575_ SL
change _10576_ SL
change _10578_ SL
change _10656_ L
change _10657_ SL
change _10658_ L
change _10673_ L
change _10674_ SL
change _10675_ L
change _10682_ L
change _10683_ SL
change _10684_ L
change _10686_ L
change _10687_ SL
change _10689_ L
change _10695_ L
change _10696_ SL
change _10697_ L

hold BATCH
if {$::env(CORNER) eq "SS"} {
 foreach f {2223 2230 2240 2250 2260 2280 2300} {
  create_clock -name clk -period [expr {1e6/$f}] [get_ports clk]
  set_clock_uncertainty 50 [get_clocks clk];set_propagated_clock [all_clocks]
  hold "SS_POINT_$f"
 }
}
exit
