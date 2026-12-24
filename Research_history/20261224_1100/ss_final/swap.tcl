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
 _05682_ CKINVDCx8_ASAP7_75t_L CKINVDCx8_ASAP7_75t_SL
 _07696_ OR3x1_ASAP7_75t_L OR3x1_ASAP7_75t_SL
 _07697_ INVx3_ASAP7_75t_L INVx3_ASAP7_75t_SL
 _07706_ AO22x1_ASAP7_75t_R AO22x1_ASAP7_75t_SL
 _07707_ OA21x2_ASAP7_75t_R OA21x2_ASAP7_75t_SL
 _07709_ AO221x1_ASAP7_75t_R AO221x1_ASAP7_75t_SL
 _07711_ AO22x1_ASAP7_75t_R AO22x1_ASAP7_75t_SL
 _07712_ OA21x2_ASAP7_75t_R OA21x2_ASAP7_75t_SL
 _07714_ AO221x1_ASAP7_75t_R AO221x1_ASAP7_75t_SL
 _10615_ OA211x2_ASAP7_75t_R OA211x2_ASAP7_75t_L
 _10616_ INVx1_ASAP7_75t_R INVx1_ASAP7_75t_SL
 _10617_ OA211x2_ASAP7_75t_R OA211x2_ASAP7_75t_SL
 _10619_ OA211x2_ASAP7_75t_R OA211x2_ASAP7_75t_L
 _10620_ INVx1_ASAP7_75t_R INVx1_ASAP7_75t_SL
 _10622_ OA211x2_ASAP7_75t_R OA211x2_ASAP7_75t_SL
 _10624_ OA211x2_ASAP7_75t_R OA211x2_ASAP7_75t_L
 _10625_ INVx1_ASAP7_75t_R INVx1_ASAP7_75t_SL
 _10626_ OA211x2_ASAP7_75t_R OA211x2_ASAP7_75t_SL
 _10628_ OA211x2_ASAP7_75t_R OA211x2_ASAP7_75t_L
 _10629_ INVx1_ASAP7_75t_R INVx1_ASAP7_75t_SL
 _10630_ OA211x2_ASAP7_75t_R OA211x2_ASAP7_75t_SL
 _10633_ OA211x2_ASAP7_75t_R OA211x2_ASAP7_75t_L
 _10634_ INVx1_ASAP7_75t_R INVx1_ASAP7_75t_SL
 _10635_ OA211x2_ASAP7_75t_R OA211x2_ASAP7_75t_SL
 _10700_ OA211x2_ASAP7_75t_R OA211x2_ASAP7_75t_L
 _10701_ INVx1_ASAP7_75t_R INVx1_ASAP7_75t_SL
 _10702_ OA211x2_ASAP7_75t_R OA211x2_ASAP7_75t_SL
 max_cap12 BUFx12f_ASAP7_75t_L BUFx12f_ASAP7_75t_SL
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
