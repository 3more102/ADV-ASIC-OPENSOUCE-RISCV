import sys,re
from pathlib import Path
import matplotlib
matplotlib.use('Agg')
import matplotlib.pyplot as plt
names=['clk','reset','instr_valid','instr_ready','retired','mem_valid','fault']
data={n:[] for n in names};ids={};tm=0
for l in Path(sys.argv[1]).read_text().splitlines():
 if l.startswith('$var'):
  t=l.split()
  if t[2]=='1' and t[4] in names:ids[t[3]]=t[4]
 elif l.startswith('#'):tm=int(l[1:])/10
 elif l and l[0] in '01xz' and l[1:] in ids:
  data[ids[l[1:]]].append((tm, int(l[0]) if l[0] in '01' else 0.5))
fig,ax=plt.subplots(figsize=(10,2.1),dpi=170)
for i,n in enumerate(names):
 pts=[(t,v) for t,v in data[n] if t<=50]
 assert pts,n
 x=[p[0] for p in pts]+[50]; y=[(len(names)-1-i)+0.57*p[1] for p in pts]+[(len(names)-1-i)+0.57*pts[-1][1]]
 ax.step(x,y,where='post',lw=.8,color='#007F82' if i in (2,3,4) else '#405467')
ax.set_yticks([len(names)-1-i+.28 for i in range(len(names))],names,fontsize=8)
ax.set_xlim(0,50);ax.set_ylim(-.2,7);ax.set_xlabel('Simulation clock cycles (functional, not physical timing)',fontsize=8)
ax.grid(axis='x',color='#d6dddd',linewidth=.5);ax.tick_params(axis='x',labelsize=7)
fig.tight_layout(pad=.8);fig.savefig(sys.argv[2],facecolor='white')
