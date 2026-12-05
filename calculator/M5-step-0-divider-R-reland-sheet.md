# M5 Step 0 — Divider R-Column Re-Land

**Status:** the one dormant fault left in the machine, open since
2026-11-23. M5 is the first module that reads the remainder, so this
lands before result_bench. The full pin map below was traced from the
.circ file (Audit #6, re-verified in Audit #7 against
`calculator_circruit-3364f04d.circ`). Same format as the other
sheets — mechanism, the map, the fix, the exams. You build it; the
sheet keeps the map.

## The mechanism, in one breath

Inside the divider, div_shift holds the {R, Q} pair — R is the top
byte (the remainder taking shape), Q the bottom byte (the quotient).
The divider's R output pins are supposed to carry R bit-for-bit. They
don't: **every wire from div_shift lands one pin too low**, so the
pin column reads the {R, Q} bus shifted by one place. The divider's
arithmetic is *not* wrong — the internal adder reads (A0 ← Q7,
A_i ← R_{i−1}) are the shift itself, by design, and are correct.
Only the output pin landings are off. Do not touch the adder reads.

## The map — what each R pin actually carries today

| Divider pin | Actually carries | Should carry |
|---|---|---|
| R0 | div_shift.**Q7** (top quotient bit) | div_shift.R0 |
| R1 | div_shift.R0 | div_shift.R1 |
| R2 | div_shift.R1 | div_shift.R2 |
| R3 | div_shift.R2 | div_shift.R3 |
| R4 | div_shift.R3 | div_shift.R4 |
| R5 | div_shift.R4 | div_shift.R5 |
| R6 | div_shift.R5 | div_shift.R6 |
| *(no R7 pin)* | — | div_shift.R7 |

And the two loose ends:

- **div_shift.R6** is driven onto a wire that reaches **no pin**.
- **div_shift.R7** is on **no wire at all**. Its port point is
  div_shift's own origin corner inside the divider, (860, 320) —
  the spot the deleted tap pin used to sit on.

This stayed invisible because nothing in main read the remainder —
the R pins end at LEDs, and 45÷6's remainder (3) has its bits in
R0–R1, which read only one place off in a way a casual look misses.

## The fix — inside the divider circuit

1. **Add an output pin labeled R7** at the head of the R pin column.
2. **Take the wire off pin R0.** It comes from div_shift.Q7, which
   already has its own Q pin — this landing is a stray tap, and it
   comes off entirely.
3. **Shift every remaining wire up one pin:** the wire from
   div_shift.R0 (currently on pin R1) lands on pin R0; R1's wire →
   pin R1's place — in short, every div_shift.R_k wire moves to the
   pin with its own name, k = 0…5.
4. **Land div_shift.R6's wire** (the one reaching no pin) on pin R6.
5. **Run a new wire** from div_shift.R7's port point (860, 320) to
   pin R7.
6. **In Edit Appearance**, place R7's port one step above R6's port
   at the top of the east column — the divider box's anchor corner.
   In main that point is (880, 930), where the R7 LED's wire already
   ends. The LED connects the moment the port exists.

## Proof — in main, after the re-land

- **45 ÷ 6:** DIV_DONE rises, Q LEDs read 00000111, R LEDs read
  **00000011** — and the R7 LED is now a real LED: dark for this
  remainder, but wired.
- **255 ÷ 100:** Q = 00000010 (2), R = **00110111** (55). Proves
  the middle of the column. (An earlier draft of this sheet said
  R = 155 here — that was an arithmetic slip, 255 − 2×100 = 55;
  corrected 2026-11-25 after the file audit.)
- **155 ÷ 200:** Q = 00000000, R = **10011011** (155) — the R7
  exam. A remainder of 128+ only happens when the dividend is
  smaller than the divisor (quotient 0, remainder = the dividend
  itself), so this is the shape of test that lights the top pin.

## Trap

The one wrong move available here is "fixing" the shift where it
isn't broken: the adder's A-side reads inside the divider are offset
*on purpose* (that offset IS the left shift of the {R, Q} pair).
The fault lives only in the last inch — the output pin column.
Re-land the pins, leave the arithmetic alone.
