set_thread_count 1
set plat [file normalize multiVT]
foreach f [lsort [glob $plat/lib/NLDM/*]] {read_liberty $f}
read_db base.odb
set b [ord::get_db_block];set db [ord::get_db]
foreach {n old new} {hold1 BUFx2_ASAP7_75t_R BUFx2_ASAP7_75t_L _12467_ DFFHQx4_ASAP7_75t_SL DFFHQx4_ASAP7_75t_L _10141_ AO21x1_ASAP7_75t_SL AO21x1_ASAP7_75t_L _11506_ DFFHQx4_ASAP7_75t_SL DFFHQx4_ASAP7_75t_L hold198 BUFx2_ASAP7_75t_R BUFx2_ASAP7_75t_L hold4 BUFx2_ASAP7_75t_R BUFx2_ASAP7_75t_L} {
 set i [$b findInst $n];set m [$i getMaster];set dest [$db findMaster $new]
 if {[$m getName] ne $old || [$dest getWidth]!=[$m getWidth] || [$dest getHeight]!=[$m getHeight]} {error "master geometry mismatch $n"}
 if {![$i swapMaster $dest]} {error "swap failed"}
 puts "MARGIN_VT $n $old $new"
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
foreach {percent f} {0 2536 0 2537 2 2505 2 2510 2 2513 2 2515 2 2516 2 2517 2 2518 2 2520} {
 foreach type {early late} {
  set ratio [expr {$type eq "early" ? 1.0-$percent/100.0 : 1.0+$percent/100.0}]
  set_timing_derate -$type -cell_delay $ratio
  set_timing_derate -$type -net_delay $ratio
 }
 create_clock -name clk -period [expr {1e6/$f}] [get_ports clk]
 set_clock_uncertainty 50 [get_clocks clk]
 set_propagated_clock [all_clocks]
 puts "SENSITIVITY $percent $f"
 report_worst_slack -max -digits 6
 report_worst_slack -min -digits 6
 report_tns -digits 6
 report_check_types -violators -max_slew -max_capacitance -min_pulse_width
}
report_checks -path_delay min -group_count 8 -format full_clock_expanded -digits 6
report_checks -path_delay max -group_count 8 -format full_clock_expanded -digits 6
exit
