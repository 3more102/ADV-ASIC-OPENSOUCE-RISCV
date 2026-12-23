set_thread_count 1
set R /tmp/RISCV_DATA_PACKAGE
set plat $R/Research_history/20261223_2030/ASAP7_multiVT_platform
set prev $R/ASIC/asap7_route_preserving_2293
foreach f [lsort [glob $plat/lib/NLDM/*]] {read_liberty $f}
read_db $prev/target.odb
read_sdc $prev/flow_1900.sdc
create_clock -name clk -period [expr {1e6/2293}] [get_ports clk]
set_clock_uncertainty 50 [get_clocks clk]
source $plat/setRC.tcl

set_propagated_clock [all_clocks]
proc swap {n vt} {
 global blk db
 set i [$blk findInst $n]; if {$i eq "NULL"} {error "missing $n"};set old [$i getMaster];set nm [regsub {_(R|L|SL)$} [$old getName] _${vt}];if {$nm eq [$old getName]} {return}
 set m [$db findMaster $nm];if {$m eq "NULL" || [$m getWidth]!=[$old getWidth] || [$m getHeight]!=[$old getHeight]} {error "bad swap $n $nm"}
 set prior {};foreach it [$i getITerms] {lappend prior [list [[$it getMTerm] getName] [$it getNet]]}
 if {![$i swapMaster $m]} {error "swap fail"}
 set after {};foreach it [$i getITerms] {lappend after [list [[$it getMTerm] getName] [$it getNet]]}
 if {[lsort $prior] ne [lsort $after]} {error "net mismatch"}
 puts "SWAP $n [$old getName] -> $nm"
}
set blk [ord::get_db_block];set db [ord::get_db]

foreach {n vt} {clkbuf_0_clk SL hold28 SL _05848_ SL load_slew17 SL load_slew16 SL _06923_ SL hold137 SL hold3 L hold1 L clkbuf_3_7_0_clk SL clkbuf_3_6_0_clk SL hold236 SL hold14 SL hold237 SL _10681_ SL _05870_ SL _08247_ SL hold208 SL hold193 SL clkbuf_leaf_44_clk SL clkbuf_leaf_46_clk SL clkbuf_leaf_54_clk SL clkbuf_leaf_56_clk SL clkbuf_leaf_59_clk SL clkbuf_leaf_60_clk SL _10542_ L _10613_ L _10609_ L _10605_ L _10600_ L _10511_ L _10520_ L _10524_ L _10529_ L clkbuf_leaf_45_clk SL  clkbuf_leaf_63_clk SL clkbuf_leaf_53_clk SL clkbuf_leaf_65_clk SL clkbuf_leaf_61_clk SL clkbuf_leaf_73_clk SL clkbuf_leaf_66_clk SL clkbuf_leaf_64_clk SL clkbuf_leaf_48_clk SL clkbuf_leaf_35_clk SL _10587_ L _10591_ L _10596_ L} {swap $n $vt}

write_db target.odb
write_def target.def
write_verilog target.v
extract_parasitics -ext_model_file $plat/rcx_patterns.rules
write_spef target.spef
read_spef target.spef
foreach f {2345 2346 2347 2348 2349 2350} {
create_clock -name clk -period [expr {1e6/$f}] [get_ports clk];set_clock_uncertainty 50 [get_clocks clk];set_propagated_clock [all_clocks]
puts "FREQUENCY $f"
report_worst_slack -max -digits 6
report_worst_slack -min -digits 6
report_tns -digits 6
puts ELECTRICAL_BEGIN
report_check_types -violators -max_slew -max_capacitance -min_pulse_width
puts ELECTRICAL_END
}
exit
