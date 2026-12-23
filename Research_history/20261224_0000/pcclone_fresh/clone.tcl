set_thread_count 2
set platform [file normalize platform]
foreach f [lsort [glob $platform/lib/NLDM/*]] {read_liberty $f}
read_db /tmp/RISCV_DATA_PACKAGE/ASIC/asap7_route_preserving_2347/target.odb
read_sdc flow_1900.sdc
source $platform/setRC.tcl
create_clock -name clk -period [expr {1000000.0/2195}] [get_ports clk]
set_clock_uncertainty 50 [get_clocks clk]
set_propagated_clock [all_clocks]
set_routing_layers -signal M2-M7 -clock M4-M7
set_global_routing_layer_adjustment M2-M7 0.25
set blk [ord::get_db_block];set db [ord::get_db]
set touched {}
for {set i 0} {$i<32} {incr i} {
 set n _[expr {12068+$i}]_;set old [$blk findInst $n];if {$old eq "NULL"} {error "missing $n"}
 set master [$db findMaster DFFHQx4_ASAP7_75t_L];set ni [odb::dbInst_create $blk $master pc_output_clone_$i]
 set internal [odb::dbNet_create $blk pc_internal_$i];$internal setSigType SIGNAL
 set out [[$old findITerm Q] getNet];if {[llength [$out getBTerms]]!=1} {error "expected one output $n"}
 lappend touched $out
 foreach t [$out getITerms] {$t disconnect;$t connect $internal}
 [$ni findITerm Q] connect $out
 foreach port {D CLK} {set net [[$old findITerm $port] getNet];[$ni findITerm $port] connect $net;lappend touched $net}
 lassign [$old getLocation] x y
 $ni setOrient [$old getOrient];$ni setLocation [expr {$x+540}] $y;$ni setPlacementStatus PLACED
 puts "PC_CLONE $i original=$n output=[$out getName] internal=[$internal getName]" 
}

foreach n {_12074_ _12079_} {
 set i [$blk findInst $n];set m [$db findMaster DFFHQx4_ASAP7_75t_R]
 if {![$i swapMaster $m]} {error "failed restore $n"}
}
write_verilog cloned.v
exit
