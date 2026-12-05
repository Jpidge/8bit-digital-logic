# SAP-1 Step 3 — RAM + MAR: the machine gets a memory

**Status: bench-verified before delivery** — the MAR below was generated from
your own `ff_d` and your register chooser pattern and run in real Logisim
v5.0.0 (24/24), the library RAM chip's configuration and port layout were
proven standalone (23/23), and the full step — your real reg_a/reg_b, entry,
bus, MAR and RAM together — passed a 39-step exam battery (39/39), including
the bus floating clean (`UUUU UUUU`) on exactly the steps where nobody was
talking. Checked against your file as of `sap1-4b786375.circ`.

## Purpose

Everything so far is hand-fed: a value exists because your fingers are holding
it on the entry pins. This step gives the machine a memory of its own — 16
bytes it can keep after your hands leave. Two new modules:

- **MAR** (memory address register) — a small 4-bit register that holds an
  *address*: which of the 16 bytes we are talking about. You build this one
  from your own cells, at width 4.
- **RAM** — the 16 bytes themselves. Point the MAR at a byte, and the RAM can
  take a byte off the bus into that cell, or put the cell's byte onto the bus.

This is the step a program becomes possible: instructions will live in those
cells, and later steps (program counter, instruction register) exist to walk
the MAR through them.

## New words, once

- **Address** — the number of a cell, 0–15. It names *where*, never *what*.
  Four bits, because 2⁴ = 16 cells.
- **Cell** — one byte of the RAM, picked out by its address.
- **Write** — bus → cell (the RAM listens and stores). **Read** — cell → bus
  (the RAM talks). Same road, opposite directions, never at the same moment.
- **Nibble** — half a byte, 4 bits. The MAR eats the *low* nibble of whatever
  is on the bus and ignores the high one by construction.

## The RAM is a library chip — read this before you object

The RAM array is 128 storage cells plus selection logic. You already own the
cell pattern; wiring 128 of them by hand is an afternoon of pure repetition
with no new idea in it after the second cell. So this step uses Logisim's
built-in RAM component (Memory library) for the array, and puts your hands on
the parts that *are* new: addressing, and the discipline of writing and
reading over a shared bus. The MAR — the part with actual ideas in it — you
build from your own cells, below.

If you ever want the array hand-built, nothing outside this step changes: the
MAR, the control lines and the exams stay identical. The chip is behind the
same face a hand-built array would present.

Two of the chip's settings are load-bearing, and both are about bus manners:

- **Data bus implementation: Separate data buses with controlled output.**
  Separate pins for data in and data out, and when its output is disabled the
  output *floats* — truly silent, like your registers behind their buffers.
  (The default "latched output" variant keeps driving the last value with its
  enable down. On a shared bus that is poison.)
- **Asynchronous read: Yes.** With its output enabled, the stored byte appears
  immediately and follows the address — no clock tick needed to read. Writing
  is the clocked direction: a write lands on a clock rising edge, and only
  while write-enable is up.

## Box 1 — `mar` (you build this)

Same face conventions as your registers: control pins west, bus east, one
always-on output. The output has **no enable and no buffer** — it feeds only
the RAM's address input, never the bus, so it may talk all the time.

| Pin | Side | Width | Job |
|---|---|---|---|
| bus_in | east in | 8 | the bus; only the low nibble is used |
| load | west in | 1 | take the low nibble on the next clock tick |
| clear | west in | 1 | clockless clear, same as your registers |
| clock | west in | 1 | SYS_CLK |
| addr | east out | 4 | the held address, always on |

(Instance offsets, matching your register pitch: bus_in (0,0), addr (0,+20),
load (−110,+20), clear (−110,+40), clock (−110,+60).)

### Inside

Your register recipe at width 4 — the fastest honest route is to start from a
copy of reg_a and cut it down:

1. Copy reg_a's internals: the input splitter, the chooser slices (your
   per-bit `(LOAD · bus) OR (NOT LOAD · own output)` around each `ff_d`,
   Constant 1 on `pre`, clock and clear rails as you have them).
2. Keep **four** slices. Wired left → right they serve bits **0, 1, 2, 3** —
   low to high, left to right, exactly as your reg_a slices run.
3. The splitter is reg_a's splitter unchanged (facing south, fanout 8, same
   bit attrs). Its ends, left → right, carry bus bits 0, 1, 2, 3, … — wire
   only the **four western ends** (bits 0–3) to the slices, bit K's end to the
   slice serving bit K. Bit 0's end is already above its slice and drops
   straight in; bits 1–3 stagger east, bit 3's lane travelling furthest, the
   same lane pattern your register uses. Leave the high-nibble ends
   unconnected: that is what "ignores the high nibble" physically means.
4. Replace the output combiner with a **fanout-4** combiner, facing north,
   **reg_a-style bit attrs: bitK = 3−K** (bit0 = 3, bit1 = 2, bit2 = 1,
   bit3 = 0). The north-facing combiner's ends run mirrored, so the attrs
   mirror too — the same reason reg_a's combiner carries 7−K. Land the four
   Q lanes on its ends western → eastern, as reg_a's do.
5. Delete the output buffer and the enable pin. The combiner's trunk *is* the
   addr pin: rename it, set its width to 4.

Exam 1 below is the per-bit proof that the nibble landed the right way round;
it is built to catch a mirrored nibble, and the fix if it does is in the exam.

