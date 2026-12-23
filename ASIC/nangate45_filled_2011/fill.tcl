set platform $::env(PLATFORM)
read_liberty $platform/lib/NangateOpenCellLibrary_typical.lib
read_db /tmp/nangate_no_sdffx1_routefix/encoded.odb
filler_placement -prefix PHYS_FILL {FILLCELL_X32 FILLCELL_X16 FILLCELL_X8 FILLCELL_X4 FILLCELL_X2 FILLCELL_X1}
check_placement -verbose
set blk [ord::get_db_block];set num 0
foreach i [$blk getInsts] {
 if {[string match PHYS_FILL* [$i getName]]} {incr num}
}
puts "FILLER_COUNT $num"
write_db filled.odb
write_def filled.def
write_verilog filled.v
exit
