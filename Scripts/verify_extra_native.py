#!/usr/bin/env python3
"""Check native timing, both router DRC gates, exact replay, function, and GDS scope."""
from pathlib import Path
import re,hashlib,json,sys
base=Path(__file__).resolve().parents[1]
def sha(p): return hashlib.sha256(p.read_bytes()).hexdigest()
def check_native(d,r,e):
    for f,h in e['sha256'].items():
        assert sha(d/f)==h,(f,'native hash')
        if f in e['replay_exact_files']:assert sha(r/f)==h,(f,'replay hash')
    for p in (d,r):
        assert (p/e['drc_file']).stat().st_size==0
        assert (p/'supplemental_drc.txt').stat().st_size==0
        assert (p/'supplemental_drc.exit').read_text().strip()=='0'
        if e['technology']=='ASAP7':
            for f,setup in [(e['peak'],e['setup_ps']),(e['peak']+1,e['next_fail_ps'])]:
                s=(p/f'audit_{f}.log').read_text(); vals=list(map(float,re.findall(r'worst slack ([\d.-]+)',s)))
                assert abs(vals[0]-setup)<1e-6 and abs(vals[1]-e['hold_ps'])<1e-6
                if f==e['peak']:
                    assert min(vals)>0 and 'tns 0.000000' in s and 'ELECTRICAL_VIOLATORS_BEGIN\nELECTRICAL_VIOLATORS_END' in s
                    assert 'Found 9 unannotated drivers.' in s and 'Found 0 partially unannotated drivers.' in s
                    lines=s.splitlines();a=lines.index('Found 9 unannotated drivers.');b=lines.index('Found 0 partially unannotated drivers.')
                    assert {x.strip() for x in lines[a+1:b]}<=set((p/'routed.unloaded.txt').read_text().splitlines())
        else:
            s=(p/'freq_fine.log').read_text(); rows={int(f):[float(a)*1000,float(b)*1000,float(c)*1000] for f,a,b,c in re.findall(r'FREQUENCY (\d+)\nworst slack ([\d.-]+)\nworst slack ([\d.-]+)\ntns ([\d.-]+)',s)}
            assert abs(rows[e['peak']][0]-e['setup_ps'])<1e-6 and abs(rows[e['peak']][1]-e['hold_ps'])<1e-6 and rows[e['peak']][2]==0
            assert abs(rows[e['peak']+1][0]-e['next_fail_ps'])<1e-6 and rows[e['peak']+1][0]<0
            assert 'ELECTRICAL_VIOLATORS_BEGIN\nELECTRICAL_VIOLATORS_END' in (p/'final_peak.log').read_text()
        if (p/'mapped.log').exists():assert 'PASS PIPE=2 retired=1563 expected_signature_values=32 total_cycles=16065' in (p/'mapped.log').read_text()
    assert 'PASS PIPE=2 retired=1563 expected_signature_values=32 total_cycles=16065' in (r/'mapped.log').read_text()
    print('PASS',e['technology'],e['peak'],'MHz extracted, raw/replay hashes, native DRC x2, mapped functional; GDS/PG scope explicitly separate.')
for f in sorted((base/'Verification').glob('20261223_2030_*_Evidence.json')):
    e=json.loads(f.read_text());check_native(base/e['native_dir'],base/e['replay_dir'],e)
