set_thread_count 1
set R /tmp/RISCV_DATA_PACKAGE
set plat $R/Research_history/20261223_2030/ASAP7_multiVT_platform
set prev $R/ASIC/asap7_route_preserving_2195
foreach f [lsort [glob $plat/lib/NLDM/*]] {read_liberty $f}
read_db $prev/target.odb
read_sdc $prev/flow_1900.sdc
create_clock -name clk -period [expr {1e6/2195}] [get_ports clk]
set_clock_uncertainty 50 [get_clocks clk]
source $plat/setRC.tcl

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
set blk [ord::get_db_block];set db [ord::get_db]
set mode $::env(MODE)
set pc {};set clk {}
foreach i [$blk getInsts] {set n [$i getName];if {[regexp {^_120(6[89]|[789][0-9])_$} $n]} {lappend pc $n};if {[string match "clkbuf_*" $n]} {lappend clk $n}}
puts "PC [llength $pc] CLKS [llength $clk]"
if {$mode eq "pcL"} {foreach n $pc {swap $n L}}
if {$mode eq "pcSL"} {foreach n $pc {swap $n SL}}
if {$mode eq "clockL"} {foreach n $clk {swap $n L}}
if {$mode eq "clockSL"} {foreach n $clk {swap $n SL}}
if {$mode eq "pcL_clockL"} {foreach n $pc {swap $n L};foreach n $clk {swap $n L}}
if {$mode eq "pcSL_clockL"} {foreach n $pc {swap $n SL};foreach n $clk {swap $n L}}
if {$mode eq "pcSL_clockSL"} {foreach n $pc {swap $n SL};foreach n $clk {swap $n SL}}
if {[string match "comb*" $mode]} {
 foreach n $clk {swap $n L}
 set common {_05748_ _06236_ max_cap15 max_cap14 _10616_ _10617_ _10618_ _10620_ _10621_ _10622_ _10624_ _10625_ _10626_}
 foreach n $common {swap $n L}
 if {$mode eq "combFF"} {swap _12054_ L}
 if {$mode eq "combSL"} {foreach n $common {swap $n SL}}
 if {$mode eq "combFFSL"} {swap _12054_ SL}
 if {[string match "combinput*" $mode] && $mode ne "combinputHold"} {
   set vt [expr {$mode eq "combinput"?"L":"SL"}]
   foreach n {_05168_ _10538_ _10533_ _10528_ _10658_ _06648_ _06859_ _05666_ _05667_ _05668_} {swap $n $vt}
 }
 if {$mode eq "combinputHold"} {
   foreach n {_05168_ _10538_ _10533_ _10528_ _10658_ _06648_ _06859_ _05666_ _05667_ _05668_ hold3 hold1 hold255 hold192 hold201 hold161 hold162} {swap $n L}
 }

}
if {[string match "combinputPlus*" $mode]} {
 foreach n {_05837_ _06659_ _06670_ _06703_ _06714_ _06726_ hold19} {swap $n L}
}
if {[string match "combinputPlusPC*" $mode]} {foreach n {_12079_ _12074_} {swap $n L}}
if {$mode eq "combinputPlusPCcapture" || $mode eq "combinputPlusPCmore"} {swap clkbuf_leaf_55_clk SL}
if {$mode eq "combinputPlusPCmore"} {foreach n {_12095_ _12094_} {swap $n L}}
write_db target.odb
write_def target.def
write_verilog target.v
extract_parasitics -ext_model_file $plat/rcx_patterns.rules
write_spef target.spef
read_spef target.spef
foreach f {2280 2285 2290 2292 2293 2294 2295 2300} {
 create_clock -name clk -period [expr {1e6/$f}] [get_ports clk];set_clock_uncertainty 50 [get_clocks clk];set_propagated_clock [all_clocks]
 puts "FREQUENCY $f"
 report_worst_slack -max -digits 6
 report_worst_slack -min -digits 6
 report_tns -digits 6
 puts ELECTRICAL_BEGIN
 report_check_types -violators -max_slew -max_capacitance -min_pulse_width
 puts ELECTRICAL_END
}
exit
