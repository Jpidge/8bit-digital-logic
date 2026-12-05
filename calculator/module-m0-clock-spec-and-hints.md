# Module M0: The Clock — spec and hints (no diagrams, no solution)

Prepared 2026-11-15, for John. This is the spec-only version of the choice
Rowan offered in chat on 2026-11-15: add a full Module M0 to the blueprint,
or give John the spec and hints and let him design it first, then check his
build the way FA0 was checked. Nothing in this sheet draws the circuit —
the design stays his.

## The gap it closes

Every module in the calculator blueprint takes a CLK line as given. The
control unit (M7) consumes ticks; nothing on the page makes them. M0 is the
module that makes them: one output, CLK, feeding M7 (and through it the
M3/M4 cycle counters).

Source: the pinned spec, `/home/hatch/workspace/8-bit-calculator/SPEC.md`
(v1, 2026-11-14), §3 and §10.

## The contract — what M0 must deliver

- **One output:** CLK, a square wave toggling 0 → 1 → 0, repeatedly.
- **One job:** each rising edge is one tick for M7.
  - ADD or SUB: 1 clock in the adder, then DONE.
  - MUL: the M3 cycle runs 8 times (internal counter 0→8), then DONE.
  - DIV: if B=0, ERR and DONE with no run; otherwise the M4 cycle runs
    8 times, then DONE.
- **Slow enough to watch:** the 8-cycle multiply/divide runs must be
  followable by eye, not a blur. A speed control (or a way to slow the
  tick down) is part of the job, not a luxury.
- **Single-step:** one press = exactly one tick, so a multiply can be
  walked through its eight cycles one at a time and watched.
- **Clean edges:** the tick must be a definite 0 or 1 when M7 samples it —
  no half-levels, no double-ticks from a wobbly edge.

## Hints — three routes, already in his hands

These are the three routes Rowan outlined in chat on 2026-11-15, restated
without wiring them:

1. **The logic-native way — a ring oscillator.** An odd number of NOT gates
   wired in a circle, output feeding back to input. It can never settle:
   each inverter flips what it sees and the flip chases its own tail.
   The propagation delay — the "elements latency" his phone app confesses —
   becomes the period. Ask first: why must the count be odd? What does an
   even ring do instead?
2. **The divider chain.** Feed a fast clock into a T flip-flop and it ticks
   at half speed; chain another, quarter speed. Each flip-flop is a ÷2.
   Counting and dividing are the same circuit read from opposite ends —
   this is also how the M3/M4 cycle counter thinks.
3. **The practical way — the 555 astable.** A resistor-capacitor pair
   charging and discharging against two thresholds, output snapping high
   and low. That is Ben Eater's Kit 1 clock module, and it adds the two
   things a calculator actually wants: a speed knob, and a clean
   single-step button. (Kit 1 is the lost kit he plans to rebuy; the
   Logisim version of M0 is the same idea in simulation, not the purchase.)

Further reading he already owns: Malvino & Brown, *Digital Computer
Electronics*, Ch. 8 — registers and counters, ring counters included.
That chapter is the clock question answered in the wild.

## How to build it in Logisim (his stated plan)

He plans to finish the calculator in Logisim Evolution on Windows, and his
verified adder already lives there as
`~/workspace/your_files/JP-8-Bit-Full-Adder.circ` (FA0 as a true
subcircuit, cascaded eight times; all 131,072 A/B/Sub combinations
verified, zero mismatches; 25 + 17 = 42).

M0 belongs in that same file, the same way: build it as its own circuit,
test it standalone, then wire its CLK output into M7. Do not wire it into
the main circuit until it passes its own tests below.

## Tests — M0 passes when all of these hold

1. **It toggles on its own:** CLK goes 0 → 1 → 0 → 1 … with no input
   being poked. A clock that needs pushing is not a clock.
2. **Period is stable:** the time between rising edges stays the same
   from tick to tick (measure it over at least 10 ticks).
3. **Duty is roughly even:** high about as long as low — not a spike.
4. **Single-step is exact:** in step mode, one press advances M7's cycle
   counter by exactly one, never zero, never two.
5. **Eight and done:** driven by M0, MUL runs exactly 8 M3 cycles and
   DIV exactly 8 M4 cycles, then M7 reaches DONE — and 13 × 11 still
   comes out 143, 45 ÷ 6 still 7 r 3.
6. **ADD/SUB still take one tick:** 25 + 17 = 42 and 42 − 17 = 25, each
   in a single clock, as the pinned spec requires.

## What this sheet deliberately does not contain

No gate diagram, no component values, no wiring list, no pin layout.
If John wants the full Module M0 with diagrams added to the blueprint
instead, that is the other half of the choice — say so and Rowan builds it.
If he builds from this sheet, Rowan checks the build the way FA0 was
checked: against the tests above, cell by cell.
