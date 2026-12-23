set_thread_count 1
set platform [file normalize platform]
foreach f [lsort [glob $platform/lib/NLDM/*]] {read_liberty $f}
read_db /tmp/RISCV_DATA_PACKAGE/ASIC/asap7_mixed_2116/routed.odb
read_lef $platform/lef/asap7sc7p5t_28_L_1x_220121a.lef
set blk [ord::get_db_block];set db [ord::get_db]
source $platform/setRC.tcl
read_sdc flow_1900.sdc
set_propagated_clock [all_clocks]
proc swap {n vt} {
 global blk db
 set i [$blk findInst $n]; if {$i eq "NULL"} {error "missing $n"};set old [$i getMaster];set nm [regsub {_(R|L|SL)$} [$old getName] _${vt}];if {$nm eq [$old getName]} {return}
 set m [$db findMaster $nm];if {$m eq "NULL" || [$m getWidth]!=[$old getWidth] || [$m getHeight]!=[$old getHeight]} {error "bad swap $n $nm"}
 set prior {};foreach it [$i getITerms] {lappend prior [list [[$it getMTerm] getName] [$it getNet]]}
 if {![$i swapMaster $m]} {error "swap fail"}
 set after {};foreach it [$i getITerms] {lappend after [list [[$it getMTerm] getName] [$it getNet]]}
 if {[lsort $prior] ne [lsort $after]} {error "net mismatch"}
 puts "SWAP $n [$old getName] -> $nm"
}
set changed {hold236 _12053_ hold28 _05848_ load_slew17 load_slew16 _06923_ hold137 hold14 hold237 _10681_ _05870_ _08247_ hold208 hold193 _08637_ _08648_}
foreach n $changed {swap $n L}
write_db target.odb
write_verilog target.v
write_def target.def
extract_parasitics -ext_model_file $platform/rcx_patterns.rules
write_spef target.spef
read_spef target.spef
foreach f {2116 2194 2195 2196} {create_clock -name clk -period [expr {1000000.0/$f}] [get_ports clk];set_clock_uncertainty 50 [get_clocks clk];set_propagated_clock [all_clocks];puts "FREQUENCY $f";report_worst_slack -max -digits 6;report_worst_slack -min -digits 6;report_tns -digits 6;puts ELECTRICAL_BEGIN;report_check_types -violators -max_slew -max_capacitance -min_pulse_width;puts ELECTRICAL_END}
exit
