# Audit #16 — layout tidy verification (2026-11-27)

File: `calculator_circruit-0a4222a9.circ`, circuit `control_unit`.
Verdict: **CLEAN — the tidy changed the handwriting, not the
machine.** Every net from Audit #15 re-verified, this time
tunnel-aware (tunnels join nets by label, no wire needed).

What the updates were:
- All input pins regrouped to a left column (SYS_CLK, CLEAR,
  GO, FIN, OP1, OP0, DIV_DONE, ERR) — the inputs-left /
  outputs-right convention. One exception: the MUL_DONE pin
  sits on the right, next to and_RM. Cosmetic only.
- Long hauls replaced by tunnels: in_LOAD, in_EXEC, OP0, OP1,
  DIV_DONE, ERR. Each tunnel pair verified to join the correct
  nets, including row-level checks: is_MUL's negated top input
  is the OP0 tunnel (is_MUL = OP1·¬OP0, still exact), and
  and_RD's two negated inputs are the DIV_DONE and ERR tunnels.
- Sections labeled in text: STATE MACHINE over the core,
  DECODER over the decode cluster.
- LOAD_RES / DISPLAY_RUN pins moved next to and_DONE.

All eight control lines, both D equations, and the shared
opcode decodes resolve exactly as in Audit #15. M7 remaining:
the FIN field.
