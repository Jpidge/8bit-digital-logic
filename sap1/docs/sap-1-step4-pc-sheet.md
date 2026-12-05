# SAP-1 Step 4 — Program Counter: the machine learns where it is

**Status: bench-verified before delivery** — the pc below was generated from
your own `ff_d` and your register chooser pattern and run in real Logisim
v5.0.0: a 128-step battery (**128/128**) on a rig with your real MAR —
the full count range 0 → 15 → 0, hold, a count held across two edges,
loads (0x0C, and 0xF5 with the high nibble ignored), load-beats-count,
clockless clear, and the PC → bus → MAR fetch rehearsal at two different
counts — and the bus read `UUUU UUUU` on exactly the steps where nobody was
talking (91 silent steps, all U). Checked against your file as of
`sap1-15ae1fa7.circ`.

## Purpose

Everything so far answers to your fingers: the MAR points where you tell it,
values arrive when you raise a pin. This step builds the module that points
on its own — the **program counter**, a 4-bit counter that holds the address
of the *next instruction*. It does three things:

- **Counts.** One tick with count up: the held address goes up by one. That
  is how the machine walks a program top to bottom.
- **Jumps.** It can be loaded from the bus like any of your registers, so a
  program can send it somewhere else entirely.
- **Announces.** On command it puts its count on the bus, zero-extended —
  which is exactly the value the MAR wants. PC → bus → MAR is the first
  move of every instruction fetch the control unit will ever make.

Under the hood it is your register again — same cells, same chooser — with
one new idea per slice: where your register's hold leg feeds a cell its own
output back, the counter's hold leg feeds it the *next* value: its own
output, flipped if a carry is arriving from below.

## New words, once

- **Count / hold / load** — the counter's three moods, chosen per tick by
  two pins: load up → take the bus; count up → take the next value; both
  down → take your own output back (hold, like your registers).
- **Carry-in** — each bit's private "the bits below you all just rolled
  over" signal. Bit 0's carry-in is the count pin itself; bit 1's is
  *count AND bit 0*; bit 2's is *count AND bit 0 AND bit 1*; and so on.
  A bit flips exactly when its carry-in is up — that is binary counting,
  stated as wiring.

## The box — `pc` (you build this)

Same face conventions as your registers — control pins west, bus east —
and every pin you already know keeps its register offset. The one new pin,
**count**, takes the new slot below clock.

| Pin | Side | Width | Job |
|---|---|---|---|
| bus_in | east in | 8 | the bus; only the low nibble is used (loads) |
| enable | west in | 1 | put the count on the bus (zero-extended) |
| load | west in | 1 | take the low nibble on the next clock tick (jump) |
| clear | west in | 1 | clockless clear, same as your registers |
| clock | west in | 1 | SYS_CLK |
| count | west in | 1 | add one on the next clock tick |
| bus_out | east out | 8 | the count, zero-extended, behind the buffer |

(Instance offsets, matching your register pitch: bus_in (0,0),
bus_out (0,+20), enable (−110,0), load (−110,+20), clear (−110,+40),
clock (−110,+60), count (−110,+80).)

### Inside

Start from a copy of reg_a, like the MAR — the fastest honest route — then
teach it to count:

1. Copy reg_a's internals and cut it to **four** slices, bits **0, 1, 2, 3**
   left → right, exactly as you did for the MAR. The input splitter stays
   verbatim (facing south, fanout 8, same bit attrs); wire only the **four
   western ends** to the slices, bit K's end to slice K, bits 1–3 on their
   staggered lanes, bit 0 dropping straight in. The high-nibble ends stay
   unconnected.
2. The output side stays reg_a's shape with one edit. The combiner stays
   **fanout 8, bitK = 7−K**, the Controlled Buffer and the enable pin stay,
   the probe stays on the combiner trunk. What changes: only **four** Q
   lanes land on the combiner — on the **western four ends** (the ends
   serving bits 0–3), staggered as reg_a's do. The **eastern four ends**
   (bits 4–7) each get a **Ground** component tied straight onto the end
   point. Delete the VAL pin — the counter has no VAL; the probe on the
   trunk is its window. Result: with enable up, the bus reads the count as
   `0000xxxx` — a full byte whose top half is honestly zero.
3. Now the new machinery, per slice. In your register, the chooser's second
   AND (the hold leg) takes the cell's own Q straight from the feedback
   lane. In the counter, insert an **XOR gate** (size 30, facing south)
   into that leg: the AND's input comes from the XOR's output instead of
   from Q. The XOR's two top inputs take **own Q** (right input) and the
   slice's **carry-in** (left input). Everything else about the chooser is
   untouched — the load leg still takes the bus bit through its AND, the OR
   still feeds D, Constant 1 still parks `pre`, clock and clear rails as
   you have them.
