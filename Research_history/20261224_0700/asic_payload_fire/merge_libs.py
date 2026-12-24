from pathlib import Path
import re,gzip,json
D=Path(__file__).resolve().parent
files=sorted((D/'platform/lib/NLDM').glob('*'))
allcells=[];templates=[];common=[];header=None;names=set()
pat=re.compile(r'^  (\w+)\s*\(([^)\n]*)\)\s*\{\n.*?^  \}',re.M|re.S)
for i,f in enumerate(files):
 s=gzip.open(f,'rt').read() if f.suffix=='.gz' else f.read_text()
 blocks=list(pat.finditer(s))
 assert len([b for b in blocks if b.group(1)=='cell'])==len(re.findall(r'^  cell\s*\(',s,re.M))
 assert re.search(r'time_unit\s*:\s*"1ps"',s) and re.search(r'capacitive_load_unit\s*\(1,ff\)',s)
 if header is None:
  header=re.sub(r'library\s*\([^)]*\)', 'library (asap7_rvt_tt_merged)',s[:blocks[0].start()],count=1)
 renames={b.group(2):f'L{i}_{b.group(2)}' for b in blocks if b.group(1) in ['lu_table_template','power_lut_template','normalized_driver_waveform']}
 def rename(t):
  for a,b in renames.items():t=re.sub(r'(?<![\w])'+re.escape(a)+r'(?![\w])',b,t)
  return t
 for b in blocks:
  k,n=b.group(1,2)
  if k=='cell':
   assert n not in names;names.add(n);allcells.append(rename(b.group(0)))
  elif k in ['lu_table_template','power_lut_template','normalized_driver_waveform']:templates.append(rename(b.group(0)))
  elif i==0: common.append(b.group(0))
out=D/'asap7_rvt_tt_merged.lib';out.write_text(header+'\n'+'\n'.join(common+templates+allcells)+'\n}\n')
print('Merged',len(names),'unique cells;',out.stat().st_size,'bytes.')
