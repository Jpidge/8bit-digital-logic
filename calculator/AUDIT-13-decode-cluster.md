# Audit #13 — M7 decode cluster, first pass (2026-11-27)

File: `calculator_circruit-c3642369.circ`, circuit `control_unit`.
Verdict: **core untouched and still exact; 5 of 8 decode lines
correct; 3 faults, all in the opcode side of the cluster.**

## Still clean (re-verified in this file)
- Sequencer core: both D equations net-for-net as in Audit #12;
  pre parked, SYS_CLK/CLEAR shared; S1/S0 output pins on the
  D1.Q / D0.Q nets.
- All four state decodes: IN_IDLE = ¬S1·¬S0 (output unused — no
  control line needs IDLE; harmless), in_LOAD **tapped** from the
  core's S0·S1i AND (not rebuilt), IN_EXEC = S1·¬S0,
  IN_DONE = S1·S0. Labels fixed: "11 - DONE", "EXECUTE".

## Correct lines (5)
- CTR_CLR = in_LOAD ✓ · LOAD_ENTRY = in_LOAD ✓ (same tapped net)
- LOAD_DIV = in_LOAD · OP1 · OP0 ✓
- LOAD_RES = IN_DONE ✓ · DISPLAY_RUN = IN_DONE ✓ (same net)

## Faults (3)
1. **LOAD_MUL decodes SUB, not MUL.** AND_LM's inputs are
   in_LOAD, OP0 (plain), OP1 (negated, input 2) →
   in_LOAD · OP0 · ¬OP1 = the 01 pattern. MUL is 10: the bubble
   belongs on **OP0**, with OP1 plain.
2. **RUN_MUL / RUN_DIV can never rise.** AND_RM = IN_EXEC ·
   LOAD_MUL and AND_RD = IN_EXEC · LOAD_DIV. The LOAD lines are
   high only in state 01, IN_EXEC only in state 10 — the AND of
   the two is permanently 0. The RUN gates must read the opcode
   decodes directly, not the LOAD lines.
3. **The "not done yet" ingredients are missing.** The ERR and
   DONE pins are placed but land on no gate. RUN_MUL needs
   ¬MUL_DONE; RUN_DIV needs ¬ERR · ¬DIV_DONE.

## Design note — the single DONE pin
MUL_DONE / DIV_DONE were consolidated into one DONE pin. That
can only work if something upstream selects which unit's DONE
the pin carries, by opcode. Simpler, and matching the FIN
sheet: restore the two pins, MUL_DONE and DIV_DONE, and let
each RUN line read its own unit's DONE.

## Suggested restructure (kills all three fault classes)
Build the two opcode decodes **once**, as shared taps —
is-mul = OP1·¬OP0, is-div = OP1·OP0 (is-div is already familiar
from ERR on main) — then:
- LOAD_MUL = in_LOAD · is-mul · LOAD_DIV = in_LOAD · is-div
- RUN_MUL = IN_EXEC · is-mul · ¬MUL_DONE
- RUN_DIV = IN_EXEC · is-div · ¬ERR · ¬DIV_DONE
The FIN field will tap is-mul / is-div too.
