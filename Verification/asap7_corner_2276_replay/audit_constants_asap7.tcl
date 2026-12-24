read_db routed.odb
set b [ord::get_db_block]
foreach n {mem_addr[0] mem_addr[1]} {
 set bt [$b findBTerm $n];set net [$bt getNet];set drivers {}
 foreach t [$net getITerms] {if {[$t getIoType] eq "OUTPUT"} {lappend drivers [list [[$t getInst] getName] [[[$t getInst] getMaster] getName] [[$t getMTerm] getName]]}}
 puts [list TIED_OUTPUT $n $drivers]
}
exit
