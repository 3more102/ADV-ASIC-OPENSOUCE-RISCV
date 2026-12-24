# 06:30 Cairo timing research — rejected trials
No failed trial changes the accepted 2.532 GHz ASAP7 or 196.502 MHz XC7Z020-1 figure.
All timing constraints were retained. Raw failed outputs are archived solely for reproducibility.
- leaf_reset: exact base ASIC/asap7_leaf_rebalance_2532/routed.odb, five clock leaves and reset VT change; native detailed route, extracted setup fails.
- leaf_reset2: base Research_history/20261224_0630/leaf_reset/routed.odb (rejected), further buffer and gate swaps; native detailed route, extracted setup/hold fail.
- fpga_read_free: speculative free-running two-stage register reads; original valid/retire protocol unchanged, full focused RTL/mapped tests PASS, strict target fails.
- fpga_result_predecode: instruction-specific registered one-hot result selectors computed at FETCH; result mux independent of general fsel decode, functional tests PASS, strict targets fail/timeout.
- fpga_weight35/50: fixed accepted mapped netlist, original SDC endpoints and fixed XDC, pure placement tuning; strict197 fails.
## Reproduce
Restore the complete private archive. For each ASIC trial use its saved opt.tcl and route.tcl, symlink multiVT to Research_history/20261223_2030/ASAP7_multiVT_platform and base.odb to the stated prior routed database; run OpenROAD with -exit opt.tcl then -exit route.tcl. Use pinned OpenROAD v2.0-17598-ga008522d8. No test claim for physical silicon or full foundry signoff.
For the RTL variants, use their source and testbench files with the accepted vectors in tests/vectors.hex; compile RTL with Icarus PIPE=2, compare gold.v/new.v with protocol_miter_tb.v, run carry_reset_directed_tb.v and negative_tb.v.
Synthesis command (run from variant directory):
```bash
yosys -p 'read_verilog core.v fpga_top.v; chparam -set PIPE 2 top; synth_xilinx -family xc7 -top top -nodsp -nowidelut; check -assert; stat; write_json wrapped.json; write_verilog -noattr wrapped.v'
```
nextpnr-xilinx target xc7z020clg400-1, same XDC from Constraints/fixed.xdc, local target.sdc. Seed 2, threads 2, timing weight 45 / critexp4 except weight35/critexp6 or weight50/critexp4. Router2 alternate weights, slack order, timing-driven rip-up except result-predecode 197 no-tmg trial. Exact outputs, logs and source are retained. Stopped timing-driven rip-up trial had zero resource overuse intermittently but 11–64 failing timing paths, no valid final timing result.
- leaf39_only: exact accepted 2532 base, one clock leaf BUFx8->BUFx10-SL upgrade; native DRT13->0 but setup still fails at2532. 
- leaf39_locality: base leaf39_only/routed.odb, four mem_addr output FF locality moves + three data VT gate changes; detailed route DRT0 but setup fails; do not promote.
