read_db $::env(DB)
set blk [ord::get_db_block]
set count 0
foreach i [$blk getInsts] {
 set m [[$i getMaster] getName]
 if {$m ni {SDFF_X1 SDFF_X2}} continue
 foreach p {SE SI} {
  set it [$i findITerm $p];set n [$it getNet]
  if {$n eq "NULL" || [llength [$n getBTerms]] != 0} {error "invalid scan net [$i getName]/$p"}
  set drivers {};foreach a [$n getITerms] {if {[[$a getMTerm] getIoType] eq "OUTPUT"} {lappend drivers $a}}
  if {[llength $drivers] != 1} {error "nonunique scan tie"}
  set a [lindex $drivers 0];if {[[[$a getInst] getMaster] getName] ne "LOGIC0_X1" || [[$a getMTerm] getName] ne "Z"} {error "scan tie is not type LOGIC0_X1/Z"}
  if {[$n getWire] eq "NULL"} {error "scan tie net not physically routed"}
  puts "INACTIVE_SCAN_PIN [$i getName]/$p TIED_ZERO [[$a getInst] getName]/Z";incr count
 }
}
puts "INACTIVE_SCAN_COUNT $count"
exit
