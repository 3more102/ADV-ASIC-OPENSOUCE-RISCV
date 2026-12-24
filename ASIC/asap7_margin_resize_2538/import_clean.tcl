set_thread_count 1
foreach f [lsort [glob multiVT/lib/NLDM/*]] {read_liberty $f}
read_lef multiVT/lef/asap7_tech_1x_201209.lef
read_lef rvt_platform/lef/asap7sc7p5t_28_R_1x_220121a.lef
read_lef multiVT/lef/asap7sc7p5t_28_L_1x_220121a.lef
read_lef multiVT/lef/asap7sc7p5t_28_SL_1x_220121a.lef
read_def base.def
set b [ord::get_db_block];puts "ACCESS_POINTS_FRESH [llength [$b getAccessPoints]]"
write_def fresh.def
write_verilog fresh.v
write_db fresh.odb
exit
