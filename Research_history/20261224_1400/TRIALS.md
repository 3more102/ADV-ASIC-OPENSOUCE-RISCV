# 13:30–14:00 Cairo — recovery of interrupted distinct timing experiments
The cloud temporary filesystem restarted before the preceding unaccepted trial data
was archived. Canonical v38 ZIP was re-downloaded from its exact published Library
backing ID, SHA-256 verified, then restored; all 6,243 logical SHA-256 values and
nine accepted evidence verifiers passed. Local temporary historical terminal files
were hash-verified before being streamed/evicted to fit disk. The ZIP retains them.
No new accepted frequency is inferred from the interruption.

## FPGA: exact replay of five-cell chain anchoring (rejected)
The earlier unarchived result was repeated once to recover actual raw evidence.
Five cells from the accepted mapped netlist were constrained: state[2] source
FDRE moved from SLICE_X97Y148/AFF to SLICE_X97Y130/AFF, three LUTs and result_q[16]
capture FDRE retained earlier positions. Exact inverse object equality proves
only placement attributes changed. Five actual routed BELs checked. Native
strict target 197.005508 MHz failed at 186.0811309814453 MHz, all 4435 internal
timing points covered, 2243 FF/2211 LUT/78 fixed pads. The replay reproduces
previous observed frequency, not a new maximum. Existing logically identical
mapped wrapper checked 1,563 retirements and 50,016 register values with
Icarus Verilog 11.0 (official Debian 11.0-1.1+b1 amd64 binary package,
SHA256 14d9d14dc8256fd89667fb68c3bd93f1c57310b9c95b33fb0d4b7719c887ae2f).
Native new critical path state[7] to FF has 4.80 ns routing, 0.57 ns logic.
Last accepted FPGA 196.5022583 MHz unchanged.

## ASIC recovered preliminary screening
91 substitutions of 13 clock leaf drivers at TT/SS/FF, baseline and restored
checks exact for each corner. Two sizing changes (49 x12→x10; 65 x8→x10)
tested in memory with existing extracted RC: TT2538 setup +0.071748 ps, hold
+3.612333 ps; 2539 fails. SS2281 setup +0.043229 ps, hold +11.562113 ps;
2282 fails. Explicit ±2% cell and net stress 2518 setup +0.322534 ps, hold
+1.215916 ps; FF2280 hold −10.769247 ps, still failing. All these values
repeat prior observed preliminary screen. They are not new physically
accepted timing, because the original RC is unchanged. Actual full native
DRT via clean exact DEF import and extraction is in progress; previous
single-leaf interrupted raw route outcome is unknown.

Native 49+65 drive resize after clean exact previous DEF import: two master
records changed, exact 8,793 instance terminal maps and all pin records,
fresh detailed routing 15→0 actual. TT 2,538 MHz setup +0.078743/hold
+3.384765 ps TNS0; 2,539 fails setup -0.076439 ps. SS 2,281 MHz setup
+0.053180/hold +11.572049 ps TNS0; 2,282 fails -0.138917 ps. Explicit
scalar ±2% stress 2,520 MHz +0.014488/+0.993039 ps TNS0, 2,521 fails
-0.142941 ps. Actual FF worst hold -10.769205 ps (265 negative endpoints;
sum -968.608604 ps) still not closed. Native direct, electrical, 99 cell
contracts and bound types 145, mapped 1,563 retires/50,016 values/17,628
cycles, scoped GDS VT.AUX.2 zero. Independent full route has now established
the actual exact accepted result; see linked evidence and verifier.
