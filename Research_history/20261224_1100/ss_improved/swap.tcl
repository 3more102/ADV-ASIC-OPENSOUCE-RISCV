set_thread_count 1
foreach f [lsort [glob multiVT/lib/NLDM/*]] {read_liberty $f}
read_db base.odb
set b [ord::get_db_block];set db [ord::get_db]
foreach {n old new} {
 _05771_ AND2x2_ASAP7_75t_R AND2x2_ASAP7_75t_SL
 _05715_ INVx1_ASAP7_75t_R INVx1_ASAP7_75t_SL
 clkbuf_leaf_38_clk BUFx8_ASAP7_75t_L BUFx8_ASAP7_75t_SL
 clkbuf_leaf_57_clk BUFx8_ASAP7_75t_L BUFx8_ASAP7_75t_SL
 clkbuf_leaf_67_clk BUFx8_ASAP7_75t_L BUFx8_ASAP7_75t_SL
 clkbuf_leaf_68_clk BUFx8_ASAP7_75t_L BUFx8_ASAP7_75t_SL
 clkbuf_leaf_77_clk BUFx8_ASAP7_75t_L BUFx8_ASAP7_75t_SL
} {
 set i [$b findInst $n]; set m [$i getMaster]; set dest [$db findMaster $new]
 if {[$m getName] ne $old || [$m getWidth]!=[$dest getWidth] || [$m getHeight]!=[$dest getHeight] || ![$i swapMaster $dest]} {error "unexpected swap $n"}
 puts "VT_CHANGE $n $old $new"
}
write_db routed.odb
write_def routed.def
write_verilog routed.v
source multiVT/setRC.tcl
read_sdc flow.sdc
set_propagated_clock [all_clocks]
extract_parasitics -ext_model_file multiVT/rcx_patterns.rules
write_spef routed.spef
read_spef routed.spef
exit
