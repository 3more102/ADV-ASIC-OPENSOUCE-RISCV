set_thread_count 1
read_db base.odb
set b [ord::get_db_block]
set aps [$b getAccessPoints]
puts "ACCESS_POINTS_BEFORE [llength $aps]"
set apcount 0
foreach ap $aps {
 odb::dbAccessPoint_destroy $ap
 incr apcount
}
puts "ACCESS_POINTS_REMOVED $apcount"
puts "ACCESS_POINTS_AFTER [llength [$b getAccessPoints]]"
write_db cleaned.odb
write_def cleaned.def
write_verilog cleaned.v
exit
