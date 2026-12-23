set_thread_count 1
set p [file normalize platform]
foreach f [lsort [glob $p/lib/NLDM/*]] {read_liberty $f}
read_db swapped_SL.odb
source $p/setRC.tcl
read_sdc /tmp/RISCV_DATA_PACKAGE/ASIC/asap7_pilot_1979/flow_1800.sdc
read_spef /tmp/RISCV_DATA_PACKAGE/ASIC/asap7_pilot_1979/routed.spef
create_clock -name clk -period [expr {1000000.0/2300}] [get_ports clk]
set_clock_uncertainty 50 [get_clocks clk]
set_propagated_clock [all_clocks]
report_checks -path_delay min -slack_max 0 -group_count 3000 -endpoint_count 1 -format json > allSL_hold_bad.json
report_checks -path_delay max -slack_max 20 -group_count 1000 -endpoint_count 1 -format json > allSL_setup_close.json
exit
