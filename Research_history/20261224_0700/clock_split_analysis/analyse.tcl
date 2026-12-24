set_thread_count 1
foreach f [lsort [glob multiVT/lib/NLDM/*]] {read_liberty $f}
read_db routed.odb
read_sdc flow.sdc
create_clock -name clk -period [expr {1e6/2532}] [get_ports clk]
set_clock_uncertainty 50 [get_clocks clk]
source multiVT/setRC.tcl
read_spef routed.spef
set_propagated_clock [all_clocks]
foreach n {_12435_ _13392_ _13393_ _13395_ _12116_ _12113_ pc_output_clone_12 pc_output_clone_17 pc_output_clone_21 pc_output_clone_24} {
 puts "ENDPOINT_D $n"
 report_checks -to [get_pins $n/D] -path_delay max -format full_clock_expanded -digits 6
 report_checks -to [get_pins $n/D] -path_delay min -format full_clock_expanded -digits 6
}
set b [ord::get_db_block]
foreach n {clkbuf_leaf_39_clk clkbuf_leaf_52_clk clkbuf_leaf_49_clk clkbuf_leaf_56_clk clkbuf_leaf_58_clk clkbuf_3_6__f_clk clkbuf_2_3_0_clk} {
 set i [$b findInst $n]; puts "CLOCK_CELL $n [$i getLocation]"
 foreach it [$i getITerms] {
  set net [$it getNet]; if {$net eq "NULL"} continue
  puts "PIN [[$it getMTerm] getName] NET [$net getName] FANOUT [llength [$net getITerms]]"
 }
}
exit
