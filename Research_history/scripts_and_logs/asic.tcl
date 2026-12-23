set_thread_count 4
set platform $::env(PLATFORM)
read_liberty $platform/lib/NangateOpenCellLibrary_typical.lib
read_lef $platform/lef/NangateOpenCellLibrary.tech.lef
read_lef $platform/lef/NangateOpenCellLibrary.macro.lef
read_verilog mapped_tie.v
link_design riscv_core
read_sdc ../flow.sdc
initialize_floorplan -die_area {0 0 250 250} -core_area {5 5 245 245} -site FreePDK45_38x28_10R_NP_162NW_34O
source $platform/make_tracks.tcl
place_pins -hor_layers metal3 -ver_layers metal2 -random_seed 17
write_pin_placement pins.tcl
source $platform/setRC.tcl
repair_tie_fanout -separation 5 LOGIC0_X1/Z
repair_tie_fanout -separation 5 LOGIC1_X1/Z
global_placement -density 0.45 -timing_driven
estimate_parasitics -placement
repair_design
detailed_placement
clock_tree_synthesis -root_buf CLKBUF_X3 -buf_list {CLKBUF_X1 CLKBUF_X2 CLKBUF_X3} -sink_clustering_enable
set_propagated_clock [all_clocks]
detailed_placement
set_routing_layers -signal metal2-metal6 -clock metal3-metal6
global_route
estimate_parasitics -global_routing
report_worst_slack -max -digits 6
report_worst_slack -min -digits 6
write_db common.odb
exit
