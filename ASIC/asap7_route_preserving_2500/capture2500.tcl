set_thread_count 1
foreach f [lsort [glob multiVT/lib/NLDM/*]] {read_liberty $f}
read_db routed.odb
source multiVT/setRC.tcl
read_spef routed.spef
read_sdc flow.sdc
create_clock -name clk -period 400.0000000000000 [get_ports clk]
set_clock_uncertainty 50 [get_clocks clk]
set_propagated_clock [all_clocks]
report_checks -path_delay max -format full_clock_expanded -digits 6
save_image -area {0 0 64 64} -width 1400 asap7_native_route.png
save_image -area {42 42 58 62} -width 1100 asap7_native_detail.png
exit
