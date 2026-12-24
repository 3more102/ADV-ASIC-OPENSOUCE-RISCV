set_thread_count 1
foreach f [lsort [glob $::env(CORNER_LIB_DIR)/*]] {read_liberty $f}
report_units
read_db routed.odb
read_sdc flow.sdc
source multiVT/setRC.tcl
read_spef routed.spef
set_propagated_clock [all_clocks]
report_parasitic_annotation -report_unannotated
check_setup -verbose
foreach f {2536 2300 2100 2000 1900 1800 1600 1400 1200 1000} {
 create_clock -name clk -period [expr {1e6/$f}] [get_ports clk]
 set_clock_uncertainty 50 [get_clocks clk]
 set_propagated_clock [all_clocks]
 puts "CORNER_POINT $::env(CORNER) $f"
 report_worst_slack -max -digits 6
 report_worst_slack -min -digits 6
 report_tns -digits 6
}
puts "ELECTRICAL_BEGIN"
report_check_types -violators -max_slew -max_capacitance -min_pulse_width
puts "ELECTRICAL_END"
report_checks -path_delay min -group_count 12 -format full_clock_expanded -digits 6
report_checks -path_delay max -group_count 12 -format full_clock_expanded -digits 6
exit
