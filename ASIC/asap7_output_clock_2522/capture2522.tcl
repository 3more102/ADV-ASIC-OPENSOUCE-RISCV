set_thread_count 1
foreach f [lsort [glob multiVT/lib/NLDM/*]] {read_liberty $f}
read_db outff2_routed.odb
source multiVT/setRC.tcl
read_spef outff2_routed.spef
read_sdc flow.sdc
create_clock -name clk -period 396.5107057890563 [get_ports clk]
set_clock_uncertainty 50 [get_clocks clk]
set_propagated_clock [all_clocks]
report_checks -path_delay max -format full_clock_expanded -digits 6
save_image -area {0 0 64 64} -width 1400 asap7_native_route.png
save_image -area {15 45 60 64} -width 1400 asap7_native_detail.png
exit
