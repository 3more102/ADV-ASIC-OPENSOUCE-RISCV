from pathlib import Path
s=Path('base.v').read_text();assert s.count('result_q<=result;')==1 and s.count('LOAD_PREP: result_q<=load_result;')==1
# Result data may free-run; architectural write stays exactly gated by wr_sel_q.
# Hold operands, registered opcode and captured load_word still control the correct transaction.
s=s.replace('result_q<=result; ','').replace('     LOAD_PREP: result_q<=load_result;\n','')
needle=' // Only externally meaningful state and register validity are reset.'
assert s.count(needle)==1
s=s.replace(needle,' // Unconditionally capture the dedicated result bus: no FSM-state data mux.\n always @(posedge clk) result_q<=op_load ? load_result : result;\n'+needle)
Path('core.v').write_text(s)
Path('gold.v').write_text(Path('base.v').read_text().replace('module riscv_core','module gold_core',1))
Path('new.v').write_text(s.replace('module riscv_core','module new_core',1))
