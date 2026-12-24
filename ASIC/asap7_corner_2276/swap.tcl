set_thread_count 1
foreach f [lsort [glob multiVT/lib/NLDM/*]] {read_liberty $f}
read_db base.odb
set b [ord::get_db_block];set db [ord::get_db]
foreach {n old new} {
 _09093_ AND2x2_ASAP7_75t_R AND2x2_ASAP7_75t_L
 _09104_ AO21x1_ASAP7_75t_R AO21x1_ASAP7_75t_L
 _09115_ AND2x2_ASAP7_75t_R AND2x2_ASAP7_75t_L
 _09126_ AO21x1_ASAP7_75t_R AO21x1_ASAP7_75t_L
 _09171_ AO222x2_ASAP7_75t_R AO222x2_ASAP7_75t_L
 _10669_ OA211x2_ASAP7_75t_R OA211x2_ASAP7_75t_L
 _10670_ INVx1_ASAP7_75t_R INVx1_ASAP7_75t_L
 _10671_ OA211x2_ASAP7_75t_R OA211x2_ASAP7_75t_L
 _10664_ OA211x2_ASAP7_75t_R OA211x2_ASAP7_75t_L
 _10665_ INVx1_ASAP7_75t_R INVx1_ASAP7_75t_L
 _10667_ OA211x2_ASAP7_75t_R OA211x2_ASAP7_75t_L
 _07524_ AND2x2_ASAP7_75t_R AND2x2_ASAP7_75t_L
 _07525_ AO21x1_ASAP7_75t_R AO21x1_ASAP7_75t_L
 _07526_ AND2x2_ASAP7_75t_R AND2x2_ASAP7_75t_L
 _07528_ AO21x1_ASAP7_75t_R AO21x1_ASAP7_75t_L
 _07532_ AO222x2_ASAP7_75t_R AO222x2_ASAP7_75t_L
 _10660_ OA211x2_ASAP7_75t_R OA211x2_ASAP7_75t_L
 _10661_ INVx1_ASAP7_75t_R INVx1_ASAP7_75t_L
 _10662_ OA211x2_ASAP7_75t_R OA211x2_ASAP7_75t_L
 _11573_ DFFHQx4_ASAP7_75t_R DFFHQx4_ASAP7_75t_L
 _06082_ INVx1_ASAP7_75t_R INVx1_ASAP7_75t_L
 _07736_ AND4x2_ASAP7_75t_R AND4x2_ASAP7_75t_L
 _07745_ OR3x1_ASAP7_75t_R OR3x1_ASAP7_75t_L
 _07746_ AO21x1_ASAP7_75t_R AO21x1_ASAP7_75t_L
 _07923_ AND2x2_ASAP7_75t_R AND2x2_ASAP7_75t_L
 _07924_ AO21x1_ASAP7_75t_R AO21x1_ASAP7_75t_L
 _07925_ AND2x2_ASAP7_75t_R AND2x2_ASAP7_75t_L
 _07927_ AO21x1_ASAP7_75t_R AO21x1_ASAP7_75t_L
 _07931_ AO222x2_ASAP7_75t_R AO222x2_ASAP7_75t_L
 _08040_ AND2x2_ASAP7_75t_R AND2x2_ASAP7_75t_L
 _08041_ AO21x1_ASAP7_75t_R AO21x1_ASAP7_75t_L
 _08052_ AND2x2_ASAP7_75t_R AND2x2_ASAP7_75t_L
 _08053_ AO21x1_ASAP7_75t_R AO21x1_ASAP7_75t_L
 _08056_ AO222x2_ASAP7_75t_R AO222x2_ASAP7_75t_L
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
