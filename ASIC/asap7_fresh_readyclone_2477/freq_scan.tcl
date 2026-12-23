set_thread_count 1
set plat [file normalize multiVT]
foreach f [lsort [glob $plat/lib/NLDM/*]] {read_liberty $f}
read_db routed.odb
read_sdc flow.sdc
source $plat/setRC.tcl
read_spef routed.spef
foreach f {2370 2372 2375 2380 2390 2400 2410 2420 2430 2440 2450 2460 2470 2480 2490 2500} {
 create_clock -name clk -period [expr {1e6/$f}] [get_ports clk]
 set_clock_uncertainty 50 [get_clocks clk]
 set_propagated_clock [all_clocks]
 puts "FREQUENCY $f"
 report_worst_slack -max -digits 6
 report_worst_slack -min -digits 6
 report_tns -digits 6
}
exit
