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
change _05682_ SL
change _07696_ SL
change _07697_ SL
change _07706_ SL
change _07707_ SL
change _07709_ SL
change _07711_ SL
change _07712_ SL
change _07714_ SL
change _10615_ L
change _10616_ SL
change _10617_ SL
change _10619_ L
change _10620_ SL
change _10622_ SL
change _10624_ L
change _10625_ SL
change _10626_ SL
change _10628_ L
change _10629_ SL
change _10630_ SL
change _10633_ L
change _10634_ SL
change _10635_ SL
change _10700_ L
change _10701_ SL
change _10702_ SL
change max_cap12 SL

hold BATCH
if {$::env(CORNER) eq "SS"} {
 foreach f {2154 2160 2170 2180 2190 2200 2220 2250} {
  create_clock -name clk -period [expr {1e6/$f}] [get_ports clk]
  set_clock_uncertainty 50 [get_clocks clk];set_propagated_clock [all_clocks]
  hold "SS_POINT_$f"
 }
}
exit
