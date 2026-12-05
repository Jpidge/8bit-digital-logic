# Audit #17 — FIN field (2026-11-27)

File: `calculator_circruit-e99e2966.circ`, circuit `control_unit`.
Verdict: **CLEAN — FIN is exact, and M7's logic is complete.**

The FIN field is built inside control_unit (bottom right), the
FIN hand pin is gone, and the field's output rides a FIN tunnel
pair into the D0 cluster's S1·¬S0·FIN AND — the exact net the
hand pin used to feed. Row-level verification of all four gates:

- MUL term (3-input AND, middle input negated):
  OP1 · ¬OP0 · MUL_DONE ✓
- DIV term (3-input AND): OP1 · OP0 · (ERR + DIV_DONE) ✓
- Small OR: ERR + DIV_DONE ✓
- Final OR (3-input, top input negated):
  FIN = ¬OP1 + OP1·¬OP0·MUL_DONE + OP1·OP0·(ERR + DIV_DONE) ✓

Two builder's compressions, both correct: the terms are built
from the raw OP pins instead of tapping is_MUL/is_DIV, and
¬OP1 is a bubbled input on the final OR instead of a NOT gate.

Everything else in control_unit re-verified unchanged (core
equations, decode cluster, all eight output lines). Remaining
for M7: John's bench exams of the whole unit (ADD walk, MUL,
DIV, divide-by-zero, back-to-back ops), then the box drops
onto main.
