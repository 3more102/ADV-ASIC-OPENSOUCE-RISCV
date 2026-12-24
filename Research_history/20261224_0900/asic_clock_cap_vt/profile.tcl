set_thread_count 1
foreach f [lsort [glob multiVT/lib/NLDM/*]] {read_liberty $f}
read_db base.odb
source multiVT/setRC.tcl
read_spef base.spef
read_sdc flow.sdc
create_clock -name clk -period [expr {1e6/2536}] [get_ports clk]
set_clock_uncertainty 50 [get_clocks clk]
set_propagated_clock [all_clocks]
foreach n {_11415_ _12128_ _12129_ _12451_ _13152_ _10977_ _11420_ _11421_ _11422_ _11505_ _11940_ _12431_ _12127_ _12138_ _12446_ _12460_ _12434_ _12461_ _12462_ _12464_ _12465_ _12466_ _12467_ _13380_} {
 puts "PATHS $n"
 report_checks -from [get_pins $n/Q] -path_delay max -format summary -digits 6
 report_checks -to [get_pins $n/D] -path_delay max -format summary -digits 6
 report_checks -from [get_pins $n/Q] -path_delay min -format summary -digits 6
 report_checks -to [get_pins $n/D] -path_delay min -format summary -digits 6
}
exit
