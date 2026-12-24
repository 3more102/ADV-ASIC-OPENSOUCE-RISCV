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
change _06405_ L
change _06416_ SL
change _06427_ L
change _10584_ L
change _10585_ SL
change _10586_ L
change _10589_ L
change _10590_ SL
change _10591_ L
change _10593_ L
change _10594_ SL
change _10595_ L
change _10708_ L
change _10709_ SL
change _10711_ L
change _10713_ L
change _10714_ SL
change _10715_ L
change _10717_ L
change _10718_ SL
change _10719_ L

hold BATCH
if {$::env(CORNER) eq "SS"} {
 foreach f {2206 2210 2220 2230 2240 2250 2260} {
  create_clock -name clk -period [expr {1e6/$f}] [get_ports clk]
  set_clock_uncertainty 50 [get_clocks clk];set_propagated_clock [all_clocks]
  hold "SS_POINT_$f"
 }
}
exit
