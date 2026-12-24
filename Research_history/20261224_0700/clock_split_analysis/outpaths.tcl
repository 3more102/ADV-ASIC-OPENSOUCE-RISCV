set_thread_count 1
foreach f [lsort [glob multiVT/lib/NLDM/*]] {read_liberty $f}
read_db routed.odb
read_sdc flow.sdc
create_clock -name clk -period [expr {1e6/2532}] [get_ports clk]
set_clock_uncertainty 50 [get_clocks clk]
source multiVT/setRC.tcl
read_spef routed.spef
set_propagated_clock [all_clocks]
report_checks -to [all_outputs] -path_delay max -group_count 102 -format full_clock_expanded -digits 6
exit
