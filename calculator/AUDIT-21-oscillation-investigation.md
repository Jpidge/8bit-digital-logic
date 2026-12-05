# Audit #21 — oscillation investigation (2026-11-28)

File: `calculator_circruit-e4cb1431.circ`.

Symptom: an oscillation warning on the first click of the
second tick of a conductor run; no red on main, the display
converter full of red inside.

Main verified clean in this file: LOAD_CONV pin restored on
converter.load, DS0/DS1 short fixed, RUN_CONV = DISPLAY_RUN,
no driver conflicts.

Converter internals mapped (statics):
- DONE = counter c3 · ¬c2 · ¬c1 · c0 (count 9), via a 4-input
  AND, negate1/negate2.
- Every flip-flop clock in the converter comes from a valve:
  OR of two AND terms (SYS_CLK · RUN_CONV · ¬DONE, and a
  load term).
- No combinational cycle through the converter's gates or
  add3 blocks.

Discriminating tests (John): ticking idle after CLEAR is
calm; LOAD_CONV held up and ticking is calm. From CLEAR,
GO up, one tick, GO down — oscillation on the NEXT tick,
the LOAD → EXECUTE edge. CTR_CLR was disconnected from the
converter only and the oscillation persisted, so the
CTR_CLR release edge was eliminated as the trigger.

CORRECTION (John, same night): Rowan's claim that the
converter's CTR_CLR pin "connects to nothing" was wrong.
The pin (labeled "clear count" on the converter's
appearance) sits exactly on the counter clear-OR's input
port at (740,980) — a coincident-port connection with no
wire, invisible to the wire-following audit. Counter.clear
= clr OR CTR_CLR. Rowan's related claim that the counter
"clears itself with DONE" was also wrong: the DONE wire
merely passes near the clear OR.

Lesson: coincident connections defeat the net audit anywhere
a pin, Constant, or gate port can touch. Treat singleton-net
verdicts on pins as provisional.
