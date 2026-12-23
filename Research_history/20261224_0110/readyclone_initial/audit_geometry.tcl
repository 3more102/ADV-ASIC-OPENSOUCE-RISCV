read_db routed.odb
set blk [ord::get_db_block]
puts "ROUTING_OBSTRUCTIONS [llength [$blk getObstructions]]"
set good 0
for {set i 0} {$i<32} {incr i} {
 set inst [$blk findInst pc_output_clone_$i]
 if {$inst eq "NULL"} {error "missing clone $i"}
 set net [[$inst findITerm Q] getNet]
 set found 0
 foreach bt [$net getBTerms] {if {[$bt getName] eq "pc\[$i\]"} {set found 1}}
 if {!$found} {error "clone missing port pc $i"}
 incr good
}
set cl [$blk findInst READY_OUT_CLONE]
if {$cl eq "NULL"} {error "missing ready clone"}
set rn [[$cl findITerm Q] getNet]
set found 0
foreach bt [$rn getBTerms] {if {[$bt getName] eq "instr_ready"} {set found 1}}
if {!$found} {error "ready clone not connected to output"}
puts "READY_OUTPUT_CLONE_CONNECTED 1"
puts "OUTPUT_PC_CLONES_CONNECTED $good"
exit
