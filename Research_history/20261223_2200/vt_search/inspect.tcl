set_thread_count 1
set R /tmp/RISCV_DATA_PACKAGE
set plat $R/Research_history/20261223_2030/ASAP7_multiVT_platform
set prev $R/ASIC/asap7_route_preserving_2195
foreach f [lsort [glob $plat/lib/NLDM/*]] {read_liberty $f}
read_db $prev/target.odb
read_sdc $prev/flow_1900.sdc
create_clock -name clk -period [expr {1e6/2195}] [get_ports clk]
set_clock_uncertainty 50 [get_clocks clk]
source $plat/setRC.tcl
read_spef $prev/target.spef
set_propagated_clock [all_clocks]
report_checks -path_delay max -group_count 25 -endpoint_count 1 -format full_clock_expanded -digits 4
puts HOLD_START
report_checks -path_delay min -group_count 10 -endpoint_count 1 -format full_clock_expanded -digits 4
exit
