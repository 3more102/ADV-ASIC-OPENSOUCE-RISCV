from pathlib import Path
import sys
base=Path(sys.argv[1]).read_text();s=base
s=s.replace('reg prep_bad;', 'reg prep_bad;\n reg prep_bad_q; reg [3:0] prep_mask_q; reg [31:0] prep_wdata_q;')
# Compute on the already registered address result one cycle ahead, not on mem_addr_q.
a=s.index(' reg [3:0] prep_mask;');b=s.index(' reg [1:0] byte_off;',a)
s=s[:a]+s[a:b].replace('mem_addr_q','address_calc')+s[b:]
s=s.replace('if(mem_op) mem_addr_q<=address_calc;', '''if(mem_op) begin
         mem_addr_q<=address_calc;
         prep_bad_q<=prep_bad;
         prep_mask_q<=prep_mask;
         prep_wdata_q<=b<<(8*address_calc[1:0]);
       end''')
s=s.replace('MEM_PREP: if(prep_bad)', 'MEM_PREP: if(prep_bad_q)')
s=s.replace('mem_wdata<=b<<(8*mem_addr_q[1:0]); mem_wstrb<=prep_mask;', 'mem_wdata<=prep_wdata_q; mem_wstrb<=prep_mask_q;')
Path('core.v').write_text(s)
Path('gold.v').write_text(Path(sys.argv[2]).read_text().replace('module riscv_core','module gold_core',1))
Path('new.v').write_text(s.replace('module riscv_core','module new_core',1))
