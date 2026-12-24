# 14:30 Cairo — targeted hold repair and two distinct FPGA logic experiments
## Accepted base v39
ASIC predictive ASAP7 TT 2538 MHz, SS 2281 MHz, same route artificial scalar
stress 2520 MHz PASS; FF hold -10.769205 ps with 265 negative endpoints,
sum -968.608604 ps. FPGA XC7Z020CLG400-1 accepted internal 196.5022583 MHz.

## Targeted same-route VT screen
24 start/capture FFs of the actual 12 worst FF paths, two alternate same-family
VTs each, 48 native TT/SS/FF cases. No single swap which preserved both TT2538
and SS2281 setup/hold improved FF count/aggregate; exact BASE and RESTORED.
Measured max setup slack on all 12 endpoints: TT 200.0–255.7 ps, SS 174.2–253.3 ps;
FF minimum hold −9.082651 to −10.769205. Selected single-pin non-inverting
BUFx2_R D delay insertions into exactly these 12 endpoints as distinct
physical experiment, rather than prior full-tree repair. Exact inverse
collapsing buffers recovers all original 8,793 terminal maps. New 8,805
instances, same 172 pins, one existing cell moved; pre-route mapped vector
test passed 1,563 retires/50,016 register values/17,628 cycles.

## Two functionally verified FPGA trials (both rejected for timing)
1. Mapped conditional substitution: 34 direct state[2]=LOAD_PREP input pins
redirected to latched op_load only in exclusive result_q D cones. Structural
inverse exact, 94,208 overapproximate state combinations, 102,400 inductive
successor checks, 6,144 enabled-equivalence and 2,132 reset truth cases pass.
Actual physical candidate JSON SHA c18faaeffd3d778081aa671a5df95446e0782d557bac5293a49fb4fc24d20012.
First Yosys JSON hierarchy check failed because parameter metadata on blackbox
declarations was absent; simulation-only active hierarchy remained exact and
pinned Xilinx cells_sim.v blackboxes reloaded, hierarchy/check PASS. Actual
mapped 1563 retirements/50016 values PASS. Strict 200 MHz native route
190.76687622070312 FAIL, 4435/4435 internal points, 2243 FF/2185 LUT;
critical path shifted to fsel[4]→3 LUT→pc_q[6], 4.37ns routing/.88ns logic.
No accepted frequency increase.
2. Same-cycle branch retime: signed high-byte bias in CALC0; branch decision
and validity registered in CALC1; EXEC branch control only uses registered
flags. 131,072 bias cases, 1,728 branch cases, 27,648 alignment cases pass;
RTL 1563/50016/12752, exact 20k cycle protocol miter, 10 invalid/misaligned,
32 directed reset, 1,024 signed/unsigned/invalid/misaligned edge branch
scenarios and 36,864 cycle checks PASS. Actual mapped 1563/50016 PASS.
Strict 200 MHz native route 188.85740661621094 FAIL, all 4433/4433 internal
points, 2242 FF/2180 LUT. No accept. Both candidate variants retain fixed
I/O/pin constraints and no fabricated board measurement.

## Accepted independent fresh routed hold-repair companion
Fresh clean DEF import, actual routing DRT47→0. Extracted TT2538 setup
+0.063741/hold+4.686821 ps/TNS0; TT2539 fails setup −0.091441. Actual
SS2281 +0.034042/+11.499482 ps/TNS0, SS2282 fail −0.158054.
Actual FF at 2280 hold −9.026627 ps; 253 negative endpoints, rounded
sum −851.875703 ps. Native FF worst and count improved vs base v39 but
FF hold still not closed. Artificial ±2% stress2519 +0.156680/+1.367795 ps
PASS, 2520 setup −0.000833 ps FAIL (TNS rounds to 0). Prior stress2520
route is retained as distinct peak-stress result. Independent fresh DRT/RCX reroute exact ODB/DEF/V and SPEF DATE-only. Both mapped 1563/50016/17628 PASS; 8805 instances/145 types and 99 cell geometry contracts; zero direct/electrical/scoped VT.AUX.2; all 32 GDS layers recursive XOR empty. Accepted separate FF hold companion only; no manufactured silicon or full foundry/MCMM claim.

## Clock drive follow-up (screening only)
113 individual drive alternatives on the v39 route: exact base/restore,
10 candidates preserved TT/SS constraints and improved one FF metric.
On the new native hold12 route, 8 of those alternatives were rescreened
against unchanged extracted SPEF and all three corners. Leaf63 x8→16f
decreased FF negatives 253→251 (sum −846.048074 ps, worst unchanged);
leaf66 x10→12 reduced aggregate to −842.346721 ps, count and worst unchanged;
leaf44 x8 L→x8 SL improved worst to −9.025544 ps and count 252 but
consumed TT/SS setup margin. All returned exactly to the base after
restoration. No fresh physical routing, no acceptance or Fmax increment.
