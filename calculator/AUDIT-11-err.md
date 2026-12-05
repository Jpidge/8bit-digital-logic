# Audit #11 — ERR on main

File: `calculator_circruit-935b6bd5.circ` (uploaded 2026-11-26 13:00 CT)
Verdict: **CLEAN** — ERR is wired exactly per the flags sheet
(with John's NOR substitution).

## What was checked, net by net on main

- **Divisor-zero:** one 8-input NOR gate beside the entry
  register. Its eight inputs land on the E7–E0 nets, top to
  bottom, each exactly once. Every one of those nets still
  carries its full fan-out (entry_register.E, adder.B,
  divider.D, multiplier.ma, display_sel_register.ei) — the
  tap disturbed nothing.
- **Is-div:** one AND gate; its two inputs are the OP1 net and
  the OP0 net (the same nets that feed result_register.OP1/OP0).
- **Combine:** one AND gate whose inputs are the NOR's output
  (routed down the long run to the control-pin column) and the
  is-div output. Its output drives the **ERR** output pin.

So ERR = OP1 · OP0 · NOR(E0–E7), live on main, exactly as
designed. M7 can read it before deciding whether to run the
divider.

## Cosmetic note

The component label `divisor_zero` sits on the final combining
AND, not on the NOR. The NOR is the actual divisor-zero gate.
Wiring is unaffected; only the name tag is on the wrong box.
