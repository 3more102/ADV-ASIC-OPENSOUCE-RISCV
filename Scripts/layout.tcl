read_db $::env(DB)
set blk [ord::get_db_block]
set fp [open $::env(OUT) w]
puts $fp "name,master,xmin,ymin,xmax,ymax"
foreach inst [$blk getInsts] {
 set b [$inst getBBox]
 puts $fp "[$inst getName],[[$inst getMaster] getName],[$b xMin],[$b yMin],[$b xMax],[$b yMax]"
}
close $fp
exit
