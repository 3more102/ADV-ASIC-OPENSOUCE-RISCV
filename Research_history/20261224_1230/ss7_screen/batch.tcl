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
set b [ord::get_db_block];set db [ord::get_db]
proc check {label} {
 puts "BATCH $label"
 report_worst_slack -max -digits 6
 report_worst_slack -min -digits 6
 report_tns -digits 6
}
proc try_batch {label entries} {
 global b db
 set saved {}
 foreach {n vt} $entries {
  set i [$b findInst $n];set orig [$i getMaster];set old [$orig getName]
  set new [regsub {_[RLS]+$} $old "_$vt"]
  if {$old eq $new} {continue}
  set dest [$db findMaster $new]
  if {$dest eq "NULL" || [$dest getWidth]!=[$orig getWidth] || [$dest getHeight]!=[$orig getHeight] || ![$i swapMaster $dest]} {error "invalid master $n $new"}
  lappend saved [list $i $orig]
 }
 check $label
 foreach item $saved {lassign $item i orig; if {![$i swapMaster $orig]} {error "restore"}}
}
check BASE
try_batch front_L {_09093_ L _09104_ L _09115_ L _09126_ L _09171_ L _10669_ L _10670_ L _10671_ L _10664_ L _10665_ L _10667_ L _07524_ L _07525_ L _07526_ L _07528_ L _07532_ L _10660_ L _10661_ L _10662_ L _11573_ L _06082_ L _07736_ L _07745_ L _07746_ L}
try_batch front_M {_09093_ L _09104_ L _09115_ L _09126_ L _09171_ L _10669_ L _10670_ SL _10671_ L _10664_ L _10665_ SL _10667_ L _07524_ L _07525_ L _07526_ L _07528_ L _07532_ L _10660_ L _10661_ SL _10662_ L _11573_ L _06082_ SL _07736_ L _07745_ L _07746_ L}
try_batch front_SL {_09093_ SL _09104_ SL _09115_ SL _09126_ SL _09171_ SL _10669_ SL _10670_ SL _10671_ SL _10664_ SL _10665_ SL _10667_ SL _07524_ SL _07525_ SL _07526_ SL _07528_ SL _07532_ SL _10660_ SL _10661_ SL _10662_ SL _11573_ SL _06082_ SL _07736_ SL _07745_ SL _07746_ SL}
try_batch all_L {_09093_ L _09104_ L _09115_ L _09126_ L _09171_ L _10669_ L _10670_ L _10671_ L _10664_ L _10665_ L _10667_ L _07524_ L _07525_ L _07526_ L _07528_ L _07532_ L _10660_ L _10661_ L _10662_ L _11573_ L _06082_ L _07736_ L _07745_ L _07746_ L _07923_ L _07924_ L _07925_ L _07927_ L _07931_ L _08040_ L _08041_ L _08052_ L _08053_ L _08056_ L}
try_batch all_M {_09093_ L _09104_ L _09115_ L _09126_ L _09171_ L _10669_ L _10670_ SL _10671_ L _10664_ L _10665_ SL _10667_ L _07524_ L _07525_ L _07526_ L _07528_ L _07532_ L _10660_ L _10661_ SL _10662_ L _11573_ L _06082_ SL _07736_ L _07745_ L _07746_ L _07923_ L _07924_ L _07925_ L _07927_ L _07931_ L _08040_ L _08041_ L _08052_ L _08053_ L _08056_ L}
try_batch all_SL {_09093_ SL _09104_ SL _09115_ SL _09126_ SL _09171_ SL _10669_ SL _10670_ SL _10671_ SL _10664_ SL _10665_ SL _10667_ SL _07524_ SL _07525_ SL _07526_ SL _07528_ SL _07532_ SL _10660_ SL _10661_ SL _10662_ SL _11573_ SL _06082_ SL _07736_ SL _07745_ SL _07746_ SL _07923_ SL _07924_ SL _07925_ SL _07927_ SL _07931_ SL _08040_ SL _08041_ SL _08052_ SL _08053_ SL _08056_ SL}
try_batch first_and_pc {_09093_ L _09104_ L _09115_ L _09126_ L _09171_ L _10669_ L _10670_ SL _10671_ L _10664_ L _10665_ SL _10667_ L _10660_ L _10661_ SL _10662_ L}
try_batch first_and_pc_other {_09093_ L _09104_ L _09115_ L _09126_ L _09171_ L _10669_ L _10670_ SL _10671_ L _10664_ L _10665_ SL _10667_ L _07524_ L _07525_ L _07526_ L _07528_ L _07532_ L _10660_ L _10661_ SL _10662_ L _11573_ L _06082_ SL _07736_ L _07745_ L _07746_ L _07923_ L _07924_ L _07925_ L _07927_ L _07931_ L}
check RESTORED
exit
