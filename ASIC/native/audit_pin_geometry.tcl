read_db $::env(DB)
set blk [ord::get_db_block]
set die [$blk getDieArea]
puts [list DIE [$die xMin] [$die yMin] [$die xMax] [$die yMax]]
foreach bt [$blk getBTerms] {
 set pins [$bt getBPins]; if {[llength $pins]!=1} {error "multiple pins [$bt getName]"}
 set bp [lindex $pins 0];set boxes [$bp getBoxes]
 if {[llength $boxes]!=1} {error "multiple shapes [$bt getName]"}
 set b [lindex $boxes 0];puts [list PORT [$bt getName] [$bt getIoType] [[$b getTechLayer] getName] [$b xMin] [$b yMin] [$b xMax] [$b yMax]]
}
exit
