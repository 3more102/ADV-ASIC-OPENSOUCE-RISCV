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
proc check {label} {
 puts "DRIVE $label"
 report_worst_slack -max -digits 6
 report_worst_slack -min -digits 6
 report_tns -digits 6
}
check BASE
foreach {n drive} {49 10 65 10} {
 set i [$b findInst clkbuf_leaf_${n}_clk]
 set dest [$db findMaster BUFx${drive}_ASAP7_75t_SL]
 if {![$i swapMaster $dest]} {error "swap"}
}
check COMBINED
if {$::env(CORNER) eq "TT"} {
 foreach f {2538 2539} {
  create_clock -name clk -period [expr {1e6/$f}] [get_ports clk]
  set_clock_uncertainty 50 [get_clocks clk];set_propagated_clock [all_clocks];check "FREQ_${f}"
 }
 set_timing_derate -early -cell_delay 0.98;set_timing_derate -early -net_delay 0.98
 set_timing_derate -late -cell_delay 1.02;set_timing_derate -late -net_delay 1.02
 foreach f {2517 2518} {
  create_clock -name clk -period [expr {1e6/$f}] [get_ports clk]
  set_clock_uncertainty 50 [get_clocks clk];set_propagated_clock [all_clocks];check "STRESS_${f}"
 }
} elseif {$::env(CORNER) eq "SS"} {
 foreach f {2281 2282} {create_clock -name clk -period [expr {1e6/$f}] [get_ports clk];set_clock_uncertainty 50 [get_clocks clk];set_propagated_clock [all_clocks];check "FREQ_${f}"}
}
exit
