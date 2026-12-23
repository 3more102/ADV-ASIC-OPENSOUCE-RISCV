set_thread_count 1
foreach f [lsort [glob platform/lib/NLDM/*]] {read_liberty $f}
report_units
read_db routed.odb
read_sdc flow_1800.sdc
source platform/setRC.tcl
read_spef routed.spef
set_propagated_clock [all_clocks]
puts REG_TO_REG
report_checks -from [all_registers] -to [all_registers] -path_delay max -format full_clock_expanded -digits 6
puts REG_TO_OUTPUT
report_checks -from [all_registers] -to [all_outputs] -path_delay max -format full_clock_expanded -digits 6
puts INPUT_TO_REG
report_checks -from [all_inputs] -to [all_registers] -path_delay max -format full_clock_expanded -digits 6
exit
