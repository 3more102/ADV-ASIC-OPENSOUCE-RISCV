set_thread_count 1
foreach f [lsort [glob multiVT/lib/NLDM/*]] {read_liberty $f}
read_lef multiVT/lef/asap7_tech_1x_201209.lef
read_lef rvt_platform/lef/asap7sc7p5t_28_R_1x_220121a.lef
read_lef multiVT/lef/asap7sc7p5t_28_L_1x_220121a.lef
read_lef multiVT/lef/asap7sc7p5t_28_SL_1x_220121a.lef
read_def fresh_input.def
read_guides fresh_input.guide
write_def imported.def
write_verilog imported.v
write_db imported.odb
exit
