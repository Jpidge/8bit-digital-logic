# counter4b, rebuilt synchronous — build sheet (2026-11-28)

The counter keeps its face: same four pins — clock, clear,
c0, c1, c2, c3 — so it drops into every host canvas (the
converter, the multiplier, the divider) with no rewiring
anywhere else. Only the insides change.

## Why this shape

Every oscillation tonight lived in a stage whose clock was
another stage's output standing at a level, with its D tied
to its own complement. In this build, **all four stages take
the counter's clock pin directly** — one real clock, which
parks low — and the counting moves into the D wiring. All
four stages change on the same edge, so the count steps
cleanly with no ripple, and the converter's DONE decode
never sees a transient count.

## The parts

- 4 × d_ff_nand (stages 0–3, left to right)
- Gates: five 2-input AND, one 2-input NAND, one more
  2-input AND and one more 2-input NAND for stage 3, three
  2-input OR. Counted per stage below.

## Shared wiring (all four stages)

1. **clk**: every stage's clk pin takes the counter's
   **clock** pin. One bus, four taps. No stage is clocked
   by another stage — this is the whole point of the build.
2. **clr**: every stage's clr pin takes the counter's
   **clear** pin. One bus, four taps, as now.
3. **pre**: a Constant, value 1, sitting on each stage's
   pre port. Four Constants.
4. **Q**: stage 0's Q is c0, stage 1's Q is c1, stage 2's Q
   is c2, stage 3's Q is c3 — straight to the output pins,
   as now.

## The D wiring, stage by stage

A stage toggles when every stage below it is showing 1, and
holds otherwise. Each stage's D is built as: toggle-branch
AND, hold-branch AND, one OR — the register-cell shape you
already know. Every complement comes from a Qi pin; there
are no NOT gates in this build.

**Stage 0** — toggles every clock. No gates at all:
- D = its own **Qi**, a single wire looped back.

**Stage 1** — toggles when c0 is 1:
- AND #1: inputs c0 and stage 1's **Qi**. (toggle branch)
- AND #2: inputs stage 0's **Qi** and stage 1's **Q**.
  (hold branch — stage 0's Qi is "not c0", free of charge)
- OR #1: inputs AND #1 out and AND #2 out. Output → stage
  1's D.

**Stage 2** — toggles when c0 and c1 are both 1. Call that
signal T2:
- AND #3: inputs c0 and c1. Output is **T2**.
- NAND #1: inputs c0 and c1 (the same pair). Output is
  **not-T2**.
- AND #4: inputs T2 and stage 2's **Qi**. (toggle branch)
- AND #5: inputs not-T2 and stage 2's **Q**. (hold branch)
- OR #2: inputs AND #4 out and AND #5 out. Output → stage
  2's D.

**Stage 3** — toggles when T2 and c2 are both 1. Call that
T3. Note T3 is built from T2, not from three fresh inputs:
- AND #6: inputs **T2** and c2. Output is **T3**.
- NAND #2: inputs **T2** and c2. Output is **not-T3**.
- AND #7: inputs T3 and stage 3's **Qi**. (toggle branch)
- AND #8: inputs not-T3 and stage 3's **Q**. (hold branch)
- OR #3: inputs AND #7 out and AND #8 out. Output → stage
  3's D.

## Bench exam — count to 9 and beyond

On the bench, with the counter's own clock and clear pins:

1. clear up, clear down. No tick — clear is clockless.
   Read c3 c2 c1 c0: **0 0 0 0**.
2. Tick the clock pin and read after each tick. The count
   must walk in plain binary, one step per tick, never
   skipping, never flickering through a wrong value:
   tick 1 → 0001, 2 → 0010, 3 → 0011, 4 → 0100, 5 → 0101,
   6 → 0110, 7 → 0111, 8 → 1000, **9 → 1001**, 10 → 1010,
   11 → 1011, 12 → 1100, 13 → 1101, 14 → 1110, 15 → 1111,
   16 → 0000 (it wraps).
3. The checkpoint that matters: after tick 9 the pattern is
   **c3 and c0 up, c2 and c1 down** — exactly what the
   converter's DONE AND is decoded to catch.

   (Checked 2026-11-28 by simulating the D equations:
   the count walks 0, 1, 2, … 15, then wraps to 0, with
   tick 9 at 1001. The logic in this sheet is verified
   before it is built.)

## In the machine

Drop the rebuilt counter4b in — no host rewiring. Then:

1. The full GO cycle on main, twice back to back. The
   specific watch: the landing on IDLE, where the old
   build ignited. Two clean landings is the pass.
2. Regression, because this part is shared: rerun the
   multiplier exam (13 × 11 = 143) and the divider exam
   (45 ÷ 6 = 7 remainder 3) from the M7 bench sheet. The
   counter's count sequence is unchanged, so both should
   pass exactly as before — but a shared part earns a
   re-proof.
