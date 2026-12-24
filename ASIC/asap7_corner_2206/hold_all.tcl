set_thread_count 1
foreach f [lsort [glob $::env(CORNER_LIB_DIR)/*]] {read_liberty $f}
read_db routed.odb
read_sdc flow.sdc
source multiVT/setRC.tcl
read_spef routed.spef
create_clock -name clk -period [expr {1e6/2206}] [get_ports clk]
set_clock_uncertainty 50 [get_clocks clk]
set_propagated_clock [all_clocks]
help report_tns
help report_checks
report_checks -path_delay min -slack_max 0 -group_count 3000 -endpoint_count 1 -format summary -digits 6
exit
