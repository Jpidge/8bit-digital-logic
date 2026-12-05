# M4 — Divider (shift-and-subtract)

**Status:** sheet delivered 2026-11-22, the evening M3 completed. M3 is
done in every particular (exam, boss, ×0, ×1, run control, CTR_CLR
reset), so this is the next machine. Same format as the M3 sheet:
spec, mechanism, parts map, steps — hints, not a finished build. You
build it, bench it, and the sheet keeps the map.

**Confidence note:** the algorithm below was checked exhaustively in
Python before this sheet was written — all 65,280 dividend/divisor
pairs with divisor > 0 divide correctly, zero mismatches. The
register-level wiring is a design sketch at hint level, the same way
M3's was: it still has to earn its place on the bench.

## 1. Spec

- **OP 11 DIV.** Inputs: dividend (8 bits), divisor (8 bits).
  Outputs: quotient Q (8 bits), remainder R (8 bits).
- **Exams (SPEC):** 45 ÷ 6 = 7 remainder 3. Edge exams: 255 ÷ 1 =
  255 r 0; 0 ÷ 7 = 0 r 0.
- **Division by zero — OPEN, your call (see §5).** The bare mechanism
  answers ÷0 with Q = 255, R = the dividend — deterministic garbage.
  Decide what the SPEC should say before you build the control around
  it, or leave it undefined and note it.

## 2. The mechanism — long division, in hardware

This is the division you learned on paper, done one bit at a time.
Two registers work as one 16-bit pair, remainder on top, quotient
below: **{R, Q}**. The divisor **D** sits in its own register and
never moves.

Each of the 8 ticks does three things, in this order:

1. **Shift {R, Q} left by one.** R's bottom bit takes Q's top bit
   (the next dividend bit slides into the remainder); Q's bottom bit
   is where the new quotient bit will land.
2. **Subtract: R − D.** (fa8b in SUB mode — B inverted, carry-in 1.
   Borrow = NOT the carry-out, ¬C8.)
