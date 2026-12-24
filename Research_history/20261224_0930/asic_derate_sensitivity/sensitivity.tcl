set_thread_count 1
foreach f [lsort [glob multiVT/lib/NLDM/*]] {read_liberty $f}
read_db base.odb
source multiVT/setRC.tcl
read_sdc flow.sdc
set_propagated_clock [all_clocks]
read_spef base.spef
# Deliberately artificial early/late scalar derates only, not MCMM/PVT.
# Keep all original external timing constraints.
foreach percent {0 0.01 0.05 0.1 0.5 1 2 5} {
 set_timing_derate -early -cell_delay [expr {1.0-$percent/100.0}]
 set_timing_derate -late -cell_delay [expr {1.0+$percent/100.0}]
 set_timing_derate -early -net_delay [expr {1.0-$percent/100.0}]
 set_timing_derate -late -net_delay [expr {1.0+$percent/100.0}]
 foreach f {2536 2500 2450 2400} {
  create_clock -name clk -period [expr {1e6/$f}] [get_ports clk]
  set_clock_uncertainty 50 [get_clocks clk]
  set_propagated_clock [all_clocks]
  puts "SENSITIVITY $percent $f"
  report_worst_slack -max -digits 6
  report_worst_slack -min -digits 6
  report_tns -digits 6
 }
}
exit
