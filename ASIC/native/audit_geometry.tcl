read_db carry1000.odb
set blk [ord::get_db_block]
puts "ROUTING_OBSTRUCTIONS [llength [$blk getObstructions]]"
foreach o [$blk getObstructions] {set b [$o getBBox];puts "OBS [$b xMin] [$b yMin] [$b xMax] [$b yMax]"}
write_def actual_route.def
exit
