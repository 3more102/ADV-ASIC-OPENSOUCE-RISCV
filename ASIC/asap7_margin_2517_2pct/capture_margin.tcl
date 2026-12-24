set_thread_count 1
foreach f [lsort [glob multiVT/lib/NLDM/*]] {read_liberty $f}
read_db routed.odb
source multiVT/setRC.tcl
read_spef routed.spef
read_sdc flow.sdc
create_clock -name clk -period [expr {1e6/2517}] [get_ports clk]
set_clock_uncertainty 50 [get_clocks clk]
set_propagated_clock [all_clocks]
set_timing_derate -early -cell_delay 0.98
set_timing_derate -late -cell_delay 1.02
set_timing_derate -early -net_delay 0.98
set_timing_derate -late -net_delay 1.02
report_checks -path_delay max -format full_clock_expanded -digits 6
save_image -area {0 0 64 64} -width 1400 asap7_native_route.png
save_image -area {15 45 60 64} -width 1400 asap7_native_detail.png
exit
