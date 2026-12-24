set_thread_count 1
foreach f [lsort [glob $::env(CORNER_LIB_DIR)/*]] {read_liberty $f}
read_db routed.odb
help get_lib_cells
help get_property
set b [ord::get_db_block]
foreach n {_11506_ _12467_ _10141_ hold1 _11967_ _11357_} {
 set inst [$b findInst $n]
 set cell [get_cells $n]
 puts "ODB $n [[$inst getMaster] getName] STA_REF [get_property $cell ref_name]"
 catch {get_lib_cells -of_objects $cell} out
 puts "LIBCELL $n $out"
}
exit
