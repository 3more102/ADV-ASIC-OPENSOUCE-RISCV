read_db routed.odb
set b [ord::get_db_block];set die [$b getDieArea]
puts "DIE [$die xMin] [$die yMin] [$die xMax] [$die yMax]"
foreach bt [$b getBTerms] {
 if {[$bt getIoType] ne "OUTPUT"} {continue}
 set pins [$bt getBPins];if {[llength $pins]!=1} {continue};set boxes [[lindex $pins 0] getBoxes];if {[llength $boxes]!=1} {continue}
 set bx [lindex $boxes 0];if {[$bx yMax]!=[$die yMax] || [[$bx getTechLayer] getName] ne "M5"} {continue}
 set n [$bt getNet];set dr {}
 foreach it [$n getITerms] {if {[[$it getMTerm] getIoType] eq "OUTPUT"} {lappend dr [$it getInst]}}
 if {[llength $dr]!=1} {continue}
 set i [lindex $dr 0]
 set loc [$i getLocation]
 puts "PIN [$bt getName] [expr {([$bx xMin]+[$bx xMax])/2}] [expr {([$bx yMin]+[$bx yMax])/2}] [$bx xMin] [$bx xMax] [$bx yMin] [$bx yMax] [lindex $loc 0] [lindex $loc 1]"
}
