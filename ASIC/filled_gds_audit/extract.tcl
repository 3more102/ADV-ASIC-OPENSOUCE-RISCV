set_thread_count 1
set platform $::env(PLATFORM)
read_liberty $platform/lib/NangateOpenCellLibrary_typical.lib
read_db filled.odb
read_sdc /tmp/RISCV_DATA_PACKAGE/ASIC/flow.sdc
source $platform/setRC.tcl
create_clock -name clk -period [expr {1000.0/2067}] [get_ports clk]
set_clock_uncertainty 0.050 [get_clocks clk]
set_input_delay -clock clk -max 0.20 [get_ports {reset instr_valid instr[*] mem_ready mem_rdata[*]}]
set_input_delay -clock clk -min 0.08 [get_ports {reset instr_valid instr[*] mem_ready mem_rdata[*]}]
set_output_delay -clock clk -max 0.20 [all_outputs]
set_output_delay -clock clk -min 0.08 [all_outputs]
set_load 0.01 [all_outputs]
set_propagated_clock [all_clocks]
extract_parasitics -ext_model_file $platform/rcx_patterns.rules
write_spef filled.spef
read_spef filled.spef
report_worst_slack -max -digits 6
report_worst_slack -min -digits 6
report_tns -digits 6
report_check_types -violators -max_slew -max_capacitance -min_pulse_width
report_parasitic_annotation -report_unannotated
check_setup -verbose
exit
