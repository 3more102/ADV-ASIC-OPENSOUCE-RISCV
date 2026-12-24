set_thread_count 1
set plat [file normalize multiVT]
foreach f [lsort [glob $plat/lib/NLDM/*]] {read_liberty $f}
read_db base.odb
set b [ord::get_db_block];set db [ord::get_db]
foreach {n old new} {_08440_ XOR2x1_ASAP7_75t_L XOR2x1_ASAP7_75t_R _12461_ DFFHQx4_ASAP7_75t_SL DFFHQx4_ASAP7_75t_L _12445_ DFFHQx4_ASAP7_75t_SL DFFHQx4_ASAP7_75t_L _12466_ DFFHQx4_ASAP7_75t_SL DFFHQx4_ASAP7_75t_L} {
 set i [$b findInst $n];set m [$i getMaster];set dest [$db findMaster $new]
 if {[$m getName] ne $old || [$dest getWidth]!=[$m getWidth] || [$dest getHeight]!=[$m getHeight]} {error "master geometry mismatch $n"}
 if {![$i swapMaster $dest]} {error "swap failed"}
 puts "HOLD_VT_SWAP $n $old $new"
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
foreach f {2532 2533 2535 2540} {
 create_clock -name clk -period [expr {1e6/$f}] [get_ports clk]
 set_clock_uncertainty 50 [get_clocks clk]
 set_propagated_clock [all_clocks]
 puts "FREQUENCY $f"
 report_worst_slack -max -digits 6
 report_worst_slack -min -digits 6
 report_tns -digits 6
 report_check_types -violators -max_slew -max_capacitance -min_pulse_width
}
report_checks -path_delay min -group_count 10 -format full_clock_expanded -digits 6
report_checks -path_delay max -group_count 5 -format full_clock_expanded -digits 6
exit
