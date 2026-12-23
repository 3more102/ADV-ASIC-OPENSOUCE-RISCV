set_thread_count 3
set platform [file normalize platform]
foreach f [lsort [glob multiVT/lib/NLDM/*]] {read_liberty $f}
report_units
read_lef $platform/lef/asap7_tech_1x_201209.lef
read_lef $platform/lef/asap7sc7p5t_28_R_1x_220121a.lef
read_lef multiVT/lef/asap7sc7p5t_28_L_1x_220121a.lef
read_lef multiVT/lef/asap7sc7p5t_28_SL_1x_220121a.lef
read_verilog mapped_clone.v
link_design riscv_core
read_sdc flow.sdc
create_clock -name clk -period [expr {1e6/2500}] [get_ports clk]
set_clock_uncertainty 50 [get_clocks clk]
initialize_floorplan -die_area {0 0 64 64} -core_area {1 1 63 63} -site asap7sc7p5t
source $platform/openRoad/make_tracks.tcl
place_pins -hor_layers M4 -ver_layers M5
write_pin_placement pins.tcl
source $platform/setRC.tcl
set_dont_use {*x1p*_ASAP7* *xp*_ASAP7* SDF* ICG*}
repair_tie_fanout -separation 0.5 TIEHIx1_ASAP7_75t_R/H
repair_tie_fanout -separation 0.5 TIELOx1_ASAP7_75t_R/L
global_placement -density 0.55 -timing_driven
estimate_parasitics -placement
repair_design
set_placement_padding -global -left 1 -right 1
detailed_placement
write_db placed.odb
clock_tree_synthesis -root_buf BUFx24_ASAP7_75t_SL -buf_list {BUFx2_ASAP7_75t_L BUFx4_ASAP7_75t_L BUFx8_ASAP7_75t_L BUFx12_ASAP7_75t_L BUFx16f_ASAP7_75t_L BUFx24_ASAP7_75t_L BUFx24_ASAP7_75t_SL} -sink_clustering_enable -sink_clustering_buffer BUFx8_ASAP7_75t_L -sink_clustering_size 24 -sink_clustering_max_diameter 15
set_propagated_clock [all_clocks]
detailed_placement
write_db cts.odb
set_global_routing_layer_adjustment M2-M7 0.25
set_routing_layers -signal M2-M7 -clock M4-M7
global_route
estimate_parasitics -global_routing
report_worst_slack -max -digits 6
report_worst_slack -min -digits 6
report_design_area
write_db common.odb
write_verilog common.v
exit
