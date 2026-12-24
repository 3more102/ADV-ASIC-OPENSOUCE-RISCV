set_thread_count 1
set plat [file normalize multiVT]
foreach f [lsort [glob $plat/lib/NLDM/*]] {read_liberty $f}
read_db base.odb
set b [ord::get_db_block];set db [ord::get_db]
# Only dummy CTS cells with no output net and no architectural data connections.
foreach n {clkload2 clkload75 clkload80 clkload81 clkload83 clkload85 clkload87} {
 set i [$b findInst $n]; if {$i eq "NULL"} {error "missing dummy load $n"}
 set a [$i findITerm A];set y [$i findITerm Y];set net [$a getNet]
 if {$net eq "NULL" || [$y getNet] ne "NULL"} {error "load not dummy $n"}
 set distinct 0
 foreach it [$i getITerms] {if {[$it getNet] ne "NULL"} {incr distinct}}
 if {$distinct!=1} {error "unexpected connected port $n"}
 
 puts "REMOVE_CTS_DUMMY $n [[$i getMaster] getName] [$net getName]"
 odb::dbInst_destroy $i
}
write_db routed.odb
write_def routed.def
write_verilog routed.v
read_sdc flow.sdc
source $plat/setRC.tcl
set_propagated_clock [all_clocks]
extract_parasitics -ext_model_file $plat/rcx_patterns.rules
write_spef routed.spef
read_spef routed.spef
foreach f {2532 2533 2535 2540} {
 create_clock -name clk -period [expr {1e6/$f}] [get_ports clk]
 set_clock_uncertainty 50 [get_clocks clk]
 set_propagated_clock [all_clocks]
 puts "FREQUENCY $f"
 report_worst_slack -max -digits 6
 report_worst_slack -min -digits 6
 report_tns -digits 6
 report_check_types -violators -max_slew -max_capacitance -min_pulse_width
}
report_checks -path_delay min -group_count 10 -format full_clock_expanded -digits 6
report_checks -path_delay max -group_count 5 -format full_clock_expanded -digits 6
exit
