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
foreach n {38 57 67 68 77 44} { change clkbuf_leaf_${n}_clk SL }
hold CLOCK_SIX
foreach n {_12101_ _12108_ _13395_ _12114_ _12122_ _12115_ _12113_ _12105_ _12096_ _12109_ _12112_ _12106_ _12124_ _12100_ _12119_ _13388_ _12104_ _12102_ _12117_ _13386_ _12097_ _12121_ _12110_ _12126_ _12103_ _12095_ _12107_ _13385_ _13390_ _13384_ _12118_ _12092_ _13387_ _13408_ _12094_ _12098_ _13402_ _13404_ _13406_ _13392_ _12099_ _13409_ _13382_ _13397_ _13396_ _13403_ _12120_ _13383_ _12093_ _12091_ _13410_ _12125_ _13401_ _13400_ _12116_ _13389_ _13399_ _12111_ _13381_ _13407_ _13391_ _13398_ _13394_ _13405_ _13393_} {change $n L}
hold SELF_65
if {$::env(CORNER) eq "TT"} {
 foreach f {2500 2470 2465 2464 2450} {
  create_clock -name clk -period [expr {1e6/$f}] [get_ports clk]
  set_clock_uncertainty 50 [get_clocks clk];set_propagated_clock [all_clocks]
  hold "TT_POINT_$f"
 }
} else {
 if {$::env(CORNER) eq "SS"} {
  foreach f {2083 2084 2085 2086 2090} {
   create_clock -name clk -period [expr {1e6/$f}] [get_ports clk]
   set_clock_uncertainty 50 [get_clocks clk];set_propagated_clock [all_clocks]
   hold "SS_POINT_$f"
  }
 }
}
exit
