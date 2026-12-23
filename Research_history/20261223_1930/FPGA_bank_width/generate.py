from pathlib import Path
src=Path('/tmp/RISCV_DATA_PACKAGE/RTL/core_carry_bankselect.v').read_text()
for n in (8,16):
 d=Path(f'/tmp/fpga_bank_sweep/banks{n}');d.mkdir(exist_ok=True)
 width=n.bit_length()-1;k=32//n
 new=src.replace('bank_a[0:3],bank_b[0:3]',f'bank_a[0:{n-1}],bank_b[0:{n-1}]').replace('input [1:0] bank;',f'input [{width-1}:0] bank;').replace('k<8;k=k+1','k<%d;k=k+1'%k).replace('bank*8+k',f'bank*{k}+k').replace('bank_idx<4;',f'bank_idx<{n};').replace('bank_idx[1:0]',f'bank_idx[{width-1}:0]')
 for x in ('a','b'):
  orig='|'.join(f'bank_{x}[{i}]' for i in range(4))
  new=new.replace(orig,'|'.join(f'bank_{x}[{i}]' for i in range(n)))
 assert new!=src
 (d/'core.v').write_text(new);(d/'gold.v').write_text(src.replace('module riscv_core','module gold_core',1)); (d/'new.v').write_text(new.replace('module riscv_core','module new_core',1))
