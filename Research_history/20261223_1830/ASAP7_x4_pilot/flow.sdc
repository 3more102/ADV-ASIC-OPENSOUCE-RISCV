# ASAP7 Liberty time unit ps and capacitance fF; same absolute IO/load/uncertainty as Nangate45.
create_clock -name clk -period 333.333333 [get_ports clk]
set_clock_uncertainty 50 [get_clocks clk]
set_input_delay -clock clk -max 200 [get_ports {reset instr_valid instr[*] mem_ready mem_rdata[*]}]
set_input_delay -clock clk -min 80 [get_ports {reset instr_valid instr[*] mem_ready mem_rdata[*]}]
set_output_delay -clock clk -max 200 [all_outputs]
set_output_delay -clock clk -min 80 [all_outputs]
set_load 10 [all_outputs]
