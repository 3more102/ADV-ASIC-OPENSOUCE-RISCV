set_thread_count 1
set platform $::env(PLATFORM);set mode $::env(MODE)
read_liberty $platform/lib/NangateOpenCellLibrary_typical.lib
read_db "$mode.odb"
read_sdc ../flow.sdc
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
exit
