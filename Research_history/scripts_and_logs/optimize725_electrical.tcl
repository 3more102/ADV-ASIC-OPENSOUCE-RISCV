set_thread_count 2
set platform $::env(PLATFORM)
read_liberty $platform/lib/NangateOpenCellLibrary_typical.lib
read_db ../timing725/electrical_eco.odb
read_sdc ../../flow.sdc
source $platform/setRC.tcl
read_spef ../timing725/electrical_eco.spef
set_propagated_clock [all_clocks]
set_routing_layers -signal metal2-metal6 -clock metal3-metal6
# Guard existing final route: only this in-memory copy is changed.
global_route -start_incremental
repair_design -cap_margin 1 -slew_margin 4 -max_utilization 65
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
