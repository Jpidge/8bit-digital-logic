# M4 Step 3 — Run Control (divider)

**Status:** M4 step 2 verified 2026-11-23 ~12:01 CT — the 45÷6 hand exam
passed (tick 6 R = 00000101, Q = 01000001; tick 8 Q = 7, R = 3). This
sheet is step 3 only: the run control. Same format as the M3/M4 sheets —
mechanism, hints, exams. You build it; the sheet keeps the map.

## The mechanism, in one breath

It is M3 step 3 again, unchanged. The divider needs exactly 8 ticks and
then it must stop itself: a **valve** (a 3-input AND: the clock, the run
signal, and NOT-done) that feeds the clock to the shift register and the
counter, and a **counter** that counts the ticks and raises **done** at 8
(**decode 8** — a gate that reads the counter's bits and fires only when
they read 1000). When done rises, the valve shuts, the clock stops, the
counter parks at 8, done stays up, the valve stays shut. Self-stopping,
no latch needed. The full wiring map is in the M3 sheet's step 3 — what
follows here is only what changes for the divider.

**Names, in your style:** LOAD_DIV, RUN_DIV. The divider's pins are
LOAD_DIV (one tick loads everything) and RUN_DIV (high for the whole
run, like RUN_MUL).

## The divider's wiring map

- **Valve** = SYS_CLK · RUN_DIV · ¬done. Same 3-input AND as the
  converter's and the multiplier's.
- **Gated clock** (the valve's output) feeds exactly two things:
  div_shift's clk and the counter's clk. d_register doesn't need it —
  load is low during the run, so it holds either way.
- **done = decode 8** off the counter: c3 · ¬c2 · ¬c1 · ¬c0. Same
  decode gate as M3's, c0 through a NOT bubble.
- **Register clock** = (SYS_CLK · LOAD_DIV) OR (gated clock). The
  valve is shut during load, so the load tick needs its own road —
  same as M3.
- **LOAD_DIV drives two loads at once:** div_shift's load pins
  (R ← 0, Q ← the dividend) AND d_register's load (D ← the divisor).
  One tick loads the whole machine. Forgetting d_register here is the
  easy miss — if D isn't loaded on the same tick, the first
  subtraction reads whatever D held before.
- **Counter clock = the valve's output only.** Never the clock OR's
  output — that's the M3 step-3 fault 2 trap (the counter drinking the
  load tick and parking at 9). The counter must never see the load tick.
- **Counter clr** ties to the same clear pin as everything else. A
  clear before each run puts the counter at 0 and drops done — if done
  is still up from the last run, the valve never opens.
- **div_shift's run pin = RUN_DIV, plain.** It stays high after done;
  harmless, because the clock is what's cut.
- **new_quo / fit routing is untouched from step 2:** fa8b's C8out
  still forks to both pins. Step 3 adds no wires to the adder or the
  choice gates.

## GO sequence

Set the dividend and divisor pins → pulse clear → LOAD_DIV high, one
clock tick, LOAD_DIV low → RUN_DIV high and let SYS_CLK run → eight
ticks pass, the valve shuts itself, Q and R hold the answer, the
counter parks at 8.

## Proof — hands-free

- **45 ÷ 6** hands-free → Q = 00000111 (7), R = 00000011 (3),
  counter parked at 8. Same numbers as the hand exam, no hand on the
  clock.
- **Edge exam 1 — 255 ÷ 1:** every tick fits. Each tick the shifted R
  is 1, 1 − 1 = 0 with no borrow, so every quotient bit is 1. Final:
  Q = 11111111 (255), R = 00000000, counter 8.
- **Edge exam 2 — 0 ÷ 7:** nothing ever fits. The shifted R stays 0,
  0 − 7 always borrows, so every quotient bit is 0. Final: Q = 0,
  R = 0, counter 8.

## Traps (the ones that bit M3, plus the divider's own)

1. **Counter clock tap** — valve output only, never the OR. (M3
   fault 2; you fixed it once already. Same wire, same mistake
   waiting.)
2. **Decode 8, not 9** — c0 negated. The counter never sees the load
   tick, so it must stop at 8. (M3 fault 3; the converter's decode-9
   gate carried over once before.)
3. **Load both registers** — LOAD_DIV must reach d_register as well
   as div_shift. A divider that loads Q but not D divides by the
   previous divisor.
4. **Clear before each run** — counter at 0, done down. A leftover
   done from the last run means the valve opens never.

## After this step

M4 is functionally complete on the bench. Then: package the divider
as a DIVIDER subcircuit — copy div_bench, don't cannibalize it (same
as the multiplier) — and wire it into main next to its brother. The
÷0 decision from the M4 sheet §5 is still open, and it is M7's
business: make the call before the control unit, since M7 has to know
what to display.
