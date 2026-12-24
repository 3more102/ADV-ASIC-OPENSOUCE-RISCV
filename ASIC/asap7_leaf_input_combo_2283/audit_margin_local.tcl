set_thread_count 1
set plat [file normalize multiVT]
foreach f [lsort [glob $plat/lib/NLDM/*]] {read_liberty $f}
read_db routed.odb
source $plat/setRC.tcl
read_sdc flow.sdc
read_spef routed.spef
foreach type {early late} {
 set ratio [expr {$type eq "early" ? 0.98 : 1.02}]
 set_timing_derate -$type -cell_delay $ratio
 set_timing_derate -$type -net_delay $ratio
}
foreach f {2518 2519 2520 2521 2522 2523 2524 2525} {
 create_clock -name clk -period [expr {1e6/$f}] [get_ports clk]
 set_clock_uncertainty 50 [get_clocks clk]
 set_propagated_clock [all_clocks]
 puts "STRESS_BOUNDARY 2 $f"
 report_worst_slack -max -digits 6
 report_worst_slack -min -digits 6
 report_tns -digits 6
 puts "ELECTRICAL_BEGIN"
 report_check_types -violators -max_slew -max_capacitance -min_pulse_width
 puts "ELECTRICAL_END"
}
report_checks -path_delay min -group_count 10 -format full_clock_expanded -digits 6
report_checks -path_delay max -group_count 10 -format full_clock_expanded -digits 6
exit
