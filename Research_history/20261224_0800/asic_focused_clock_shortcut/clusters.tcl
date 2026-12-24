local_output_clock focused_fault_leaf BUFx2_ASAP7_75t_SL clknet_2_3_0_clk 28728 58320 {_12435_}
local_output_clock focused_mem_leaf BUFx4_ASAP7_75t_SL clknet_2_3_0_clk 35370 49410 {_13392_ _13393_ _13395_}
local_output_clock focused_data_leaf BUFx4_ASAP7_75t_SL clknet_2_3_0_clk 34560 59940 {_12116_ _13402_}
# The reset input limiting path uses two geometry-identical threshold lowerings.
foreach {name old new} {_08704_ AND2x2_ASAP7_75t_L AND2x2_ASAP7_75t_SL _07367_ AND2x2_ASAP7_75t_R AND2x2_ASAP7_75t_SL} {
 set i [$b findInst $name];set m [$i getMaster];set dest [$db findMaster $new]
 if {[$m getName] ne $old || [$dest getWidth]!=[$m getWidth] || [$dest getHeight]!=[$m getHeight]} {error "geometry mismatch $name"}
 if {![$i swapMaster $dest]} {error "swap failed"}
 puts "RESET_PATH_VT $name $old $new"
}
