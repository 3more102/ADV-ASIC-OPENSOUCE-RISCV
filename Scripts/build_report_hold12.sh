#!/usr/bin/env bash
set -euo pipefail
P=${1:?archive root}
OUT=${2:?output file}
GEN=${3:-$P/Scripts/make_landscape_2538_hold12_fpga196.py}
export GHZ_DIR="$P/ASIC/native" FPGA_DIR="$P/FPGA/spec_capture/native196"
export FPGA_STRICT=196 FPGA_CYCLES=12752
export FPGA_FASM="$(sha256sum "$FPGA_DIR/routed.fasm" | cut -d' ' -f1)"
export FPGA_ARCHIVE_SHA="$(sha256sum "$P/FPGA/spec_capture/wrapped.json" | cut -d' ' -f1)"
export GHZ_ARCHIVE_SHA="$(sha256sum "$P/Native_archives/RISC_V_2067MHz_Native_Route.tar.gz" | cut -d' ' -f1)"
export FPGA_GRADE3_DIR="$P/FPGA/grade3/native248"
export FPGA_GRADE3_FASM="$(sha256sum "$FPGA_GRADE3_DIR/routed.fasm" | cut -d' ' -f1)"
export FPGA_SDF_JSON="$FPGA_DIR/critical_sdf_crosscheck.json"
export ASAP7_EVIDENCE="$P/Verification/20261224_0830_asap7_dummy_load_2536_Evidence.json"
export ASAP_ECO_DIR="$P/ASIC/asap7_dummy_load_2536"
export FILL_EVIDENCE="$P/Verification/20261223_2030_nangate45_filled_2067_Evidence.json"
export CLEAN_EVIDENCE="$P/Verification/20261223_2030_nangate45_filled_2011_Evidence.json"
export REPORT_OUT="$OUT"
export SENSITIVITY_JSON="$P/Research_history/20261224_0930/asic_derate_sensitivity/sensitivity.json"
export ASAP_MARGIN_DIR="$P/ASIC/asap7_margin_2517_2pct"
export MARGIN_EVIDENCE="$P/Verification/20261224_1000_asap7_margin_2517_Evidence.json"
export CORNER_DIR="$P/ASIC/asap7_corner_2277"
export CORNER_EVIDENCE="$P/Verification/20261224_1300_asap7_corner2277_Evidence.json"
export PHYSICAL_DIR="$P/ASIC/asap7_margin_resize_2538"
export PHYSICAL_EVIDENCE="$P/Verification/20261224_1400_asap7_margin_resize2538_Evidence.json"
export HOLD12_DIR="$P/ASIC/asap7_hold12_2538"
export HOLD12_EVIDENCE="$P/Verification/20261224_1430_asap7_hold12_2538_Evidence.json"
python "$GEN"
