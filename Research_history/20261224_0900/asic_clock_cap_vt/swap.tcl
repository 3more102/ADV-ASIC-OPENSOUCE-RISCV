set_thread_count 1
foreach f [lsort [glob multiVT/lib/NLDM/*]] {read_liberty $f}
read_db base.odb
set b [ord::get_db_block];set db [ord::get_db]
# Non-output clock neighbors with timing slack; lower input pin capacitance.
foreach {n vt} {_11415_ R _12128_ R _12129_ L _12451_ R _13152_ R _10977_ R _11420_ R _11421_ R _11422_ R _11505_ R _11940_ R _12431_ R _12127_ R _12138_ R _12434_ R _13380_ R} {
 set i [$b findInst $n];set m [$i getMaster];set dest [$db findMaster DFFHQx4_ASAP7_75t_$vt]
 if {[$m getName] ne "DFFHQx4_ASAP7_75t_SL" || [$dest getWidth]!=[$m getWidth] || [$dest getHeight]!=[$m getHeight]} {error "master geometry mismatch $n"}
 if {![$i swapMaster $dest]} {error "swap failed"}
 puts "CLK_CAP_VT_SWAP $n DFFHQx4_ASAP7_75t_SL DFFHQx4_ASAP7_75t_$vt"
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
foreach f {2536 2537 2538 2539 2540 2542} {
 create_clock -name clk -period [expr {1e6/$f}] [get_ports clk]
 set_clock_uncertainty 50 [get_clocks clk]
 set_propagated_clock [all_clocks]
 puts "FREQUENCY $f"; report_worst_slack -max -digits 6;report_worst_slack -min -digits 6;report_tns -digits 6
 report_check_types -violators -max_slew -max_capacitance -min_pulse_width
}
report_checks -path_delay min -group_count 8 -format full_clock_expanded -digits 6
report_checks -path_delay max -group_count 8 -format full_clock_expanded -digits 6
exit
