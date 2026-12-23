set_thread_count 2
set platform [file normalize platform]
set P /tmp/RISCV_DATA_PACKAGE
set orig $P/Research_history/20261223_1830/ASAP7_pilot/platform
foreach f [lsort [glob $platform/lib/NLDM/*]] {read_liberty $f}
read_lef $platform/lef/asap7_tech_1x_201209.lef
read_lef $orig/lef/asap7sc7p5t_28_R_1x_220121a.lef
read_lef $platform/lef/asap7sc7p5t_28_L_1x_220121a.lef
read_lef $platform/lef/asap7sc7p5t_28_SL_1x_220121a.lef
read_verilog cloned.v
link_design riscv_core
read_sdc flow_1900.sdc
create_clock -name clk -period [expr {1e6/2347}] [get_ports clk]
set_clock_uncertainty 50 [get_clocks clk]
initialize_floorplan -die_area {0 0 64 64} -core_area {1 1 63 63} -site asap7sc7p5t
source $orig/openRoad/make_tracks.tcl
place_pins -hor_layers M4 -ver_layers M5
write_pin_placement pins.tcl
source $platform/setRC.tcl
set_dont_use {*x1p*_ASAP7* *xp*_ASAP7* SDF* ICG*}
set_propagated_clock [all_clocks]
global_placement -density 0.55 -timing_driven
estimate_parasitics -placement
repair_design
detailed_placement
write_db placed.odb
set_global_routing_layer_adjustment M2-M7 0.25
set_routing_layers -signal M2-M7 -clock M4-M7
global_route
estimate_parasitics -global_routing
report_worst_slack -max -digits 6
report_worst_slack -min -digits 6
report_checks -path_delay max -format full_clock_expanded -digits 6
write_db global_before_repair.odb
repair_timing -setup -max_passes 5 -max_utilization 65 -repair_tns 100
detailed_placement
global_route
estimate_parasitics -global_routing
repair_timing -hold -hold_margin 5 -max_buffer_percent 20 -max_utilization 65
detailed_placement
global_route
estimate_parasitics -global_routing
report_worst_slack -max -digits 6
report_worst_slack -min -digits 6
report_tns -digits 6
report_check_types -violators -max_slew -max_capacitance -min_pulse_width
write_db global_after_repair.odb
write_verilog global_after_repair.v
exit
