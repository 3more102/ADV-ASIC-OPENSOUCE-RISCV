#!/usr/bin/env bash
set -euo pipefail
P=<ARCHIVE_ROOT>
D=$(realpath "$1");cd "$D";mkdir -p GDS_scope;cd GDS_scope
S="$P/ASIC/asap7_output_resize_2537/GDS_scope"
cp "$S/"{tech.lyt,cell_geometry.py,vt_overlap_audit.py,verify_replay_gds.py} .
export PYTHONPATH=<WORKSPACE>/wave8/klayout-deps
R="$P/Research_history/20261223_2000/pending/asap7sc7p5t_28_R_220121a.gds";L="$P/ASIC/asap7_route_preserving_2195/GDS_scope/asap7sc7p5t_28_L_220121a.gds";SL="$P/Research_history/20261223_2000/pending/asap7sc7p5t_28_SL_220121a.gds"
python "$P/Research_history/20261223_2000/KLayout_technology/def2stream.py" --design-name riscv_core --in-def ../routed.def --in-files "$R $L $SL" --out-file bundle.gds --tech-file tech.lyt >stream.log 2>&1;echo $? >stream.exit
python cell_geometry.py >cell_geometry.log 2>&1;echo $? >cell_geometry.exit
python vt_overlap_audit.py >vt.log 2>&1;echo $? >vt.exit
