set_thread_count 4
set platform $::env(PLATFORM)
read_liberty $platform/lib/NangateOpenCellLibrary_typical.lib
read_db ../clone_eco/carry1000.odb
read_sdc ../flow.sdc
source $platform/setRC.tcl
read_spef ../clone_eco/carry1000.spef
create_clock -name clk -period [expr {1000.0/1250}] [get_ports clk]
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
# Focus only on the four serial muxes in the measured 1204 MHz path.
foreach name {_13581_ _13582_ _13583_ _13584_} {
 replace_cell $name MUX2_X2
 puts "TARGETED_MUX_RESIZE $name MUX2_X2"
}
detailed_placement
global_route -congestion_iterations 60
estimate_parasitics -global_routing
report_worst_slack -max -digits 6
report_worst_slack -min -digits 6
detailed_route -output_drc carry1000.drc -or_seed 17 -droute_end_iter 20
write_db carry1000.odb
write_verilog carry1000.v
extract_parasitics -ext_model_file $platform/rcx_patterns.rules
write_spef carry1000.spef
read_spef carry1000.spef
report_worst_slack -max -digits 6
report_worst_slack -min -digits 6
report_tns -digits 6
report_check_types -violators -max_slew -max_capacitance -min_pulse_width
report_design_area
exit
