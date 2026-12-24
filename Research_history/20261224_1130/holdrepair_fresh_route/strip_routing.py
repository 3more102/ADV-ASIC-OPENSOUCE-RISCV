from pathlib import Path
import sys,re,json
s=Path(sys.argv[1]).read_text()
prefix,rest=s.split('\nNETS ',1);netpart,suffix=rest.split('\nEND NETS',1)
head,records=netpart.split(';',1)
out=[];changed=0
for rec in records.split(';'):
 if not rec.strip():continue
 if re.search(r'\+ (ROUTED|FIXED|COVER|NOSHIELD)\b',rec):
  rec=re.split(r'\+ (?:ROUTED|FIXED|COVER|NOSHIELD)\b',rec,1)[0].rstrip()
  changed+=1
 out.append(rec+' ;')
assert len(out)==int(head.strip())
new=prefix+'\nNETS '+head+';'+''.join(out)+'\nEND NETS'+suffix
Path('unrouted.def').write_text(new)
print(json.dumps({'original_nets':len(out),'route_records_removed':changed,'components_and_pins_unchanged':True}))
