import pathlib,json
names=['core_v1.v','core.v','core_lazy.v','core_decode.v','core_commit.v','core_fast.v','core_lean.v','fpga_top.v','tb.v','lazy_tb.v','mapped_tb.v','fpga_tb.v','negative_tb.v','program_tb.v','vectors.hex','program.hex','make_vectors.py','make_program.py','asic.tcl','finish.tcl','frequency.tcl','timing_check.tcl','flow.sdc','fpga.sdc','fixed.xdc','audit_fpga.py','summarize.py','layout.tcl','global_only.tcl','global_freq.tcl','bounded_route.tcl','audit_constants.tcl','arithmetic_contract.v','global_peak.tcl','frequency_refine.tcl']
files={x:pathlib.Path(x).read_text() for x in names}
# Provide package-pin source locally instead of depending on previous workspace layout.
files['package_pins.csv']=pathlib.Path('../riscv-sequential-gate/fpga/package_pins.csv').read_text()
files['audit_fpga.py']=files['audit_fpga.py'].replace('../riscv-sequential-gate/fpga/package_pins.csv','package_pins.csv')
files['README.md']='''# Independent RISC-V timing study
New educational RV32I subset, not the original course core. No privileged ISA/M/cache/MMU or signoff claim. Synthetic FPGA package pins, not board constraints. For best clock use fast; lean preserves baseline CPI. Variant code and tests are reproducible.
Run: python RISC_V_Independent_Reproduce.py --emit NEW_DIRECTORY
For RTL test add --verify --iverilog PATH --vvp PATH and optional --ivl-dir PATH.
For native ASIC add --asic (or --asic-global for estimated timing without DRT) --yosys PATH --openroad PATH --platform NANGATE45_DIR. For FPGA add --fpga --nextpnr PATH. The exact original commands were run with pinned versions in the report; different source filenames, binaries/seeds or system versions may change mapping and routing.
Run audit_fpga.py inside emitted directory for internal pin, clock, FF and distributed-RAM coverage. 100 MHz timing-allow-fail is a recording mode, not a pass.
'''
p=pathlib.Path('RISC_V_Independent_Reproduce.py'); p.write_text(pathlib.Path('emitter_template.py').read_text().replace('__FILES__',repr(files),1))
