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
