set_thread_count 1
foreach f [lsort [glob $::env(CORNER_LIB_DIR)/*]] {read_liberty $f}
read_db routed.odb
set b [ord::get_db_block]
set counts [dict create]
set mismatch 0
set bad 0
foreach i [$b getInsts] {
 set n [$i getName];set master [[$i getMaster] getName]
 set c [get_cells $n]
 if {[llength $c]!=1} {incr bad;puts "BAD_CELL $n";continue}
 set ref [get_property $c ref_name]
 if {$ref ne $master} {incr mismatch;puts "REF_MISMATCH $n $master $ref"}
 set lc [get_lib_cells -of_objects $c]
 if {[llength $lc]!=1} {incr bad;puts "BAD_LIBCELL $n $master";continue}
 set name [get_full_name $lc]
 if {![string match "*$master" $name]} {incr mismatch;puts "LIB_MISMATCH $n $master $name"}
 dict incr counts [list $master $name]
}
foreach k [lsort [dict keys $counts]] {puts "LIB_BIND $k [dict get $counts $k]"}
puts "BIND_TOTAL [llength [$b getInsts]] TYPES [dict size $counts] MISMATCH $mismatch BAD $bad"
if {$mismatch || $bad} {error "model binding incomplete"}
exit
