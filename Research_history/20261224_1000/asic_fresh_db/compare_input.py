import re,hashlib,json,sys
from pathlib import Path
def canonical(s):
    # OpenROAD writes simple named-connected standard-cell instances.
    mod=re.search(r'\bmodule\s+(\S+)\s*\((.*?)\);',s,re.S);assert mod
    ports=tuple(re.findall(r'[^,\s]+',mod[2]))
    inst={}
    for master,name,body in re.findall(r'^\s*(\w+_ASAP7_75t_[RLS]+)\s+(\S+)\s*\((.*?)\);',s,re.M|re.S):
        assert name not in inst
        pins=re.findall(r'\.(\w+)\(\s*([^()]*?)\s*\)',body,re.S)
        assert len(dict(pins))==len(pins)
        inst[name]=(master,sorted(pins))
    return ports, sorted(inst.items())
a=Path(sys.argv[1]);b=Path(sys.argv[2]);x=canonical(a.read_text());y=canonical(b.read_text())
assert x==y,(len(x[1]),len(y[1]))
assert len(x[1])==8793
assert Path('fresh_input.def').read_bytes()==Path('imported.def').read_bytes()
out={'input_logical_netlist_sha256':hashlib.sha256(a.read_bytes()).hexdigest(),'imported_logical_netlist_sha256':hashlib.sha256(b.read_bytes()).hexdigest(),'instances':len(x[1]),'ports_ordered':len(x[0]),'canonical_ports_and_instance_pins_equal':True,'fresh_def_byte_identical':True,'fresh_def_sha256':hashlib.sha256(Path('fresh_input.def').read_bytes()).hexdigest()}
Path('import_evidence.json').write_text(json.dumps(out,indent=2)+'\n');print(out)
