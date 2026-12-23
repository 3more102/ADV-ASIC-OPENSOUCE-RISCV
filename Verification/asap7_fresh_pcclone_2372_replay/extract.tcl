set_thread_count 1
set plat [file normalize platform]
foreach f [lsort [glob $plat/lib/NLDM/*]] {read_liberty $f}
read_db routed.odb
read_sdc flow_1900.sdc
source $plat/setRC.tcl
set_propagated_clock [all_clocks]
extract_parasitics -ext_model_file $plat/rcx_patterns.rules
write_spef routed.spef
exit
