# Audit #12 — M7 control_unit sequencer core (2026-11-27)

File: `calculator_circruit-77ebbb7f.circ`, circuit `control_unit`.
Verdict: **CLEAN** — both next-state equations verified net-for-net
against the file, plus one staging note (below).

## The flip-flops
- Both are John's own `d_ff_nand`, labeled D1 (top) and D0 (bottom).
- `pre` on both: a Constant sits exactly on the port (default 1 —
  parked, correct for the active-low preset).
- `clk` on both: the SYS_CLK pin net. `clr` on both: the CLEAR pin
  net. Shared, as designed.

## Top cluster → D1's D input (via its OR)
- AND labeled `S0*S1i`: inputs land on the D0.Q net (S0) and the
  D1.Qi net (¬S1). Term = **¬S1·S0** ✓
- AND labeled `S1*S0i`: inputs land on the D1.Q net (S1) and the
  D0.Qi net (¬S0). Term = **S1·¬S0** ✓
- Next S1 = ¬S1·S0 + S1·¬S0 — exact.

## Bottom cluster → D0's D input (via its OR)
- AND labeled `S1i*S0i*GO` (3 inputs): D1.Qi (¬S1), D0.Qi (¬S0),
  GO pin. Term = **¬S1·¬S0·GO** ✓
- AND labeled `S1*S0i*FIN` (3 inputs): D1.Q (S1), D0.Qi (¬S0),
  FIN pin. Term = **S1·¬S0·FIN** ✓
- Next S0 = ¬S1·¬S0·GO + S1·¬S0·FIN — exact.

## Outputs
- Pin S1 sits on the D1.Q net; pin S0 sits on the D0.Q net. The
  feedback trunks and the output taps are the same wires, as
  designed.

## Staging notes (not faults)
- The eight decode pins (CTR_CLR, LOAD_ENTRY, LOAD_MUL, LOAD_DIV,
  RUN_MUL, RUN_DIV, LOAD_RES, DISPLAY_RUN) are placed but unwired,
  and they are currently **input-type** pins. The decode cluster
  *produces* those lines, so each pin must be flipped to
  **output** type before the cluster is wired into them —
  otherwise the pin and the gates would both try to drive the
  same net.
- OP0, OP1, ERR, MUL_DONE, DIV_DONE pins are placed but unwired:
  they belong to the FIN field, which is not built yet. The FIN
  hand pin is the current stand-in, per the FIN field sheet.
