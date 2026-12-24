set_thread_count 1
foreach f [lsort [glob multiVT/lib/NLDM/*]] {read_liberty $f}
read_db base.odb
source candidates.tcl
set b [ord::get_db_block];set db [ord::get_db]
foreach n $candidates {
 set i [$b findInst $n];set orig [$i getMaster];set old [$orig getName]
 set bt_count 0
 foreach t [$i getITerms] {
  if {[[$t getMTerm] getIoType] eq "OUTPUT" && [$t getNet] ne "NULL"} {
   foreach bt [[$t getNet] getBTerms] {if {[$bt getIoType] eq "OUTPUT"} {incr bt_count}}
  }
 }
 if {$bt_count} {puts "SKIP_OUTPUT $n $old";continue}
 set dest [$db findMaster DFFHQx4_ASAP7_75t_R]
 if {![string match DFFHQx4_ASAP7_75t_* $old] || $old eq "DFFHQx4_ASAP7_75t_R" || [$dest getWidth]!=[$orig getWidth] || [$dest getHeight]!=[$orig getHeight]} {error "unexpected $n $old"}
 if {![$i swapMaster $dest]} {error "swap failed"}
 puts "FF_HOLD_VT $n $old DFFHQx4_ASAP7_75t_R"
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
