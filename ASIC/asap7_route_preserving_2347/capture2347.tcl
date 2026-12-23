set_thread_count 1
foreach f [lsort [glob platform/lib/NLDM/*]] {read_liberty $f}
read_db target.odb
source platform/setRC.tcl
read_spef target.spef
read_sdc flow_1900.sdc
create_clock -name clk -period 426.07584149978697 [get_ports clk]
set_clock_uncertainty 50 [get_clocks clk]
set_propagated_clock [all_clocks]
report_checks -path_delay max -format full_clock_expanded -digits 6
save_image -area {0 0 64 64} -width 1400 asap7_native_route.png
save_image -area {42 42 58 62} -width 1100 asap7_native_detail.png
exit
