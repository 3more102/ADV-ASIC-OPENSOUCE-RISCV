set_thread_count 1
foreach f [lsort [glob multiVT/lib/NLDM/*]] {read_liberty $f}
read_db base.odb
source multiVT/setRC.tcl
read_sdc flow.sdc
set_propagated_clock [all_clocks]
read_spef base.spef
foreach type {early late} {
 set ratio [expr {$type eq "early" ? 0.98 : 1.02}]
 set_timing_derate -$type -cell_delay $ratio
 set_timing_derate -$type -net_delay $ratio
}
create_clock -name clk -period 400 [get_ports clk]
set_clock_uncertainty 50 [get_clocks clk]
set_propagated_clock [all_clocks]
report_worst_slack -max -digits 6
report_worst_slack -min -digits 6
report_tns -digits 6
report_checks -path_delay min -group_count 20 -format full_clock_expanded -digits 6
report_checks -path_delay max -group_count 15 -format full_clock_expanded -digits 6
exit
