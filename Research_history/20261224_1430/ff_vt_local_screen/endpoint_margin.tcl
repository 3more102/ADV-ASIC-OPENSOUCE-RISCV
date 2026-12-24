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
foreach n {_11007_ _11499_ _11342_ _11492_ _11498_ _11357_ _11046_ _11376_ _11014_ _11006_ _11030_ _12057_} {
 puts "ENDPOINT_MAX $n"
 report_checks -to [get_pins ${n}/D] -path_delay max -format end -group_count 1 -digits 6
 puts "ENDPOINT_MIN $n"
 report_checks -to [get_pins ${n}/D] -path_delay min -format end -group_count 1 -digits 6
}
exit
