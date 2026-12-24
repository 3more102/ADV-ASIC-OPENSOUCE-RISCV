set_thread_count 1
foreach f [lsort [glob multiVT/lib/NLDM/*]] {read_liberty $f}
read_db base.odb
set b [ord::get_db_block];set db [ord::get_db]
foreach {n old new} {
 _06405_ OA211x2_ASAP7_75t_R OA211x2_ASAP7_75t_L
 _06416_ INVx1_ASAP7_75t_R INVx1_ASAP7_75t_SL
 _06427_ OA211x2_ASAP7_75t_R OA211x2_ASAP7_75t_L
 _10584_ OA211x2_ASAP7_75t_R OA211x2_ASAP7_75t_L
 _10585_ INVx1_ASAP7_75t_R INVx1_ASAP7_75t_SL
 _10586_ OA211x2_ASAP7_75t_R OA211x2_ASAP7_75t_L
 _10589_ OA211x2_ASAP7_75t_R OA211x2_ASAP7_75t_L
 _10590_ INVx1_ASAP7_75t_R INVx1_ASAP7_75t_SL
 _10591_ OA211x2_ASAP7_75t_R OA211x2_ASAP7_75t_L
 _10593_ OA211x2_ASAP7_75t_R OA211x2_ASAP7_75t_L
 _10594_ INVx1_ASAP7_75t_R INVx1_ASAP7_75t_SL
 _10595_ OA211x2_ASAP7_75t_R OA211x2_ASAP7_75t_L
 _10708_ OA211x2_ASAP7_75t_R OA211x2_ASAP7_75t_L
 _10709_ INVx1_ASAP7_75t_R INVx1_ASAP7_75t_SL
 _10711_ OA211x2_ASAP7_75t_R OA211x2_ASAP7_75t_L
 _10713_ OA211x2_ASAP7_75t_R OA211x2_ASAP7_75t_L
 _10714_ INVx1_ASAP7_75t_R INVx1_ASAP7_75t_SL
 _10715_ OA211x2_ASAP7_75t_R OA211x2_ASAP7_75t_L
 _10717_ OA211x2_ASAP7_75t_R OA211x2_ASAP7_75t_L
 _10718_ INVx1_ASAP7_75t_R INVx1_ASAP7_75t_SL
 _10719_ OA211x2_ASAP7_75t_R OA211x2_ASAP7_75t_L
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
