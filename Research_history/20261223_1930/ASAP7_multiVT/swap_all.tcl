set_thread_count 1
set mode $::env(VT)
set platform [file normalize platform]
foreach f [lsort [glob $platform/lib/NLDM/*]] {read_liberty $f}
read_db /tmp/RISCV_DATA_PACKAGE/ASIC/asap7_pilot_1979/routed.odb
# Original tech and RVT LEF already in ODB. Load authenticated target master views.
read_lef $platform/lef/asap7sc7p5t_28_${mode}_1x_220121a.lef
set blk [ord::get_db_block]
set db [ord::get_db]
set count 0
foreach i [$blk getInsts] {
 set old [$i getMaster]
 set name [$old getName]
 if {![regexp {_R$} $name]} continue
 set nm [regsub {_R$} $name _${mode}]
 set target [$db findMaster $nm]
 if {$target eq "NULL"} {error "No target $nm"}
 if {[$target getWidth] != [$old getWidth] || [$target getHeight] != [$old getHeight]} {error "Geometry differs $name"}
 set prev {};foreach it [$i getITerms] {
   set net [$it getNet];set np "NULL";if {$net ne "NULL"} {set np [$net getName]}
   lappend prev [list [[$it getMTerm] getName] $np]
 }
 set succ [$i swapMaster $target]
 if {!$succ} {error "swapMaster failed [$i getName]"}
 set curr {};foreach it [$i getITerms] {
   set net [$it getNet];set np "NULL";if {$net ne "NULL"} {set np [$net getName]}
   lappend curr [list [[$it getMTerm] getName] $np]
 }
 if {[lsort $prev] ne [lsort $curr]} {error "Pins differ [$i getName]"}
 incr count
}
puts "SWAPPED_EXACT_PINS $count"
source $platform/setRC.tcl
read_sdc /tmp/RISCV_DATA_PACKAGE/ASIC/asap7_pilot_1979/flow_1800.sdc
set_propagated_clock [all_clocks]
read_spef /tmp/RISCV_DATA_PACKAGE/ASIC/asap7_pilot_1979/routed.spef
foreach freq {1979 2100 2250 2500 3000} {
 create_clock -name clk -period [expr {1000000.0/$freq}] [get_ports clk]
 set_clock_uncertainty 50 [get_clocks clk]
 set_input_delay -clock clk -max 200 [get_ports {reset instr_valid instr[*] mem_ready mem_rdata[*]}]
 set_input_delay -clock clk -min 80 [get_ports {reset instr_valid instr[*] mem_ready mem_rdata[*]}]
 set_output_delay -clock clk -max 200 [all_outputs]
 set_output_delay -clock clk -min 80 [all_outputs]
 set_load 10 [all_outputs]
 set_propagated_clock [all_clocks]
 puts "FREQ $freq"
 report_worst_slack -max -digits 6
 report_worst_slack -min -digits 6
 report_tns -digits 6
}
report_checks -path_delay min -group_count 50 -format json > hold_${mode}.json
report_checks -path_delay max -group_count 50 -format json > setup_${mode}.json
report_check_types -violators -max_slew -max_capacitance -min_pulse_width
write_db swapped_${mode}.odb
write_verilog swapped_${mode}.v
exit
