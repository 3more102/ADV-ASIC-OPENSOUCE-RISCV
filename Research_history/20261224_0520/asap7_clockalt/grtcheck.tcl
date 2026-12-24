set_thread_count 1
foreach f [lsort [glob multiVT/lib/NLDM/*]] {read_liberty $f}
read_db changed_global.odb
read_sdc flow.sdc
create_clock -name clk -period 397.2983710766786 [get_ports clk]
set_clock_uncertainty 50 [get_clocks clk]
set_propagated_clock [all_clocks]
source multiVT/setRC.tcl
estimate_parasitics -global_routing
report_checks -path_delay max -group_count 5 -format full_clock_expanded -digits 6
report_checks -path_delay min -group_count 5 -format full_clock_expanded -digits 6
exit
