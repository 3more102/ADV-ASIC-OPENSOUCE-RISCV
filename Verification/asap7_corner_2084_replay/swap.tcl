set_thread_count 1
foreach f [lsort [glob multiVT/lib/NLDM/*]] {read_liberty $f}
read_db base.odb
set b [ord::get_db_block];set db [ord::get_db]
foreach n {_06294_ _06305_ _06316_ _07237_ _07248_ hold2} {
 set i [$b findInst $n];set m [$i getMaster];set old [$m getName]
 if {![string match "*_R" $old]} {error "unexpected $n $old"}
 set next [regsub {_R$} $old "_$::env(TARGET_VT)"]
 set dest [$db findMaster $next]
 if {$dest eq "NULL" || [$dest getWidth]!=[$m getWidth] || [$dest getHeight]!=[$m getHeight]} {puts "SKIP $n $old $next";continue}
 if {![$i swapMaster $dest]} {error "swap failed"}
 puts "SS_PATH_VT $n $old $next"
}
foreach {n old new} {_11508_ DFFHQx4_ASAP7_75t_SL DFFHQx4_ASAP7_75t_R _11512_ DFFHQx4_ASAP7_75t_SL DFFHQx4_ASAP7_75t_R _11516_ DFFHQx4_ASAP7_75t_SL DFFHQx4_ASAP7_75t_R _11509_ DFFHQx4_ASAP7_75t_SL DFFHQx4_ASAP7_75t_R _11513_ DFFHQx4_ASAP7_75t_SL DFFHQx4_ASAP7_75t_R _11511_ DFFHQx4_ASAP7_75t_SL DFFHQx4_ASAP7_75t_R _11531_ DFFHQx4_ASAP7_75t_SL DFFHQx4_ASAP7_75t_R _12463_ DFFHQx4_ASAP7_75t_SL DFFHQx4_ASAP7_75t_R _11574_ DFFHQx4_ASAP7_75t_SL DFFHQx4_ASAP7_75t_R _12462_ DFFHQx4_ASAP7_75t_SL DFFHQx4_ASAP7_75t_R _11515_ DFFHQx4_ASAP7_75t_SL DFFHQx4_ASAP7_75t_R _11979_ DFFHQx4_ASAP7_75t_SL DFFHQx4_ASAP7_75t_R _11526_ DFFHQx4_ASAP7_75t_SL DFFHQx4_ASAP7_75t_R _11536_ DFFHQx4_ASAP7_75t_SL DFFHQx4_ASAP7_75t_R _12444_ DFFHQx4_ASAP7_75t_SL DFFHQx4_ASAP7_75t_R _12433_ DFFHQx4_ASAP7_75t_SL DFFHQx4_ASAP7_75t_R _11539_ DFFHQx4_ASAP7_75t_L DFFHQx4_ASAP7_75t_R _11535_ DFFHQx4_ASAP7_75t_SL DFFHQx4_ASAP7_75t_R _11532_ DFFHQx4_ASAP7_75t_SL DFFHQx4_ASAP7_75t_R _11507_ DFFHQx4_ASAP7_75t_SL DFFHQx4_ASAP7_75t_R _12447_ DFFHQx4_ASAP7_75t_SL DFFHQx4_ASAP7_75t_R _12461_ DFFHQx4_ASAP7_75t_L DFFHQx4_ASAP7_75t_R _12443_ DFFHQx4_ASAP7_75t_SL DFFHQx4_ASAP7_75t_R _12446_ DFFHQx4_ASAP7_75t_SL DFFHQx4_ASAP7_75t_R _11533_ DFFHQx4_ASAP7_75t_SL DFFHQx4_ASAP7_75t_R _11527_ DFFHQx4_ASAP7_75t_SL DFFHQx4_ASAP7_75t_R _11521_ DFFHQx4_ASAP7_75t_SL DFFHQx4_ASAP7_75t_R _11524_ DFFHQx4_ASAP7_75t_SL DFFHQx4_ASAP7_75t_R _11517_ DFFHQx4_ASAP7_75t_SL DFFHQx4_ASAP7_75t_R _11529_ DFFHQx4_ASAP7_75t_SL DFFHQx4_ASAP7_75t_R _11520_ DFFHQx4_ASAP7_75t_SL DFFHQx4_ASAP7_75t_R _12464_ DFFHQx4_ASAP7_75t_L DFFHQx4_ASAP7_75t_R _11290_ DFFHQx4_ASAP7_75t_SL DFFHQx4_ASAP7_75t_R _11537_ DFFHQx4_ASAP7_75t_SL DFFHQx4_ASAP7_75t_R _11514_ DFFHQx4_ASAP7_75t_SL DFFHQx4_ASAP7_75t_R _11519_ DFFHQx4_ASAP7_75t_SL DFFHQx4_ASAP7_75t_R _11525_ DFFHQx4_ASAP7_75t_SL DFFHQx4_ASAP7_75t_R _12445_ DFFHQx4_ASAP7_75t_L DFFHQx4_ASAP7_75t_R _12466_ DFFHQx4_ASAP7_75t_L DFFHQx4_ASAP7_75t_R _11523_ DFFHQx4_ASAP7_75t_SL DFFHQx4_ASAP7_75t_R _12467_ DFFHQx4_ASAP7_75t_L DFFHQx4_ASAP7_75t_R _12432_ DFFHQx4_ASAP7_75t_SL DFFHQx4_ASAP7_75t_R _11573_ DFFHQx4_ASAP7_75t_SL DFFHQx4_ASAP7_75t_R _11528_ DFFHQx4_ASAP7_75t_SL DFFHQx4_ASAP7_75t_R _12527_ DFFHQx4_ASAP7_75t_SL DFFHQx4_ASAP7_75t_R _12434_ DFFHQx4_ASAP7_75t_SL DFFHQx4_ASAP7_75t_R _11506_ DFFHQx4_ASAP7_75t_L DFFHQx4_ASAP7_75t_R} {
 set i [$b findInst $n];set m [$i getMaster];set dest [$db findMaster $new]
 if {[$m getName] ne $old || [$dest getWidth]!=[$m getWidth] || [$dest getHeight]!=[$m getHeight]} {error "unexpected geometry"}
 if {![$i swapMaster $dest]} {error "swap failed"}
 puts "FF_HOLD_VT $n $old $new"
}
write_db routed.odb
write_def routed.def
write_verilog routed.v
read_sdc flow.sdc
source multiVT/setRC.tcl
set_propagated_clock [all_clocks]
extract_parasitics -ext_model_file multiVT/rcx_patterns.rules
write_spef routed.spef
read_spef routed.spef
foreach f {2536 2537 2500 1919} {
 create_clock -name clk -period [expr {1e6/$f}] [get_ports clk];set_clock_uncertainty 50 [get_clocks clk];set_propagated_clock [all_clocks]
 puts "TT_POINT $f";report_worst_slack -max -digits 6;report_worst_slack -min -digits 6;report_tns -digits 6
}
exit
