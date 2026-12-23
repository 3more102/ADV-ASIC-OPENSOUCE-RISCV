set_thread_count 2
set platform $::env(PLATFORM)
read_liberty $platform/lib/NangateOpenCellLibrary_typical.lib
read_db target.global.odb
read_sdc /tmp/RISCV_DATA_PACKAGE/ASIC/flow.sdc

source $platform/setRC.tcl
create_clock -name clk -period 0.4837934204160619 [get_ports clk]
set_clock_uncertainty 0.050 [get_clocks clk]
set_input_delay -clock clk -max 0.20 [get_ports {reset instr_valid instr[*] mem_ready mem_rdata[*]}]
set_input_delay -clock clk -min 0.08 [get_ports {reset instr_valid instr[*] mem_ready mem_rdata[*]}]
set_output_delay -clock clk -max 0.20 [all_outputs]
set_output_delay -clock clk -min 0.08 [all_outputs]
set_load 0.01 [all_outputs]
set_propagated_clock [all_clocks]
set_routing_layers -signal metal2-metal8 -clock metal3-metal8
set blk [ord::get_db_block]


detailed_route -output_drc carry1000.drc -or_seed 37 -droute_end_iter 20
# Remove only temporary obstruction at exact coordinates. No mask or rule suppression.
set removed 0
foreach o [$blk getObstructions] {
 set box [$o getBBox]
 if {[$box xMin]==285370 && [$box yMin]==233030 && [$box xMax]==285430 && [$box yMax]==233170} {
  odb::dbObstruction_destroy $o;incr removed
 }
}
if {$removed!=1} {error "expected exactly one temporary blockage, got $removed"}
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
