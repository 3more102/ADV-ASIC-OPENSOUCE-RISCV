set_thread_count 1
set platform [file normalize platform]
foreach f [lsort [glob $platform/lib/NLDM/*]] {read_liberty $f}
read_db /tmp/RISCV_DATA_PACKAGE/ASIC/asap7_pilot_1979/routed.odb
foreach vt {L SL} {read_lef $platform/lef/asap7sc7p5t_28_${vt}_1x_220121a.lef}
set blk [ord::get_db_block];set db [ord::get_db]
source $platform/setRC.tcl
read_sdc /tmp/RISCV_DATA_PACKAGE/ASIC/asap7_pilot_1979/flow_1800.sdc
read_spef /tmp/RISCV_DATA_PACKAGE/ASIC/asap7_pilot_1979/routed.spef
set_propagated_clock [all_clocks]
create_clock -name clk -period [expr {1000000.0/2200}] [get_ports clk]
set_clock_uncertainty 50 [get_clocks clk]
set_input_delay -clock clk -max 200 [get_ports {reset instr_valid instr[*] mem_ready mem_rdata[*]}]
set_input_delay -clock clk -min 80 [get_ports {reset instr_valid instr[*] mem_ready mem_rdata[*]}]
set_output_delay -clock clk -max 200 [all_outputs]
set_output_delay -clock clk -min 80 [all_outputs]
set_load 10 [all_outputs]
set_propagated_clock [all_clocks]
proc get_names {fn} {set f [open $fn];set x [split [string trim [read $f]] "\n"];close $f;return $x}
set all [get_names out_bufs.txt];set safe $all;set clks [get_names clock_all.txt];set trunks [get_names clock_trunks.txt]
proc swap_cells {cells vt} {
 global blk db
 set count 0
 foreach n $cells {
   set i [$blk findInst $n]
   if {$i eq "NULL"} {error "Missing $n"}
   set old [$i getMaster];set name [$old getName];set nm [regsub {_(R|L|SL)$} $name _${vt}]
   if {$name eq $nm} continue
   set target [$db findMaster $nm]
   if {$target eq "NULL" || [$target getWidth] != [$old getWidth] || [$target getHeight] != [$old getHeight]} {error "Bad target $nm"}
   set prev {};foreach it [$i getITerms] {set q [$it getNet];set v "NULL";if {$q ne "NULL"} {set v [$q getName]};lappend prev [list [[$it getMTerm] getName] $v]}
   if {![$i swapMaster $target]} {error "Swap failed $n"}
   set curr {};foreach it [$i getITerms] {set q [$it getNet];set v "NULL";if {$q ne "NULL"} {set v [$q getName]};lappend curr [list [[$it getMTerm] getName] $v]}
   if {[lsort $prev] ne [lsort $curr]} {error "Pin mismatch $n"}
   incr count
 }
 puts "SWAPS $vt $count"
}
set allchanges [lsort -unique [concat $all $clks]]
foreach mode {trunkSL trunkSL_outSL allclkSL allclkSL_outSL allclkL_outL rootSL_outSL outSL} {
 swap_cells $allchanges R
 if {[string match outSL $mode]} {swap_cells $all SL}
 if {[string match *_outSL $mode]} {swap_cells $all SL}
 if {[string match *_outL $mode]} {swap_cells $all L}
 if {[string match trunkSL* $mode]} {swap_cells $trunks SL}
 if {[string match allclkSL* $mode]} {swap_cells $clks SL}
 if {[string match allclkL* $mode]} {swap_cells $clks L}
 if {[string match rootSL* $mode]} {swap_cells {clkbuf_0_clk} SL}
 puts "MODE $mode"
 report_worst_slack -max -digits 6
 report_worst_slack -min -digits 6
 report_tns -digits 6
 report_checks -path_delay max -group_count 20 -format json > setup_${mode}.json
 report_checks -path_delay min -group_count 20 -format json > hold_${mode}.json
 write_db ${mode}.odb
 write_verilog ${mode}.v
}
exit