3. **Decide, and that decision is the quotient bit:**
   - No borrow (the subtraction fit): R keeps the difference,
     quotient bit = **1**.
   - Borrow (it didn't fit): R keeps its old value — the subtraction
     is undone, which is why this is called *restoring* division —
     quotient bit = **0**.

After 8 ticks, Q is the quotient and R is the remainder.

**Worked trace — the SPEC exam, 45 ÷ 6:**

| tick | R (after) | Q (after) | what happened |
|-----:|-----------|-----------|---------------|
| 0 | 00000000 | 00101101 | loaded: R = 0, Q = 45 |
| 1 | 00000000 | 01011010 | shift; 0 − 6 borrows → R holds, bit 0 |
| 2 | 00000000 | 10110100 | shift; 0 − 6 borrows → R holds, bit 0 |
| 3 | 00000001 | 01101000 | shift; 1 − 6 borrows → R holds, bit 0 |
| 4 | 00000010 | 11010000 | shift; 2 − 6 borrows → R holds, bit 0 |
| 5 | 00000101 | 10100000 | shift; 5 − 6 borrows → R holds, bit 0 |
| 6 | 00000101 | 01000001 | shift; 11 − 6 = 5, no borrow → R = 5, bit 1 |
| 7 | 00000100 | 10000011 | shift; 10 − 6 = 4, no borrow → R = 4, bit 1 |
| 8 | 00000011 | 00000111 | shift; 9 − 6 = 3, no borrow → R = 3, bit 1 |

Final: Q = 00000111 = 7, R = 00000011 = 3. ✓

Notice the first five ticks do nothing but shift — the remainder is
too small to subtract from yet. The work all happens in the last
three ticks. That is normal for this algorithm, not a fault.

## 3. Parts map — what reuses, what's new

**Reuse (already built and proven):**
- **fa8b** in SUB mode, across R: A inputs = the SHIFTED R (A_i takes
  R_{i−1}'s output, A_0 takes Q7 — the subtraction must see the
  remainder as it is after this tick's shift, per §2's order), B
  inputs = D's outputs, carry-in 1. Its S outputs are the candidate
  new R; its C8out, inverted, is the borrow. (Corrected 2026-11-23:
  the original line said "A inputs = R's outputs," which is loose —
  wired straight, the adder tries the unshifted R and the exam fails
  at tick 6. §2's trace is the authority.)
- **m_register** holds D: load the divisor once, hold all 8 ticks.
  Same job it did in M3.
- **R lives in div_shift's top half** (not in the accumulator —
  corrected 2026-11-23: the original line put R in the accumulator,
  which would leave two R registers and no clean restore path).
  The restore choice happens at each R cell's shift-mode input:
  the cell takes the fa8b's S bit when the subtraction fit
  (C8out = 1), and the plain shifted bit when it borrowed (C8out =
  0). Same idea as mul_shift's s7–s0 pins, one choice gate per
  cell. (The accumulator keeps doing its own job in main; it is
  not part of the divider.)
- **Run control, wholesale from M3 step 3:** valve + counter4b +
  decode 8 + the load road. Same 8 ticks, same self-shut, same
  counter parks at 1000. Copy it; do not redesign it. (And the same
  two traps apply: the counter drinks only from the valve, never from
  the clock OR; the decode is 8 — c0 negated — because the counter
  never sees the load tick.)
- **clear / CTR_CLR** as they stand.

**New (one genuinely new part):**
- **div_shift** — a 16-bit LEFT-shifting register, R section on top,
  Q section below. Mirror image of mul_shift, which shifts right.
  Each cell needs the same SH/LD/HLD gates mul_shift's cells have,
  but shifting left: a cell takes its neighbor *below* it (bit i
  takes bit i−1). Two seams: R's bottom cell takes Q's top bit (Q7),
  and Q's bottom cell takes the serial-in — which is the quotient
  bit, ¬borrow, decided fresh each tick. On the load tick, R loads 0
  and Q loads the dividend from its In pins.

**Naming (same rules as M3):** in div_shift, "Q" is the bottom-half
section only (outputs Q0–Q7), "R" is the top-half section
(R0–R7). A flip-flop's stored-bit output is "flip-flop output,"
never "Q pin." **Borrow** = ¬C8 out of the fa8b's subtraction — the
signal that decides everything each tick. **Quotient bit** = ¬borrow,
the serial-in at Q0.

## 4. Steps

1. **div_shift bench.** Build the left-shifting register and bench
   it alone, the way M3 step 1 benched mul_shift: load a pattern
   into Q with R = 0, then shift it left with serial-in 0 and watch
   it march one cell per tick, then with serial-in 1. Check the
   R0 ← Q7 seam with a pattern that carries a 1 across it
   (10101010 is a good one — it shows up as an alternating train).
2. **Subtract + restore.** fa8b across R with D in m_register
   (A inputs read the *shifted* R — A_i takes R_{i−1}, A_0 takes Q7;
   see §3). C8out is the referee: it is the quotient bit, into
   Q0's serial-in (div_shift's new_quo pin), and it picks each R
   cell's shift-mode input — S bit when C8out = 1, plain shifted
   bit when 0. Bench by hand first: set R and D by loading, run one
   tick, and check R either took the difference or held — the two
   cases are the whole machine.
3. **Run control.** Copy M3's step 3 — the full divider-specific map
   is now its own sheet: `M4-step-3-run-control-sheet.md` (LOAD_DIV /
   RUN_DIV pins, GO sequence, the two edge-exam traces, and the four
   traps). Proof: 45 ÷ 6 hands-free →
   Q = 00000111, R = 00000011, counter parked at 8. Then the edge
   exams: 255 ÷ 1 and 0 ÷ 7.
4. **Leftovers.** The ÷0 decision from §5, and readout: Q and R are
   read off probes for now. The display path is M7's job.

## 5. Open decision — division by zero

The bare mechanism divides by zero like this: R − 0 never borrows,
so every quotient bit comes out 1 and R never changes. 45 ÷ 0 gives
Q = 255, R = 45. That is what the gates do if you build nothing
special. Options, all honest:

- **Leave it:** the SPEC says ÷0 is undefined, and the machine's
  answer is whatever the gates do. Cheapest, and true to the bare
  machine.
- **Define it:** e.g. Q = 0, R = dividend on ÷0 — needs a
  zero-detect on D (one 8-input NOR) gating the quotient bits and
  the R load. One gate's worth of work, but it is a decision, not a
  discovery.
- **Flag it:** a DIV0 output pin that goes high when D = 0. Same
  zero-detect, surfaced instead of handled.

Your call, before or after the build — but make it before M7, since
M7 has to know what to display.
