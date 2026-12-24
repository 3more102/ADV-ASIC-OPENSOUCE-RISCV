set_thread_count 1
foreach f [lsort [glob multiVT/lib/NLDM/*]] {read_liberty $f}
read_db base.odb
set b [ord::get_db_block];set db [ord::get_db]
foreach {n old new} {
 _11422_ DFFHQx4_ASAP7_75t_SL DFFHQx4_ASAP7_75t_R
 _11421_ DFFHQx4_ASAP7_75t_SL DFFHQx4_ASAP7_75t_R
 _11940_ DFFHQx4_ASAP7_75t_SL DFFHQx4_ASAP7_75t_R
 _12431_ DFFHQx4_ASAP7_75t_SL DFFHQx4_ASAP7_75t_L
 _10977_ DFFHQx4_ASAP7_75t_SL DFFHQx4_ASAP7_75t_R
 _11505_ DFFHQx4_ASAP7_75t_SL DFFHQx4_ASAP7_75t_R
 _11420_ DFFHQx4_ASAP7_75t_SL DFFHQx4_ASAP7_75t_R
 _11415_ DFFHQx4_ASAP7_75t_SL DFFHQx4_ASAP7_75t_R
 _12451_ DFFHQx4_ASAP7_75t_SL DFFHQx4_ASAP7_75t_R
 _13152_ DFFHQx4_ASAP7_75t_SL DFFHQx4_ASAP7_75t_R
 clkbuf_leaf_53_clk BUFx8_ASAP7_75t_SL BUFx8_ASAP7_75t_L
 clkbuf_leaf_44_clk BUFx8_ASAP7_75t_L BUFx8_ASAP7_75t_SL
 clkbuf_2_0_0_clk BUFx24_ASAP7_75t_SL BUFx24_ASAP7_75t_R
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
