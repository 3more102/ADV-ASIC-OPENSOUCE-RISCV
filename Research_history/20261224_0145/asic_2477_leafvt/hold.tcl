set_thread_count 1
set platform [file normalize multiVT];set mode routed
foreach f [lsort [glob $platform/lib/NLDM/*]] {read_liberty $f}
report_units
read_db "$mode.odb"
read_sdc $::env(SDC_FILE)
if {[info exists ::env(FREQ_MHZ)]} {create_clock -name clk -period [expr {1000000.0/$::env(FREQ_MHZ)}] [get_ports clk]; set_clock_uncertainty 50 [get_clocks clk]}
source $platform/setRC.tcl
read_spef "$mode.spef"
set_propagated_clock [all_clocks]
set blk [ord::get_db_block]
puts "NETS [llength [$blk getNets]]"
set inputs 0
foreach bt [$blk getBTerms] {if {[$bt getIoType] eq "INPUT"} {incr inputs}}
puts "INPUTS $inputs"
# Full signoff not claimed; verify every unannotated driver reported is physically unloaded.
set fp [open "$mode.unloaded.txt" w]
foreach net [$blk getNets] {
 set terms [$net getITerms];set ports [$net getBTerms]
 set sink 0;set drivers {}
 foreach it $terms {
   set ty [[$it getMTerm] getIoType]
   if {$ty eq "INPUT" || $ty eq "INOUT"} {incr sink}
   if {$ty eq "OUTPUT"} {lappend drivers "[[$it getInst] getName]/[[$it getMTerm] getName]"}
 }
 foreach bt $ports {if {[$bt getIoType] eq "OUTPUT" || [$bt getIoType] eq "INOUT"} {incr sink}}
 if {!$sink} {foreach driver $drivers {puts $fp $driver}}
}
foreach inst [$blk getInsts] {
 foreach it [$inst getITerms] {
  if {[[$it getMTerm] getIoType] eq "OUTPUT" && [$it getNet] eq "NULL"} {puts $fp "[$inst getName]/[[$it getMTerm] getName]"}
 }
}
close $fp
report_parasitic_annotation -report_unannotated
check_setup -verbose
report_worst_slack -max -digits 6
report_worst_slack -min -digits 6
report_tns -digits 6
report_design_area
puts "ELECTRICAL_VIOLATORS_BEGIN"
report_check_types -violators -max_slew -max_capacitance -min_pulse_width
puts "ELECTRICAL_VIOLATORS_END"
report_checks -path_delay min -group_count 10 -format full_clock_expanded -digits 6
exit
