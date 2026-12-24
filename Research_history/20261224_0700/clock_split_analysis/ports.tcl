set_thread_count 1
foreach f [lsort [glob multiVT/lib/NLDM/*]] {read_liberty $f}
read_db routed.odb
read_sdc flow.sdc
create_clock -name clk -period [expr {1e6/2532}] [get_ports clk]
set_clock_uncertainty 50 [get_clocks clk]
source multiVT/setRC.tcl
read_spef routed.spef
set_propagated_clock [all_clocks]
set b [ord::get_db_block]
proc driver {net} {
 foreach t [$net getITerms] {if {[[$t getMTerm] getIoType] eq "OUTPUT"} {return [$t getInst]}}
 return NULL
}
foreach bt [$b getBTerms] {
 if {[$bt getIoType] ne "OUTPUT"} continue
 set i [driver [$bt getNet]]
 if {$i eq "NULL" || ![string match DFF* [[$i getMaster] getName]]} continue
 set t [$i findITerm CLK];set leaf [driver [$t getNet]]
 if {$leaf eq "NULL"} continue
 set p [driver [[$leaf findITerm A] getNet]]
 if {$p eq "NULL"} continue
 set pre [[$p findITerm A] getNet]
 set n [$i getName]
 puts "OUT_PORT [$bt getName] $n [$i getLocation] [$leaf getName] [$p getName] [$pre getName]"
 report_checks -to [get_pins $n/D] -path_delay max -format full_clock_expanded -digits 6
 report_checks -to [get_pins $n/D] -path_delay min -format full_clock_expanded -digits 6
}
exit
