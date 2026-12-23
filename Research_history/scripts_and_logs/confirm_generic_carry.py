"""Gate a completed candidate on exact extracted timing, electrical and functional evidence."""
from pathlib import Path
import json,re,hashlib,sys
p=Path(sys.argv[1]); expected_cycles=int(sys.argv[2])
for name in ['carry1000.exit','validation.exit','refine.exit','native_capture.exit']:
    assert (p/name).read_text().strip()=='0',name
a=json.loads((p/'accepted_fine.json').read_text())
assert a['accepted'] and a['drc']==0 and a['electrical']==0 and a['unloaded_proven']
assert (p/'carry1000.drc').stat().st_size==0
assert a['constants'].count('LOGIC0_X1/Z')==2
assert f'PASS PIPE=2 retired=1563 expected_signature_values=32 total_cycles={expected_cycles}' in a['func']
e=(p/'carry1000.final_peak.log').read_text()
assert 'ELECTRICAL_VIOLATORS_BEGIN\nELECTRICAL_VIOLATORS_END' in e
ss=[float(x) for x in re.findall(r'([\d.-]+)\s+slack \(MET\)',e)]
assert len(ss)==2 and abs(ss[0]-a['setup'])<1e-6 and abs(ss[1]-a['hold'])<1e-6
audit=(p/'carry1000.audit.log').read_text()
assert 'Found 0 partially unannotated drivers' in audit
u=re.findall(r'There are (\d+) unconstrained endpoints',audit)
if u: assert u==['2'] and 'mem_addr[0]' in audit and 'mem_addr[1]' in audit
rows={int(x[0]):x for x in a['rows']}
assert a['peak']+1 in rows and min(rows[a['peak']+1][1:3])<0
assert rows[a['peak']][3]==0 and min(rows[a['peak']][1:3])>=0
assert 1000 in rows
a.update(target1000=rows[1000],next_fail=rows[a['peak']+1],cycles=expected_cycles,
         sha256={x:hashlib.sha256((p/x).read_bytes()).hexdigest() for x in [
         'carry1000.odb','carry1000.spef','carry1000.v','openroad_native_route.png','openroad_native_detail.png','carry1000.final_peak.log']})
(p/'accepted_fine.json').write_text(json.dumps(a,indent=2))
print(json.dumps(a,indent=2))
