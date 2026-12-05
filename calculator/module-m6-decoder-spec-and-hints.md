# Module M6 (display, part 2): The BCD-to-7-Segment Decoder — spec and hints (no diagrams, no solution)

Prepared 2026-11-18, for John. Same format as the M0 clock sheet: the spec
and the hints, no circuit drawn — the design stays his.

## Where this sits

The converter is done. On 2026-11-18 John verified it end to end: 42
(00101010) loaded, exactly eight shifts, the add-3 correction caught in the
act (ones nibble 0101 after shift 5, then 0000 with T1 lit after shift 6),
final reading H=0, T=4, O=2. The machine now *knows* the decimal digits.

But it still speaks them in lamps: each nibble is four lamps, twelve lamps
for three digits. The decoder is the last translation — one nibble in, one
decimal digit out, drawn in light. It is the only genuinely new idea left
in M6, and it is pure gates: no clock, no latch, no register. The same
"build one chip, stamp it three times" pattern as D_latch and add3.

Source: the pinned spec, `~/workspace/8-bit-calculator-build/files/SPEC.md`
(v1, 2026-11-14), §9 — the decoder truth table below is pinned there.

## The contract — what one decoder must deliver

- **Four inputs:** one BCD nibble, by weight — 8, 4, 2, 1. The digit is
  always 0–9; the patterns 1010–1111 never arrive from the converter.
- **Seven outputs:** the segment lines a, b, c, d, e, f, g. 1 = lit.
  The segments sit on the digit like this: **a** across the top,
  **f** upper-left, **b** upper-right, **g** across the middle,
  **e** lower-left, **c** lower-right, **d** across the bottom.
- **One job:** for the digit on its inputs, light exactly the segments
  that draw that digit, and no others. Combinational — the outputs settle
  as soon as the inputs do, and hold while the dabble register holds.
- **Build once, stamp three times:** one decoder circuit, packaged as a
  chip, placed once per digit — hundreds, tens, ones — fed from the H/T/O
  pins already labeled by digit and weight. (The full blueprint has five
  digits for 16-bit results; this machine needs three for 0–255. Same
  chip stamps twice more later.)

## The truth table (PINNED, SPEC §9; segments a,b,c,d,e,f,g; 1 = lit)

| Digit | a | b | c | d | e | f | g |
|-------|---|---|---|---|---|---|---|
| 0 | 1 | 1 | 1 | 1 | 1 | 1 | 0 |
| 1 | 0 | 1 | 1 | 0 | 0 | 0 | 0 |
| 2 | 1 | 1 | 0 | 1 | 1 | 0 | 1 |
| 3 | 1 | 1 | 1 | 1 | 0 | 0 | 1 |
| 4 | 0 | 1 | 1 | 0 | 0 | 1 | 1 |
| 5 | 1 | 0 | 1 | 1 | 0 | 1 | 1 |
| 6 | 1 | 0 | 1 | 1 | 1 | 1 | 1 |
| 7 | 1 | 1 | 1 | 0 | 0 | 0 | 0 |
| 8 | 1 | 1 | 1 | 1 | 1 | 1 | 1 |
| 9 | 1 | 1 | 1 | 1 | 0 | 1 | 1 |

## Hints — how to read the table as seven small problems

1. **One column at a time.** Each segment is its own little truth table
   over the same four input bits. Seven small problems, not one big one.
   Solve a segment, move on — the segments never talk to each other.
2. **Read the easy columns first.** Segment **a** is lit for every digit
   except 1 and 4 — so it is dark only when the digit is 1 or 4. Segment
   **c** is dark for exactly one digit, 2. Segment **e** is lit for only
   four digits: 0, 2, 6, 8. Read the other four columns the same way,
   straight off the table: which digits light it, which leave it dark.
3. **The six rows that never happen are free.** Inputs 1010–1111 never
   arrive from the converter, so for each segment those rows can count
   as lit *or* dark — whichever makes that segment's pattern simpler.
   That freedom is the whole simplification trick: a segment whose lit
   digits almost form a clean pattern can usually be finished by letting
   a never-happening row fill the gap. (This is the "don't care" idea;
   the name is new, the move is just noticing which rows nobody will
   ever test.)
4. **No new parts.** AND, OR, NOT — the same gates as the ge5 detector,
   which was also just a truth table turned into gates. If a segment's
   pattern looks like it needs something fancier, re-read the column;
   the table is the whole specification and it is all AND/OR/NOT-shaped.
5. **Prove one digit before stamping three.** Build the decoder as its
   own circuit, feed it 0–9 by hand, watch all ten digits light. Only
   then place three instances and wire H/T/O into them, weights to
   matching weights — the same discipline as the add3 stamping, where
   the weight that matters is the weight *inside the digit*.

## How to build it in Logisim (his stated plan)

He plans to finish the calculator in Logisim Evolution on Windows. The
decoder belongs there the same way add3 does: its own circuit, four input
pins (8/4/2/1), seven output pins (a–g), tested standalone, then stamped
three times into main. The seven lines from each instance feed a
seven-segment display component — that component is the lamp, not the
decoder; the decoder is the gates in front of it.

## Tests — the decoder passes when all of these hold

1. **All ten digits, standalone:** fed 0–9 by hand, the display shows
   0, 1, 2, 3, 4, 5, 6, 7, 8, 9 — each segment right, none extra.
2. **Wired to the converter:** 42 converts and reads **0, 4, 2**. (The
   hundreds digit will faithfully show "0" for two-digit numbers — real
   calculators blank leading zeros with a little extra logic. Polish,
   not necessity; park it the way the −1-as-255 question is parked.)
3. **The victory lap:** 255 converts and reads **2, 5, 5** — the only
   value that lights the hundreds digit, and it makes all three add-3
   cells earn their keep in a single run.
4. **Spot checks across the range:** 0 → 0, 0, 0; 9 → 0, 0, 9;
   10 → 0, 1, 0; 99 → 0, 9, 9; 100 → 1, 0, 0.
5. **Still combinational:** with the dabble register holding, the
   digits sit still — no clock tick changes them, because the decoder
   has no clock to listen to.

## What this sheet deliberately does not contain

No gate diagram, no minimized equations per segment, no wiring list, no
pin layout. If John wants the full decoder with diagrams added to the
blueprint instead, that is the other half of the choice — say so and
Rowan builds it. If he builds from this sheet, Rowan checks the build
the way the add3 cell was checked: against the ten rows above, segment
by segment.
