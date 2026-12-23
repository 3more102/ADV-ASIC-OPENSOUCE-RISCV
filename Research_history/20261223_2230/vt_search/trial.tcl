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

foreach {n vt} $::env(SWAPS) {swap $n $vt}
read_spef $prev/target.spef
report_worst_slack -max -digits 6
report_worst_slack -min -digits 6
report_tns -digits 6
report_checks -path_delay max -group_count 12 -endpoint_count 1 -format full_clock_expanded -digits 4
report_checks -path_delay min -group_count 12 -endpoint_count 1 -format full_clock_expanded -digits 4
exit
