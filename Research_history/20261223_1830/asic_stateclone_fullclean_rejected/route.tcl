set_thread_count 4
set platform $::env(PLATFORM)
read_liberty $platform/lib/NangateOpenCellLibrary_typical.lib
read_db target.global.odb
read_sdc ../flow.sdc

source $platform/setRC.tcl
create_clock -name clk -period 0.485436893 [get_ports clk]
set_clock_uncertainty 0.050 [get_clocks clk]
set_input_delay -clock clk -max 0.20 [get_ports {reset instr_valid instr[*] mem_ready mem_rdata[*]}]
set_input_delay -clock clk -min 0.08 [get_ports {reset instr_valid instr[*] mem_ready mem_rdata[*]}]
set_output_delay -clock clk -max 0.20 [all_outputs]
set_output_delay -clock clk -min 0.08 [all_outputs]
set_load 0.01 [all_outputs]
set_propagated_clock [all_clocks]
set_routing_layers -signal metal2-metal6 -clock metal3-metal6
set blk [ord::get_db_block]


# Reconstruct all ordinary signal/clock wires from global guides; PDN special wires unchanged.
set nclean 0
foreach net [$blk getNets] {
 set w [$net getWire]
 if {$w ne "NULL"} {odb::dbWire_destroy $w; incr nclean}
}
puts "CLEARED_ALL_REGULAR_WIRES $nclean"
global_route
detailed_route -output_drc carry1000.drc -or_seed 61 -droute_end_iter 20
write_db carry1000.odb
write_verilog carry1000.v
extract_parasitics -ext_model_file $platform/rcx_patterns.rules
write_spef carry1000.spef
read_spef carry1000.spef
report_worst_slack -max -digits 6
report_worst_slack -min -digits 6
report_tns -digits 6
report_check_types -violators -max_slew -max_capacitance -min_pulse_width
report_checks -path_delay max -format full_clock_expanded -digits 6
report_design_area
exit
