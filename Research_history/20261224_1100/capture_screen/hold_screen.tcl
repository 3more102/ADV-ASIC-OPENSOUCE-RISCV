set_thread_count 1
if {$::env(CORNER) eq "TT"} {set libs [glob multiVT/lib/NLDM/*]} else {set libs [glob $::env(CORNER_LIB_DIR)/*]}
foreach f [lsort $libs] {read_liberty $f}
read_db base.odb
source multiVT/setRC.tcl
read_sdc flow.sdc
create_clock -name clk -period [expr {1e6/$::env(FREQ_MHZ)}] [get_ports clk]
set_clock_uncertainty 50 [get_clocks clk]
set_propagated_clock [all_clocks]
read_spef base.spef
set b [ord::get_db_block];set db [ord::get_db]

source selected_clock.tcl
proc measure {label} {
 puts "HOLD_SUMMARY $label"
 report_checks -path_delay min -slack_max 0 -group_count 3000 -endpoint_count 1 -format summary -digits 6
 puts "HOLD_SUMMARY_END"
}
measure BASE
foreach {n old new} $choices {
 set i [$b findInst $n];set orig [$i getMaster];set dest [$db findMaster $new]
 if {[$orig getName] ne $old || ![$i swapMaster $dest]} {error "swap"}
 measure "$n $old -> $new"
 if {![$i swapMaster $orig]} {error "restore"}
}
measure RESTORED
exit
