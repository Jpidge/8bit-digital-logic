# Audit #14 — M7 decode cluster, second pass (2026-11-27)

File: `calculator_circruit-153833df.circ`, circuit `control_unit`.
Verdict: **Audit #13 faults 1 and 2 FIXED. Two items remain,
both around the DONE signals.**

## Fixed since #13
- Shared opcode decodes built once, as suggested:
  is_MUL = OP1·¬OP0 (bubble on the OP0 input) ✓,
  is_DIV = OP1·OP0 ✓.
- LOAD_MUL = in_LOAD · is_MUL ✓ (was decoding SUB).
- LOAD_DIV = in_LOAD · is_DIV ✓.
- RUN_MUL = in_EXEC · is_MUL · ¬(input 2) and
  RUN_DIV = in_EXEC · is_DIV · ¬(input 2) — the RUN gates now
  read the opcode decodes and the in_EXEC tap directly (in_EXEC
  is tapped from the core's S1·¬S0 AND). The permanent-0
  cascade through the LOAD lines is gone.
- CTR_CLR = LOAD_ENTRY = in_LOAD tap ✓;
  LOAD_RES = DISPLAY_RUN = and_DONE (S1·S0) ✓.
- Core re-verified exact (both D equations, pre/clk/clr).
- Note: the S1/S0 output pins were removed in the re-layout.
  The state bits are internal-only now — fine for the finished
  box (nothing on main reads them); it only means the state
  can't be watched from outside the circuit.

## Remaining
1. **The ¬DONE ingredients hang on unconnected stubs.**
   and_RM's third input and and_RD's third input are short
   wires that end mid-canvas, labeled MUL_DONE / DIV_DONE in
   text. They touch no pin. The single DONE pin (940,1040) is
   read by nothing. Fix: give the stubs real sources — two
   input pins, MUL_DONE and DIV_DONE (see Audit #13's design
   note: FIN needs them separate anyway), wired to those
   inputs. MUL_DONE / DIV_DONE are *inputs received from the
   multiplier / divider* (their DONE ports, built in M3/M4 for
   this handshake) — on the bench they are hand pins, like FIN.
2. **RUN_DIV is still missing ¬ERR.** and_RD has 3 inputs
   (in_EXEC, is_DIV, ¬DIV_DONE). The ERR pin exists but no gate
   reads it. Widen and_RD to 4 inputs and add ¬ERR (bubble on
   the ERR input), or pre-AND is_DIV·¬ERR. Without it, a
   divide-by-zero would still try to run the divider.
