read_db routed.odb
set b [ord::get_db_block];set die [$b getDieArea]
foreach bt [$b getBTerms] {
 foreach bp [$bt getBPins] {foreach bx [$bp getBoxes] {
  if {[$bx yMax]==[$die yMax] && [[$bx getTechLayer] getName] eq "M5"} {
   puts "ALL [$bt getName] [$bt getIoType] [$bx xMin] [$bx xMax] [$bx yMin] [$bx yMax]"
  }
 }}
}
