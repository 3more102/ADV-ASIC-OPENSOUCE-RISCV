set_thread_count 1
set platform [file normalize platform]
foreach f [lsort [glob $platform/lib/NLDM/*]] {read_liberty $f}
report_units
read_db routed.odb
source $platform/setRC.tcl
read_spef routed.spef
foreach freq {1800 1900 1950 1975 1978 1979 1980 1981 2000} {
 set period [expr {1000000.0/$freq}]
 create_clock -name clk -period $period [get_ports clk]
 set_clock_uncertainty 50 [get_clocks clk]
 set_input_delay -clock clk -max 200 [get_ports {reset instr_valid instr[*] mem_ready mem_rdata[*]}]
 set_input_delay -clock clk -min 80 [get_ports {reset instr_valid instr[*] mem_ready mem_rdata[*]}]
 set_output_delay -clock clk -max 200 [all_outputs]
 set_output_delay -clock clk -min 80 [all_outputs]
 set_load 10 [all_outputs]
 set_propagated_clock [all_clocks]
 puts "FREQUENCY_MHZ $freq PERIOD_PS $period"
 report_worst_slack -max -digits 6
 report_worst_slack -min -digits 6
 report_tns -digits 6
}
exit
