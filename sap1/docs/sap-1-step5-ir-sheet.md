# SAP-1 Step 5 — Instruction Register: one byte, two destinations

**Status: bench-verified before delivery** — the ir below was generated
from your own `ff_d` and your register chooser pattern and run in real
Logisim v5.0.0: a 30-step standalone battery (**30/30**) — loads 0x3A,
0xC5, 0xFF, 0x0F and 0x00 with the opcode pin and the zero-extended
operand checked on every byte, hold across bus changes, the opcode
holding its value with enable down, clockless clear — a probe-net check
(**11/11**) proving the corner-tab net carries the whole stored byte,
and a 22-step system rig (**22/22**) on your real MAR and the library
RAM proving exam 3 end to end: 0x2A stored in cell 14, the IR loaded
with 0x1E, its operand moving the MAR from 0011 to 1110, and 0x2A read
back onto the bus. The bus read `UUUU UUUU` on exactly the steps where
nobody was talking (2 silent steps standalone, 10 in the rig — all U).
Checked against your file as of `sap1-41f6c04d.circ`.

## Purpose

The program counter points at an instruction; the MAR fetches it; the
RAM hands it over. Somebody has to *hold* it while the machine works
out what it says — that is the **instruction register**. It does two
things with one stored byte:

- **Tells the control unit what to do.** The top half of the byte is
  the opcode — the instruction itself. That half leaves on a private
  pin, straight to the control unit (step 6), always on, never waiting
  for the bus.
- **Tells the machine where to do it.** The bottom half is the
  operand — usually an address. That half goes back on the bus when
  asked, so the MAR can take it and point at the data.

One byte in, two destinations out, and the two halves have different
audiences: the opcode talks only to the control unit, the operand only
to the bus. The stored byte never goes back onto the bus whole — there
is no road out for it. That split is the whole point of the module: the
IR holds the instruction steady for the whole instruction while the bus
does other work underneath it.

## New words, once

- **Opcode** — the top four bits of the instruction byte (bits 4–7).
  The instruction itself: what to do. It leaves the box on its own pin
  and never touches the bus.
- **Operand** — the bottom four bits (bits 0–3). Usually an address:
  where to do it. It leaves the box on bus_out, zero-extended to a
  full byte.
- **Zero-extended** — padded with zeros on top: the 4-bit operand
  `1100` travels as the 8-bit byte `0000 1100`. Same idea as the PC's
  bus_out, same reason: the bus is 8 wide, and the MAR only reads the
  low nibble anyway.

## The box — `ir` (you build this)

Same face conventions as your registers — control pins west, bus east —
and deliberately reg_a's face with one substitution: **opcode** sits
exactly where **VAL** sat on reg_a, at (0,+40). VAL showed the whole
stored value to a friend; opcode shows the top half of it to the
control unit. Same slot, same always-on manners.

| Pin | Side | Width | Job |
|---|---|---|---|
| bus_in | east in | 8 | the bus; the whole byte is stored |
| enable | west in | 1 | put the operand on the bus (zero-extended) |
| load | west in | 1 | take the bus byte on the next clock tick |
| clear | west in | 1 | clockless clear, same as your registers |
| clock | west in | 1 | SYS_CLK |
| bus_out | east out | 8 | the operand, zero-extended, behind the buffer |
| opcode | east out | 4 | the high nibble, always on, no buffer |

(Instance offsets, matching your register pitch: bus_in (0,0),
bus_out (0,+20), opcode (0,+40), enable (−110,0), load (−110,+20),
clear (−110,+40), clock (−110,+60).)

### Inside

Start from a copy of reg_a — the fastest honest route. The storage is
reg_a untouched; everything new happens on the output side, where one
combiner becomes three stacked combiners, one per audience.

1. Copy reg_a whole: **eight** slices, bits **0–7** left → right. The
   input splitter stays verbatim (facing south, fanout 8, same bit
   attrs) with **all eight ends wired** — this register stores the
   whole byte, unlike the MAR, which kept only four. The chooser, the
   Constant 1 on `pre`, the clock and clear rails: untouched.
2. The top combiner is the **bus_out combiner** — reg_a's combiner
   (fanout 8, bitK = 7−K, facing north) with the PC's edit. Land only
   the **four low slices' Q lanes** (bits 0–3) on it, on the **western
   four ends**, staggered as reg_a's are. The **eastern four ends**
   (bits 4–7) each get a **Ground** component tied straight onto the
   end point. The Controlled Buffer and the enable pin stay exactly as
   reg_a's. Result: with enable up, the bus reads the operand as
   `0000xxxx` — a full byte whose top half is honestly zero.
3. Below it, a second combiner: the **probe combiner** (fanout 8,
   same bit attrs, bitK = 7−K, facing north). **All eight** Q lanes
   land on this one — it is the full byte, reg_a's VAL trunk rebuilt
   as its own combiner. The four low lanes get here by *continuing*:
   each one lands on its bus_out end as before, then runs straight
   down the same column to its probe end below — the shared endpoint
   on the bus_out end is the connection, the lane does not stop there.
   The four high lanes branch off their downward run at staggered
   rows, one lane per row, and drop onto their probe ends. Put the
   **Probe** on this combiner's trunk, as reg_a's probe sat on its
   trunk. This is the tab the box wears: the whole instruction byte.
