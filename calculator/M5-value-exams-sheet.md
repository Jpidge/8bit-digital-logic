# M5 value exams — run card

**STATUS: ALL FIVE PASSED 2026-11-26 — M5 COMPLETE.**

The register is wired in and audited clean (Audit #9). These five
exams prove it end to end, by hand, from the pins on main.

**Each exam below is complete on its own.** Run one top to
bottom; you never need to look at another exam or another page.
The five dances are identical except for the pin patterns, two
switches, and the run step on the multiply and divide exams.

Three words, used the same way every time:

- **Raise / lower** a pin = poke it to 1 / poke it back to 0.
- **Tick** = poke the clock pin up, then back down. One tick.
- A load happens on the tick that lands **while its LOAD pin is
  up**. So every load is: raise the LOAD pin, tick, lower it.

Entry pins run top to bottom: **bit 7 at the top, bit 0 at the
bottom**. Pin patterns are written in that order. Answers are
read on the result register's east edge: SR0–SR7 are the low
byte, SR8–SR15 the high byte, Z and C sit on the same edge. The
display does **not** follow on its own — it is a separate
machine that needs its own load and run. There is an optional
display add-on at the end of the card; the exams themselves are
read on the pins.

---

## Exam 1 — ADD: 37 + 5

1. **CLEAR.** Raise CLEAR, lower CLEAR. (Clearing is clockless —
   no tick. The registers zero the moment CLEAR goes up.)
2. **Dial 37.** Entry pins: **0 0 1 0 0 1 0 1**. Raise
   LOAD_ENTRY, tick, lower LOAD_ENTRY.
3. **Load the accumulator.** SUBTRACT is 0 — leave it. Raise
   LOAD_ACC, tick, lower LOAD_ACC. The accumulator now holds
   37. (This works because the adder was showing 0 + 37: the
   accumulator started at 0, thanks to step 1.)
4. **Dial 5.** Entry pins: **0 0 0 0 0 1 0 1**. Raise
   LOAD_ENTRY, tick, lower LOAD_ENTRY.
5. **Latch the answer.** OP1 = 0, OP0 = 0. Raise LOAD_RES,
   tick, lower LOAD_RES.
6. **Read.** Low byte should be **0 0 1 0 1 0 1 0** — that's
   42. High byte all 0. Z down, C down.

## Exam 2 — SUB: 37 − 12

1. **CLEAR.** Raise CLEAR, lower CLEAR. (Clockless, no tick.)
2. **Dial 37.** Entry pins: **0 0 1 0 0 1 0 1**. Raise
   LOAD_ENTRY, tick, lower LOAD_ENTRY.
3. **Load the accumulator.** SUBTRACT is still **0** — it must
   be for this step. Raise LOAD_ACC, tick, lower LOAD_ACC.
   The accumulator now holds 37.
4. **Dial 12.** Entry pins: **0 0 0 0 1 1 0 0**. Raise
   LOAD_ENTRY, tick, lower LOAD_ENTRY.
5. **Now** flip SUBTRACT to **1** — now, not a moment earlier.
   The adder is now showing 37 − 12.
6. **Latch the answer.** OP1 = 0, OP0 = 1. Raise LOAD_RES,
   tick, lower LOAD_RES.
7. **Read.** Low byte should be **0 0 0 1 1 0 0 1** — that's
   25. High byte all 0. Z down, **C up**. (C up means no
   borrow — the adder carried out.)

## Exam 3 — MUL: 13 × 11

1. **CLEAR.** Raise CLEAR, lower CLEAR. (Clockless, no tick.)
2. **Dial 13.** Entry pins: **0 0 0 0 1 1 0 1**. Raise
   LOAD_ENTRY, tick, lower LOAD_ENTRY.
3. **Load the accumulator.** SUBTRACT is 0 — leave it. Raise
   LOAD_ACC, tick, lower LOAD_ACC. The accumulator now
   holds 13.
4. **Dial 11.** Entry pins: **0 0 0 0 1 0 1 1**. Raise
   LOAD_ENTRY, tick, lower LOAD_ENTRY.
5. **Load the multiplier.** Raise LOAD_MUL, tick, lower
   LOAD_MUL.
6. **Run it.** Raise RUN_MUL and keep ticking until the
   multiplier's DONE lights. Then lower RUN_MUL.
7. **Checkpoint — do not latch yet.** Look at the P pins on
   the result register's west edge (they are the multiplier's
   outputs, arriving). Low byte should read **1 0 0 0 1 1 1 1**
   (143), high byte all 0. If they are all 0, the run did not
   take — see the failure list before latching anything.
8. **Latch the answer.** OP1 = 1, OP0 = 0. Raise LOAD_RES,
   tick, lower LOAD_RES.
9. **Read.** Low byte should be **1 0 0 0 1 1 1 1** — that's
   143. High byte all 0. Z down. Ignore C on this one — the
   carry cell latches whatever C8 happens to be, and it means
   nothing for a multiply.

