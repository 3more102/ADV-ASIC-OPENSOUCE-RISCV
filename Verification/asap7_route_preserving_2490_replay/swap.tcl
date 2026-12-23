set_thread_count 1
set plat [file normalize multiVT]
foreach f [lsort [glob $plat/lib/NLDM/*]] {read_liberty $f}
read_db base.odb
set b [ord::get_db_block];set db [ord::get_db]
set dest [$db findMaster BUFx8_ASAP7_75t_SL]
if {$dest eq "NULL"} {error "missing target master"}
foreach n {clkbuf_leaf_37_clk clkbuf_leaf_35_clk clkbuf_leaf_64_clk clkbuf_leaf_36_clk clkbuf_leaf_65_clk clkbuf_leaf_53_clk} {
 set i [$b findInst $n]; if {$i eq "NULL"} {error "missing instance $n"}
 set m [$i getMaster]; if {[$m getName] ne "BUFx8_ASAP7_75t_L"} {error "unexpected old master $n"}
 if {[$dest getWidth]!=[$m getWidth] || [$dest getHeight]!=[$m getHeight]} {error "dimension mismatch"}
 if {![$i swapMaster $dest]} {error "swap failed"}
 puts "LEAF_VT_SWAP $n [$m getName] [$dest getName]"
}
write_db routed.odb
write_def routed.def
write_verilog routed.v
read_sdc flow.sdc
source $plat/setRC.tcl
set_propagated_clock [all_clocks]
extract_parasitics -ext_model_file $plat/rcx_patterns.rules
write_spef routed.spef
read_spef routed.spef
foreach f {2477 2480 2485 2490 2500 2510} {
create_clock -name clk -period [expr {1e6/$f}] [get_ports clk]
set_clock_uncertainty 50 [get_clocks clk]
set_propagated_clock [all_clocks]
puts "FREQUENCY $f"
report_worst_slack -max -digits 6
report_worst_slack -min -digits 6
report_tns -digits 6
}
report_checks -path_delay max -group_count 10 -format full_clock_expanded -digits 6
exit
