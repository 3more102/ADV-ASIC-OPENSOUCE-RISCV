set_thread_count 4
set platform $::env(PLATFORM)
set mode $::env(MODE)
read_liberty $platform/lib/NangateOpenCellLibrary_typical.lib
read_db joint.global.odb
# OpenROAD can retain a disconnected formal constant net after tie mapping.
# Remove only zero-terminal nets, never connected power or ground.
set blk [ord::get_db_block]
foreach net [$blk getNets] {
 if {([$net getSigType] eq "GROUND" || [$net getSigType] eq "POWER") && [llength [$net getITerms]]==0 && [llength [$net getBTerms]]==0} {
   puts "REMOVING_ORPHAN_CONSTANT_NET [$net getName]"
   odb::dbNet_destroy $net
 }
}
read_sdc ../flow.sdc
source $platform/setRC.tcl
set freq 1300
create_clock -name clk -period [expr {1000.0/$freq}] [get_ports clk]
set_clock_uncertainty 0.050 [get_clocks clk]
set_input_delay -clock clk -max 0.20 [get_ports {reset instr_valid instr[*] mem_ready mem_rdata[*]}]
set_input_delay -clock clk -min 0.08 [get_ports {reset instr_valid instr[*] mem_ready mem_rdata[*]}]
set_output_delay -clock clk -max 0.20 [all_outputs]
set_output_delay -clock clk -min 0.08 [all_outputs]
set_load 0.01 [all_outputs]
set_propagated_clock [all_clocks]
set_routing_layers -signal metal2-metal6 -clock metal3-metal6
global_route
estimate_parasitics -global_routing
report_worst_slack -max -digits 6
report_worst_slack -min -digits 6
repair_timing -setup -setup_margin 0.005 -max_utilization 65 -max_passes 3
detailed_placement
global_route
estimate_parasitics -global_routing
repair_timing -hold -hold_margin 0.010 -max_utilization 65 -max_buffer_percent 15
detailed_placement
global_route
estimate_parasitics -global_routing
report_worst_slack -max -digits 6
report_worst_slack -min -digits 6
detailed_route -output_drc "$mode.drc" -or_seed 17 -droute_end_iter 20
write_db "$mode.odb"
write_verilog "$mode.v"
extract_parasitics -ext_model_file $platform/rcx_patterns.rules
write_spef "$mode.spef"
read_spef "$mode.spef"
report_checks -path_delay max -format full_clock_expanded -digits 6 > "$mode.setup.rpt"
report_checks -path_delay min -format full_clock_expanded -digits 6 > "$mode.hold.rpt"
report_checks -path_delay max -format json -group_count 10 > "$mode.setup.json"
report_checks -path_delay min -format json -group_count 10 > "$mode.hold.json"
report_worst_slack -max -digits 6
report_worst_slack -min -digits 6
report_tns -digits 6
report_design_area
report_parasitic_annotation -report_unannotated
check_setup -verbose
report_check_types -violators -max_slew -max_capacitance -min_pulse_width
exit
