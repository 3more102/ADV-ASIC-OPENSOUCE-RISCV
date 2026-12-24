set_thread_count 1
foreach f [lsort [glob multiVT/lib/NLDM/*]] {read_liberty $f}
read_db base.odb
set b [ord::get_db_block];set db [ord::get_db]
foreach {n old new} {
 _10691_ OA211x2_ASAP7_75t_R OA211x2_ASAP7_75t_L
 _10692_ INVx1_ASAP7_75t_R INVx1_ASAP7_75t_SL
 _10693_ OA211x2_ASAP7_75t_R OA211x2_ASAP7_75t_L
 _10704_ OA211x2_ASAP7_75t_R OA211x2_ASAP7_75t_L
 _10705_ INVx1_ASAP7_75t_R INVx1_ASAP7_75t_SL
 _10706_ OA211x2_ASAP7_75t_R OA211x2_ASAP7_75t_L
 _10678_ OA211x2_ASAP7_75t_R OA211x2_ASAP7_75t_L
 _10679_ INVx1_ASAP7_75t_R INVx1_ASAP7_75t_SL
 _10680_ OA211x2_ASAP7_75t_R OA211x2_ASAP7_75t_L
 _10514_ OA21x2_ASAP7_75t_R OA21x2_ASAP7_75t_L
 _10515_ OA21x2_ASAP7_75t_R OA21x2_ASAP7_75t_SL
 _10546_ OA21x2_ASAP7_75t_R OA21x2_ASAP7_75t_L
 _10547_ OA21x2_ASAP7_75t_R OA21x2_ASAP7_75t_SL
 _10537_ OA21x2_ASAP7_75t_R OA21x2_ASAP7_75t_L
 _10538_ OA21x2_ASAP7_75t_R OA21x2_ASAP7_75t_SL
 _10518_ OA21x2_ASAP7_75t_R OA21x2_ASAP7_75t_L
 _10519_ OA21x2_ASAP7_75t_R OA21x2_ASAP7_75t_SL
 _10529_ OA21x2_ASAP7_75t_R OA21x2_ASAP7_75t_L
 _10530_ OA21x2_ASAP7_75t_R OA21x2_ASAP7_75t_SL
 _05849_ OA21x2_ASAP7_75t_R OA21x2_ASAP7_75t_L
 _05860_ OA21x2_ASAP7_75t_R OA21x2_ASAP7_75t_SL
 _06360_ NAND2x1_ASAP7_75t_R NAND2x1_ASAP7_75t_L
 _06371_ OA211x2_ASAP7_75t_R OA211x2_ASAP7_75t_L
 _13086_ DFFHQx4_ASAP7_75t_R DFFHQx4_ASAP7_75t_L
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
