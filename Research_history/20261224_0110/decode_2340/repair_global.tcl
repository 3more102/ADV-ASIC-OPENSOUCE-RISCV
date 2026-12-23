set_thread_count 3
set platform [file normalize platform]
foreach f [lsort [glob multiVT/lib/NLDM/*]] {read_liberty $f}
report_units
read_db common.odb
read_sdc flow.sdc
create_clock -name clk -period [expr {1e6/2300}] [get_ports clk]
set_clock_uncertainty 50 [get_clocks clk]
source $platform/setRC.tcl
set_dont_use {*x1p*_ASAP7* *xp*_ASAP7* SDF* ICG*}
set_propagated_clock [all_clocks]
set_global_routing_layer_adjustment M2-M7 0.25
set_routing_layers -signal M2-M7 -clock M4-M7
global_route
estimate_parasitics -global_routing
repair_timing -setup -max_passes 5 -max_utilization 65 -repair_tns 100
set_placement_padding -global -left 1 -right 1
detailed_placement
global_route
estimate_parasitics -global_routing
repair_timing -hold -hold_margin 5 -max_buffer_percent 20 -max_utilization 65
set_placement_padding -global -left 1 -right 1
detailed_placement
global_route
estimate_parasitics -global_routing
report_worst_slack -max -digits 6
report_worst_slack -min -digits 6
report_tns -digits 6
report_check_types -violators -max_slew -max_capacitance -min_pulse_width
report_checks -path_delay max -format full_clock_expanded -digits 6
report_design_area
write_db repaired.odb
write_verilog repaired.v
exit