## Exam 4 — DIV: 45 ÷ 6

1. **CLEAR.** Raise CLEAR, lower CLEAR. (Clockless, no tick.)
2. **Dial 45.** Entry pins: **0 0 1 0 1 1 0 1**. Raise
   LOAD_ENTRY, tick, lower LOAD_ENTRY.
3. **Load the accumulator.** SUBTRACT is 0 — leave it. Raise
   LOAD_ACC, tick, lower LOAD_ACC. The accumulator now
   holds 45.
4. **Dial 6.** Entry pins: **0 0 0 0 0 1 1 0**. Raise
   LOAD_ENTRY, tick, lower LOAD_ENTRY.
5. **Load the divider.** Raise LOAD_DIV, tick, lower
   LOAD_DIV.
6. **Run it.** Raise RUN_DIV and keep ticking until the
   divider's DONE lights. Then lower RUN_DIV.
7. **Checkpoint — do not latch yet.** Look at the Q and R
   pins on the result register's west edge. Q (low) should
   read **0 0 0 0 0 1 1 1** (7) and R should read
   **0 0 0 0 0 0 1 1** (3).
8. **Latch the answer.** OP1 = 1, OP0 = 1. Raise LOAD_RES,
   tick, lower LOAD_RES.
9. **Read.** Low byte should be **0 0 0 0 0 1 1 1** — that's
   the quotient, 7. High byte should be **0 0 0 0 0 0 1 1** —
   that's the remainder, 3. Z down. Ignore C here too.

## Exam 5 — ZERO: 0 + 0 (proves the Z flag)

1. **CLEAR.** Raise CLEAR, lower CLEAR. (Clockless, no tick.)
2. **Dial 0.** Entry pins: **0 0 0 0 0 0 0 0**. Raise
   LOAD_ENTRY, tick, lower LOAD_ENTRY.
3. **Load the accumulator.** SUBTRACT is 0 — leave it. Raise
   LOAD_ACC, tick, lower LOAD_ACC. The accumulator holds 0.
4. **Dial 0 again.** Entry pins: **0 0 0 0 0 0 0 0**. Raise
   LOAD_ENTRY, tick, lower LOAD_ENTRY.
5. **Latch the answer.** OP1 = 0, OP0 = 0. Raise LOAD_RES,
   tick, lower LOAD_RES.
6. **Read.** Both bytes all 0, and **Z up**. An all-zero frozen
   answer is the one thing that raises Z — that's the proof.

---

## Optional: put an exam's low byte on the display

The display is its own machine (selector → converter →
digits), so it only moves when you run it. After any exam's
latch step:

1. LOAD_SEL **down** (down points the selector at the result
   register; up is the entry peek). Tick once — the selector
   now holds the result's low byte.
2. Raise LOAD_CONV, tick, lower LOAD_CONV. The converter has
   snapshotted the byte.
3. Raise RUN_CONV and keep ticking until the digits settle
   (the conversion takes a fixed run of ticks; the digits
   stop changing when it is done). Lower RUN_CONV.

The display shows the low byte in decimal. If the digits stay
00, pulse CTR_CLR once and redo steps 2–3 — the converter's
counter may be sitting at its done state, which blocks its
clock.

## If an exam fails

- **An exam fails right after one passed:** the CLEAR at its
  step 1 got skipped, so the accumulator load added the last
  exam's first number. Start the exam over, CLEAR first.
- **Exam 2 gives a big wrong number instead of 25:** SUBTRACT
  was already 1 during step 3, so the accumulator loaded
  0 − 37. Start over; SUBTRACT flips at step 5, not before.
- **Exam 4: right low byte, wrong high byte:** the divider
  seat is the suspect — remainder and quotient swapped on
  bits 8–15.
- **Exam 3 latched all zeros:** use the checkpoint to split
  it. If the P pins showed 143 before the latch but SR came
  out 0, the op code slipped — OP1 = 1, OP0 = 1 latches the
  divider's seat, and the divider's outputs were sitting at
  0, which reads exactly like this failure. If the P pins
  themselves were all 0 at the checkpoint, the multiplier's
  run never shifted — redo its load and run steps and give
  it more ticks, watching the P pins for movement.
- **Display shows the entry instead of the result:** LOAD_SEL
  is up — the selector is peeking at the entry. Lower it and
  tick once.
- **SR never changes:** LOAD_RES never fired — check the op
  code was set *before* the LOAD_RES tick, and that the tick
  actually happened.
- **Z stuck up (or down) whatever you load:** Z taps the
  stored bits — its 8-input OR should read the flip-flop
  outputs, not the selector outputs. (Audit #9 traced them:
  they do.)

## After the exams

All five passing means M5 is done: the register, the selector,
and the Z/C flags are proved in main. What remains after that
is ERR on main, the M7 sequencer, and display widening.
