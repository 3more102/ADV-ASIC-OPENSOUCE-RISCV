set_thread_count 2
set platform $::env(PLATFORM)
read_liberty $platform/lib/NangateOpenCellLibrary_typical.lib
read_db ../timing725_twobuf/electrical_eco.odb
read_sdc ../../flow.sdc
source $platform/setRC.tcl
read_spef ../timing725_twobuf/electrical_eco.spef
create_clock -name clk -period [expr {1000.0/760}] [get_ports clk]
set_clock_uncertainty 0.050 [get_clocks clk]
set_input_delay -clock clk -max 0.20 [get_ports {reset instr_valid instr[*] mem_ready mem_rdata[*]}]
set_input_delay -clock clk -min 0.08 [get_ports {reset instr_valid instr[*] mem_ready mem_rdata[*]}]
set_output_delay -clock clk -max 0.20 [all_outputs]
set_output_delay -clock clk -min 0.08 [all_outputs]
set_load 0.01 [all_outputs]
set_propagated_clock [all_clocks]
set_routing_layers -signal metal2-metal6 -clock metal3-metal6
report_worst_slack -max -digits 6
report_worst_slack -min -digits 6
global_route -start_incremental
repair_timing -setup -setup_margin 0.010 -max_utilization 65 -max_buffer_percent 5
repair_timing -hold -hold_margin 0.008 -max_utilization 65 -max_buffer_percent 5
repair_design -cap_margin 3 -slew_margin 0 -max_utilization 65
detailed_placement
global_route -end_incremental
estimate_parasitics -global_routing
report_worst_slack -max -digits 6
report_worst_slack -min -digits 6
detailed_route -output_drc electrical_eco.drc -or_seed 17 -droute_end_iter 15
write_db electrical_eco.odb
write_verilog electrical_eco.v
extract_parasitics -ext_model_file $platform/rcx_patterns.rules
write_spef electrical_eco.spef
read_spef electrical_eco.spef
report_worst_slack -max -digits 6
report_worst_slack -min -digits 6
report_tns -digits 6
report_check_types -violators -max_slew -max_capacitance -min_pulse_width
report_design_area
exit