4. Below that, the third combiner: the **opcode combiner** (fanout
   **4**, facing north, the MAR's bit attrs, **bitK = 3−K**). The
   **four high slices' Q lanes** continue down from their probe taps,
   again at staggered rows, and land on its four ends — slice 4 on the
   western end, slice 7 on the eastern, so the trunk reads stored
   bit 7 as its bit 3 and stored bit 4 as its bit 0. Its trunk runs
   straight to the **opcode** pin: no buffer, no enable, nothing
   between the stored byte's top half and the pin.
5. New pin **opcode**: a 4-bit output pin on the east face at (0,+40),
   where VAL sat. The trunk from the opcode combiner runs straight
   to it.

The lane discipline is the same one your registers and the PC taught:
one lane per end, staggered rows, and a lane that serves two combiners
passes *through* the upper end point on its way down — it never ends
on the wrong combiner, and two lanes never share a row segment.

## Hookup in main

New control lines, tunnel-fed like the rest of yours: **load_ir**,
**ir_en**. Clear is your clear; clock is the same clock net your
registers use (nsysclk in your file). The opcode pin needs no control
line — it is always talking to whoever listens.

- IR instance west of the bus lane, wherever it fits your layout.
  bus_in taps the lane, bus_out joins it through the box's own
  buffer — same manners as reg_a and reg_b.
- load ← load_ir, enable ← ir_en, clear ← clear, clock ← the clock
  net.
- opcode is a free pin for now: it feeds the control unit in step 6,
  so give it a little room on the east face. Nothing reads it yet —
  for the exams, you are its reader.

## Exams

Same rhythm as always: **value and control standing while the clock is
low, then one tick, then drop the control.** Read the opcode on its
pin, the operand on the bus with ir_en up.

1. **Load and split.** Entry drives 0x3A, entry_en up, load_ir up, one
   tick, drop both: *Pass: opcode reads 0011, and with ir_en up the
   bus reads `0000 1010` — the byte split where it should.* Repeat the
   proof with 0xC5: *Pass: opcode 1100, bus `0000 0101`.* With 0xFF:
   *Pass: opcode 1111, bus `0000 1111`.* And with 0x0F: *Pass: opcode
   0000, bus `0000 1111` — the two nibbles proven independent, neither
   one leaking into the other's audience.*
2. **Hold.** Change what the entry is driving, tick the clock with
   load down: *Pass: opcode and the stored byte unchanged.* The
   register keeps what it has until you tell it otherwise.
3. **Operand addressing rehearsal.** First store a known byte by hand,
   by the step-3 choreography: MAR ← 1110, entry drives 0x2A, ram_we
   up for one write tick — cell 14 now holds 0x2A. Then load the IR
   with 0x1E from the entry (that byte is LDA 14, once step 6 exists
   to read it): *Pass: opcode reads 0001.* Raise ir_en and load_mar,
   one tick, drop both: *Pass: the MAR's addr reads 1110 — the operand
   half of the instruction just addressed the memory.* Drop ir_en,
   raise ram_en: *Pass: the bus reads `0010 1010` — 0x2A, the byte
   from cell 14.* The IR pointed, the RAM answered.
4. **Opcode is not a bus talker.** Load 0xC5 and leave it stored. Drop
   ir_en, and every other enable with it: *Pass: the bus floats,
   `UUUU UUUU`, while the opcode pin still shows 1100.* The opcode
   does not go through the buffer, so silence on the bus is not
   silence on the pin.
5. **Clear.** Pulse clear (no clock): *Pass: opcode reads 0000, and
   with ir_en up the bus reads `0000 0000`.* Clockless, immediate,
   like every register you have.

## Bench notes

- **Opcode is always on.** It has no buffer and no enable — it is a
  wire from the stored byte to the control unit's future front door.
  Only bus_out goes through the buffer, so only bus_out can be
  silenced. If you ever see the opcode change when you drop ir_en,
  something is wired wrong: the opcode combiner's trunk should run
  straight to the pin, touching nothing else.
- **The corner tab shows the whole byte.** The probe has its own
  full-byte combiner — the middle one of the three — so the tab reads
  the instruction itself (58 for a stored 0x3A), not just the operand.
  Surface it through Edit Circuit Appearance → dynamic components
  (radix: unsigned decimal), same as the other modules. Read the
  opcode off its pin and the operand off the bus; the tab is the
  whole story at a glance.
- **Grounds are the zero-extension.** The four Ground components on
  the bus_out combiner's eastern ends are what make the operand's top
  half honestly zero — the same trick as the PC's bus_out. If a stored
  byte ever shows its opcode half on the bus, a Ground is missing or
  a high Q lane landed on the bus_out combiner instead of running past
  it to the probe and opcode combiners.
- **The byte never goes back whole.** Only the operand has a road
  out, and only through the buffer. If a later step ever seems to need
  the full instruction on the bus, the honest route is the one the
  fetch used: it came *from* the RAM via the bus, and the RAM still
  has it.
- **Load discipline, same as always.** Value and load standing while
  the clock is low, one tick, drop load. A load that chases the bus —
  raising load while the entry is still changing — is the same chase
  the ALU sheet warned about; the exam steps are written so you never
  have to hurry.
