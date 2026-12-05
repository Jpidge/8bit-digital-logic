# M7 bench exams on main — run instructions (2026-11-27)

Everything below is on **main**. Numbers are baked into each exam.
The one rule that matters most: **a GO pulse must straddle a
tick** — GO up, tick, GO down. A pulse that never crosses a
tick is invisible to the sequencer.

## The master run (any operation)

1. CLEAR up, CLEAR down. No tick — clear is clockless.
2. Set the eight entry pins to your number. The bottom pin of
   the eight is ei0 (worth 1), the top is ei7 (worth 128).
3. Set the opcode on OP1 and OP0: ADD = both down, SUB = OP0
   up only, MUL = OP1 up only, DIV = both up. For SUB, also
   raise the SUBTRACT hand pin (the adder's carry-in is still
   hand-driven); for every other op, SUBTRACT stays down.
4. GO up. Tick once — the machine enters LOAD (CTR_CLR and
   LOAD_ENTRY light). GO down.
5. Tick again — the entry register captures your number on
   this edge, and the machine enters EXECUTE.
6. ADD and SUB: tick once into DONE, once more home. Four
   ticks total.
   MUL and DIV: keep ticking while EXECUTE holds. The machine
   waits there until the multiplier or divider raises its
   DONE; then one tick into DONE, one more home.
7. During DONE, LOAD_RES and DISPLAY_RUN light: the result
   register latches the answer on the tick out of DONE, and
   the display runs itself. No hand pins needed.

## Loading the accumulator (A) by hand

The accumulator is the other operand for every op, and the
conductor does not load it — LOAD_ACC is still yours.

From a cleared machine (A = 0): enter the value on the entry
pins, run one ADD (master run steps 1–5). During EXECUTE the
adder is showing 0 + your value. Raise LOAD_ACC, tick once
(A captures the sum; the machine steps into DONE), lower
LOAD_ACC, tick once more to bring the machine home.

## Exam MUL — 13 × 11 = 143

1. Load A with 13 (procedure above).
2. Entry pins to 11. Opcode MUL: OP1 up, OP0 down.
3. GO up, tick, GO down. Tick — E captures 11, EXECUTE
   begins, RUN_MUL lights.
4. Keep ticking. EXECUTE holds while the multiplier works.
   When MUL_DONE rises, the next tick enters DONE.
5. One more tick home. The result register holds 143 and the
   display shows 143.

## Exam DIV — 45 ÷ 6 = 7 remainder 3

1. Load A with 45.
2. Entry pins to 6. Opcode DIV: OP1 up, OP0 up.
3. GO up, tick, GO down. Tick — E captures 6, EXECUTE begins,
   RUN_DIV lights.
4. Keep ticking until DIV_DONE rises; one tick into DONE, one
   more home.
5. Quotient 7 sits in the result register's low byte (the
   display shows 7). The remainder 3 is in the divider's R
   outputs — read it on the wires feeding the result
   register's R inputs.

## Exam ERR — divide by zero

1. Load A with 45 (any nonzero value works).
2. Entry pins to 0. Opcode DIV: both up. ERR lights as soon
   as the opcode is set — it only needs OP = DIV and E = 0.
3. GO up, tick, GO down. Tick into EXECUTE: **RUN_DIV never
   lights** — ERR blocks it. One tick into DONE, one home.
   Four ticks, no division ever runs.

## Exam BACK-TO-BACK — no CLEAR between operations

1. Run any operation to completion (machine back in IDLE).
2. Without touching CLEAR: change the entry pins (and the
   opcode, if you want a different op), GO up, tick, GO down,
   and run it through exactly as before.
3. The second run must behave identically to a cleared one —
   LOAD clears the counters itself via CTR_CLR.
