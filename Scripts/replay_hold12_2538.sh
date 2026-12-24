#!/usr/bin/env bash
set -euo pipefail
P=$(cd "$(dirname "$0")/.." && pwd)
: "${OPENROAD:=openroad}" "${IVERILOG:=iverilog}" "${VVP:=vvp}"
N="$P/ASIC/asap7_hold12_2538";B="$P/ASIC/asap7_margin_resize_2538";T="$P/ASIC/asap7_route_preserving_2500"
D=$(mktemp -d);cd "$D"
python "$P/Research_history/20261224_1030/corner_models/reproduce_corner_inputs.py"
ln -s "$B/routed.def" base.def
ln -s "$P/Research_history/20261223_2030/ASAP7_multiVT_platform" multiVT
ln -s "$P/Research_history/20261223_1830/ASAP7_pilot/platform" rvt_platform
cp "$N/"{import_clean.tcl,opt.tcl,route.tcl,flow.sdc,audit_routed.tcl,audit_SS_boundary.tcl,audit_FF.tcl,audit_margin_boundary.tcl,audit_margin_extended.tcl,check_direct.tcl,audit_constants_asap7.tcl,hold_all.tcl,bind_all.tcl,asap7_SEQ_for_icarus.v,derive_vt_models_indexed.py} .
"$OPENROAD" -exit import_clean.tcl >import.log 2>&1;cmp base.def fresh.def
"$OPENROAD" -exit opt.tcl >opt.log 2>&1
"$OPENROAD" -exit route.tcl >route.log 2>&1;test ! -s routed.drc
for f in odb def v;do cmp routed.$f "$N/routed.$f";done
diff <(grep -v '^\*DATE' routed.spef) <(grep -v '^\*DATE' "$N/routed.spef")
for f in 2537 2538 2539;do SDC_FILE=flow.sdc FREQ_MHZ=$f "$OPENROAD" -exit audit_routed.tcl >audit_$f.log 2>&1;diff <(grep -A2 '^worst slack' audit_$f.log) <(grep -A2 '^worst slack' "$N/audit_$f.log");done
for c in SS FF;do
 a=$c;[ "$c" != SS ]||a=SS_boundary
 CORNER=$c CORNER_LIB_DIR="$D/models/$c" "$OPENROAD" -exit audit_$a.tcl >audit_$a.log 2>&1;diff <(grep -A3 '^CORNER_POINT' audit_$a.log) <(grep -A3 '^CORNER_POINT' "$N/audit_$a.log")
 CORNER=$c CORNER_LIB_DIR="$D/models/$c" "$OPENROAD" -exit bind_all.tcl >bind_$c.log 2>&1;grep -q 'BIND_TOTAL 8805 TYPES 145 MISMATCH 0 BAD 0' "bind_$c.log"
done
CORNER=FF CORNER_LIB_DIR="$D/models/FF" "$OPENROAD" -exit hold_all.tcl >hold_all.log 2>&1
diff <(sed -n '/^Startpoint /,$p' hold_all.log) <(sed -n '/^Startpoint /,$p' "$N/hold_all.log")
for f in margin_boundary margin_extended;do "$OPENROAD" -exit audit_$f.tcl >audit_$f.log 2>&1;diff <(grep -A3 '^STRESS_BOUNDARY' audit_$f.log) <(grep -A3 '^STRESS_BOUNDARY' "$N/audit_$f.log");done
"$OPENROAD" -exit check_direct.tcl >direct.log 2>&1;test ! -s supplemental_drc.txt
"$OPENROAD" -exit audit_constants_asap7.tcl >constants.log 2>&1
ln -s routed.v target.v
python - "$P" <<'PY'
import sys
from pathlib import Path
p=Path('derive_vt_models_indexed.py');p.write_text(p.read_text().replace('<ARCHIVE_ROOT>',sys.argv[1]))
PY
python derive_vt_models_indexed.py >model_contract.log
grep -q 'PASS 99 Liberty logic and LEF equivalent' model_contract.log
ln -s "$P/tests/vectors.hex" vectors.hex
M="$P/Research_history/20261223_1830/ASAP7_pilot/platform/verilog/stdcell";args=();vp=();if [[ -n ${IVL_BASE:-} ]];then args=(-B "$IVL_BASE");vp=(-M "$IVL_BASE");fi
"$IVERILOG" "${args[@]}" -g2012 -s tb -Ptb.PIPE=2 -o final.vvp routed.v "$M"/asap7sc7p5t_{AO,OA,INVBUF,SIMPLE}_RVT_TT_*.v asap7_SEQ_for_icarus.v VT_functional_aliases.v "$T/mapped_state_tb.v" >compile.log 2>&1
"$VVP" "${vp[@]}" final.vvp | tee mapped.log;grep -q 'retired=1563 register_values_checked=50016 total_cycles=17628' mapped.log
python "$P/Scripts/verify_hold12_structure.py" "$B" "$D"
mkdir GDS_scope; cd GDS_scope
cp "$N/GDS_scope/"{tech.lyt,cell_geometry.py,vt_overlap_audit.py,verify_replay_gds.py} .
python - "$P" <<'PYGDS'
import sys
from pathlib import Path
p=Path('cell_geometry.py');p.write_text(p.read_text().replace('<ARCHIVE_ROOT>',sys.argv[1]))
PYGDS
R="$P/Research_history/20261223_2000/pending/asap7sc7p5t_28_R_220121a.gds"
L="$P/ASIC/asap7_route_preserving_2195/GDS_scope/asap7sc7p5t_28_L_220121a.gds"
SL="$P/Research_history/20261223_2000/pending/asap7sc7p5t_28_SL_220121a.gds"
python "$P/Research_history/20261223_2000/KLayout_technology/def2stream.py" --design-name riscv_core --in-def ../routed.def --in-files "$R $L $SL" --out-file bundle.gds --tech-file tech.lyt >stream.log 2>&1
python cell_geometry.py >cell_geometry.log
python vt_overlap_audit.py >vt.log
python verify_replay_gds.py "$N/GDS_scope/bundle.gds" bundle.gds >geometry_evidence.json
echo "PASS fresh native DRT/RCX, mapped state, exact connectivity inverse and scoped GDS replay in $D. FF hold still open."
