read_db $::env(DB)
set blk [ord::get_db_block]
set count 0
foreach i [$blk getInsts] {
 if {[[$i getMaster] getName] ne "DFFRS_X2"} continue
 foreach p {RN SN} {
   set it [$i findITerm $p];set n [$it getNet]
   if {$n eq "NULL" || [llength [$n getBTerms]]!=0} {error "invalid async tie"}
   set drivers {};foreach a [$n getITerms] {if {[[$a getMTerm] getIoType] eq "OUTPUT"} {lappend drivers $a}}
   if {[llength $drivers]!=1} {error "driver count"}
   set a [lindex $drivers 0]
   if {[[[$a getInst] getMaster] getName] ne "LOGIC1_X1" || [[$a getMTerm] getName] ne "Z"} {error "incorrect high tie"}
   if {[$n getWire] eq "NULL"} {error "not physically routed"}
   puts "INACTIVE_ASYNC_PIN [$i getName]/$p TIED_ONE [[$a getInst] getName]/Z"; incr count
 }
}
puts "INACTIVE_ASYNC_COUNT $count"
exit