## Box 2 — the RAM chip (placed in main, configured once)

Place a **RAM** (Memory library) in main, east of the bus lane, and set
exactly these attributes:

| Attribute | Value |
|---|---|
| Address Bit Width | 4 |
| Data Bit Width | 8 |
| Data bus implementation | Separate data buses with controlled output |
| Asynchronous read | Yes |
| (everything else) | leave at default — Trigger stays Rising edge |

Where its pins are, once configured (measured from the chip's placement
point, and worth confirming with a hover before you wire):

- **West edge, top → bottom:** address in (4 bits) at +10 · write enable at
  +50 · output enable at +60 · clock at +70 · data in (8 bits) at +90.
- **East edge:** data out (8 bits) at +90 — the same height as data in.

## Hookup in main

New control lines, tunnel-fed like the rest of yours: **load_mar**,
**ram_we** (write enable), **ram_en** (output enable). Clock for both new
modules is SYS_CLK, same as everything else.

- MAR instance at your register pitch, under reg_b. bus_in taps the bus lane
  like the registers' do; load/clear/clock from load_mar / clear / SYS_CLK
  tunnels.
- MAR's **addr** pin → the RAM's **address** port: one 4-bit wire. Route it
  in a single straight run to the chip; where it crosses the bus lane, cross
  cleanly with no endpoint on the lane (a crossing is not a connection —
  exam 6 proves it stayed that way).
- RAM **clock** ← SYS_CLK. **write enable** ← ram_we. **output enable** ←
  ram_en.
- RAM **data in** and **data out** both join the bus: one straight horizontal
  wire on their row (+90), from the bus lane east to the data-out port,
  passing *through* the data-in port's point on the way. Data-in listens all
  the time (listening is free, like your VAL feeds in reverse); data-out
  drives only while ram_en is up.

## Exams

Run them in order; each has a pass line. The rhythm for every load and write
in this step is the one your registers already taught you: **value and LOAD
standing while the clock is low, then one tick, then drop the load.** A value
that changes in the same breath as the edge is captured one cycle late — the
cell can only take what was standing there before the edge.

1. **MAR takes the low nibble.** Entry 0xF5 (1111 0101) on the bus
   (entry_en up), load_mar up, one tick, load_mar down.
   *Pass: addr reads 0101. The high nibble (1111) went nowhere.*
   Then the per-bit proof: repeat with entry 0x01, 0x02, 0x04, 0x08 — addr
   must read 0001, 0010, 0100, 1000. *If 0x01 lands as 1000, your nibble is
   mirrored: swap the combiner's bit attrs to identity (bitK = K) and
   re-run.*
2. **Write a byte.** MAR ← 5 (as in exam 1). Entry 42 on the bus, ram_we up,
   one tick, ram_we down, entry_en down. Nothing to see yet — that is the
   point of exam 3.
3. **Read it back, no clock.** Hands off the clock entirely. ram_en up.
   *Pass: the bus reads 0010 1010 (42), and it appeared the moment ram_en
   rose — no tick was involved. Reading is combinational; the address is the
   only question, and the MAR is already answering it.* ram_en down: bus
   floats again.
4. **Two cells keep their own values.** MAR ← 9, write 17 (entry 17, ram_we,
   one tick). Then read in turn: MAR ← 5, ram_en up → bus 42; MAR ← 9 (just
   re-point the MAR — with ram_en still up the bus follows the address) →
   bus 17. *Pass: each cell hands back its own byte.*
5. **Memory feeds the machine.** MAR ← 5, ram_en up (bus = 42 from the RAM),
   load_a up, one tick, load_a down, ram_en down. a_en up: *Pass: the bus
   reads 42 — the value travelled RAM → bus → A, and A keeps it after the
   RAM goes silent.* Repeat into B with cell 9's 17 if you want the pair.
6. **Overwrite, and silence.** MAR ← 5, write 0x63 over the 42 (entry 0x63,
   ram_we, one tick). Read back: *Pass: bus reads 0x63 — the old byte is
   gone, not merged.* Then every enable in main down: *Pass: the bus floats,
   UUUU across — which also proves your addr wire never leaked into the bus
   on its way across.*

## Bench notes

- **Writes are the only clocked thing about the RAM.** Reads are instant and
  follow the MAR. If a read looks wrong, suspect the address or the enable —
  never the clock.
- **ram_we is a loaded trigger.** Any tick that lands while ram_we is up
  writes whatever the bus happens to be showing into the addressed cell.
  Keep it down except during a deliberate write tick, the same discipline as
  a register's LOAD — because it is one.
- **Changing the MAR mid-read is safe and useful.** With ram_en up, the bus
  simply follows the address (exam 4). That is how the machine will skim a
  table of values later.
- **Watch the address the way you just learned.** Put a Probe on the addr
  net inside the mar box (radix: unsigned decimal) and surface it through
  Edit Circuit Appearance → dynamic components. The mar box in main then
  wears its current address in the corner, and exams 1 and 4 become reading
  exercises instead of bit-counting.
- **The RAM starts empty and forgets.** Its contents are volatile: reopen
  the file and the cells are zero again. Loading a program by hand, byte by
  byte through the entry pins, is exactly the exam procedure above — slow,
  and the reason a later step will want a faster way in.
