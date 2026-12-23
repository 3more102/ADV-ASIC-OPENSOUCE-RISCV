read_db $::env(DB)
set blk [ord::get_db_block]
foreach name {mem_addr\[0\] mem_addr\[1\]} {
 set b [$blk findBTerm $name]
 if {$b == "NULL"} {error "missing constant endpoint $name"}
 set n [$b getNet]
 set output {}
 foreach it [$n getITerms] {
  if {[[$it getMTerm] getIoType] eq "OUTPUT"} {lappend output "[[$it getInst] getMaster]"}
 }
 foreach it [$n getITerms] {
  if {[[$it getMTerm] getIoType] eq "OUTPUT"} {puts "$name driven by [[[$it getInst] getMaster] getName]/[[$it getMTerm] getName]"}
 }
}
exit
