# Audit #19 — integration fixes + first live run (2026-11-27)

File: `calculator_circruit-550e5301.circ`, circuit `main`, plus
John's bench report the same evening.

Static findings:
- GO pin added on main and wired to the conductor ✓.
- DISPLAY_RUN had landed on the display converter's `load`
  port instead of RUN_CONV. Fix given: move the wire to
  RUN_CONV in main, take the RUN_CONV hand pin off that net.
  John applied both changes ("your two pin changes worked").
- Everything else on main verified bit-true: E fan-out (entry
  pins are coincident on the ei ports), A fan-out, P/Q/R/S into
  the result register, DS into the converter, no net with two
  drivers.

Bench confirmation (John, ~23:02 CT): CLEAR, enter 3, GO held
through tick 1 — LOAD_ENTRY and CTR_CLR light from the control
unit (correct LOAD state); E still dark until the tick-2 edge
captures it (correct — LOAD_ENTRY is a level during LOAD, the
register latches on the edge); tick 2 clean, values reach the
adder; LOAD_ACC and a tick — **addition works under the
conductor.** The earlier tick-2 error did not reproduce under
the corrected procedure (CLEAR first, GO straddling the tick);
Rowan's first test script had wrongly dropped GO before the
tick — procedure corrected and logged.

M7 bench exams remaining: MUL run, DIV run, divide-by-zero,
back-to-back ops, and the display auto-showing in DONE now
that DISPLAY_RUN drives RUN_CONV.
