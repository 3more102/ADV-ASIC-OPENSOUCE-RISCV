from pathlib import Path
import json,re,hashlib
p=Path('/tmp/riscv-carry/clone_eco')
for name in ['carry1000.exit','validation.exit','freq_above1200.exit','final_peak.exit','native_capture.exit']:
 assert (p/name).read_text().strip()=='0',name
a=json.loads((p/'accepted_physical.json').read_text())
s=(p/'carry1000.freq_above1200.log').read_text()
rr=[tuple(map(float,x)) for x in re.findall(r'FREQUENCY (\d+)\nworst slack ([\d.-]+)\nworst slack ([\d.-]+)\ntns ([\d.-]+)',s)]
allrows={x[0]:tuple(x) for x in a['rows']};allrows.update({x[0]:x for x in rr})
r=max(x for x in allrows.values() if min(x[1:3])>=0 and x[3]==0)
assert int(r[0])==1204,r
assert min(allrows[1205][1:3])<0
e=(p/'carry1000.final_peak.log').read_text();assert 'ELECTRICAL_VIOLATORS_BEGIN\nELECTRICAL_VIOLATORS_END' in e
ss=[float(x) for x in re.findall(r'([\d.-]+)\s+slack \(MET\)',e)]
assert len(ss)==2 and abs(ss[0]-r[1])<1e-6 and abs(ss[1]-r[2])<1e-6,ss
assert a['drc']==0 and a['unloaded_proven'] and a['constants'].count('LOGIC0_X1/Z')==2 and a['func'].startswith('PASS')
audit=(p/'carry1000.audit.log').read_text()
assert 'Found 0 partially unannotated drivers' in audit and re.search(r'There are 2 unconstrained endpoints',audit)
assert (p/'carry1000.drc').stat().st_size==0
assert allrows[1000][1]>0 and allrows[1000][2]>0
a.update(accepted=True,name='Four-byte carry pipeline + spatial gate cloning ECO',peak=int(r[0]),setup=r[1],hold=r[2],electrical=0,rows=sorted(allrows.values()),target1000=allrows[1000],next_fail=allrows[1205])
a['sha256']={x:hashlib.sha256((p/x).read_bytes()).hexdigest() for x in ['carry1000.odb','carry1000.spef','carry1000.v','openroad_native_route.png','openroad_native_detail.png','carry1000.final_peak.log']}
(p/'accepted_fine.json').write_text(json.dumps(a,indent=2))
print(json.dumps(a,indent=2))
