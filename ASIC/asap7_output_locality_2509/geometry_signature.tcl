read_db $::env(DB_FILE)
set b [ord::get_db_block]
foreach i [$b getInsts] {puts "INST [$i getName] [[$i getMaster] getName] [$i getLocation] [$i getOrient] [$i getPlacementStatus]"}
foreach bt [$b getBTerms] {
 foreach bp [$bt getBPins] {
  foreach bx [$bp getBoxes] {
   puts "PORT [$bt getName] [$bt getIoType] [[$bx getTechLayer] getName] [$bx xMin] [$bx xMax] [$bx yMin] [$bx yMax]"
  }
 }
}
exit