4. The carry chain. Add one **AND gate** (size 30, facing south) to slices
   **0, 1 and 2** — the carry-maker. Its inputs: **own Q** (left) and the
   slice's **carry-in** (right); its output is the *next* slice's carry-in.
   Wire it: slice 0's carry-in is the **count pin** (new pin, new rail —
   run it like your load rail). Slice 1's carry-in comes from slice 0's
   carry-maker, slice 2's from slice 1's, slice 3's from slice 2's. Slice 3
   gets **no** carry-maker: its carry-out would be the count rolling past
   1111, and nobody listens to it — that silence *is* the wraparound.
5. **Give each carry its own lane.** Carry-in for slice 1, slice 2 and
   slice 3 run on **three separate horizontal rows**, at three different
   heights, the way your register lanes stagger — never two carries on one
   line, and never a carry sharing a line with anything else. A carry line
   is a signal, not a rail: two carries on one wire would short two stages
   together and feed a carry-maker's output back into its own input. (This
   one is written in ink, not pencil — it cost the verification rig an
   evening; see the bench notes.)

Exam 1 is the per-bit proof that the chain landed right: a counting fault
and a mirrored nibble look different there, and both are caught.

## Hookup in main

New control lines, tunnel-fed like the rest of yours: **load_pc**,
**pc_count**, **pc_en**. Clear is your clear; clock is the same clock net
your registers use (nsysclk in your file).

- PC instance at your register pitch, west of the bus lane, wherever it
  fits your layout. bus_in taps the lane, bus_out joins it through the
  box's own buffer — same manners as reg_a and reg_b.
- load ← load_pc, count ← pc_count, enable ← pc_en, clear ← clear,
  clock ← the clock net.

The MAR is already where the PC's announcement needs to land: exam 4 wires
nothing new, it just conducts the two boxes you have.

## Exams

Same rhythm as always: **value and control standing while the clock is
low, then one tick, then drop the control.** Read the count on the box's
corner tab if you surface the probe (bench notes), or put pc_en up and
read the bus.

1. **Clear and count.** Pulse clear (clockless): count reads 0000. Raise
   count, tick three times, dropping count after the third: *Pass: the
   count steps 0001, 0010, 0011.* Tick once more with count **down**:
   *Pass: still 0011 — hold means hold.*
2. **Full range and wraparound.** Keep counting, one tick at a time:
   *Pass: the count walks every value to 1111, and one more tick lands on
   0000.* The counter has no top; it wraps, which is what a 4-bit address
   space wants.
3. **Onto the bus.** Everything else silent, pc_en up: *Pass: the bus
   reads `0000 0011` — or whatever the count is showing, zero-extended,
   top nibble honestly zero thanks to the four Ground ties.* pc_en down:
   *Pass: the bus floats, `UUUU UUUU`.*
4. **Fetch rehearsal.** Get the count to 0101 (count up from clear, or
   load it — exam 5 shows how). pc_en up, load_mar up, one tick, drop
   both: *Pass: the MAR's addr reads 0101.* That is the control unit's
   first microstep, done by hand: the PC announced, the MAR listened, the
   RAM is now pointing at cell 5.
5. **Jump rehearsal.** Entry drives 0x0C, entry_en up, load_pc up, one
   tick, drop both: *Pass: the count reads 1100 — it took the bus value,
   not the next value.* Raise count, one tick: *Pass: 1101 — counting
   resumes from the jumped-to address.*

## Bench notes

- **Count is per-tick, and it means it.** Hold count up across two clock
  edges and the counter counts twice — there is no "count once" latch in
  the box. The control unit will pulse pc_count for exactly one step of
  its ring; by hand, the discipline is the same one your loads taught
  you: control standing, one tick, drop it.
- **Load beats count, by construction.** Raise both together and the box
  loads. No priority logic was added: the chooser's second leg is strangled
  by the NOT LOAD factor whenever load is up, so the count path physically
  cannot leak into D during a load. Exam 5's cousin — entry 0x07 with
  load *and* count up — was in the verification battery: the count read
  0111, the loaded value, not 0110.
- **The byte on the bus is `0000xxxx` because the MAR reads nibbles.** The
  PC's announcement and the MAR's appetite are the same shape the fetch
  will use every instruction: full byte on the road, low nibble taken,
  top half zero and ignored.
- **The corner tab.** The probe you kept on the combiner trunk in step 2
  of the build is the counter's readout: surface it through Edit Circuit
  Appearance → dynamic components (radix: unsigned decimal) and the box
  wears its count in main. Exams 1, 2 and 5 become reading exercises.
- **Carries are signals, not rails** (from step 5, repeated because it
  bites): the verification rig's first counter shorted carry_1 and
  carry_2 onto one line, and bits 1–3 read E from the first count past 1
  while bit 0 — whose carry-in is the count pin itself — counted happily
  and every load passed. If your count ever reads E in the high bits
  while bit 0 behaves, look for two carries sharing a wire before you
  suspect a cell.
