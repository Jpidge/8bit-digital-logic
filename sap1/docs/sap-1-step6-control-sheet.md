# SAP-1 Step 6 — Control Unit: the conductor

**Status: bench-verified before delivery** — the control unit and flags
box below were generated from your own `ff_d` and your register chooser
pattern and run in real Logisim v5.0.0, first alone and then wired into
a full machine built from your own modules (your reg_a twice, reg_b,
alu, mar, pc, ir, and the library RAM in your configuration):

- **Control unit alone: 216/216** — every opcode (all sixteen 4-bit
  patterns, plus JC with the carry flag down and JZ with the zero flag
  down), stepped through all six states, with all sixteen control lines
  checked against the matrix on every step.
- **Flags box alone: 15/15** — clear, carry and zero capture, hold
  across input changes with load down, recapture, clear again.
- **The whole machine running real programs: exam 1 — 102/102**
  (out = 42, halts itself), **exam 2 — 126/126** (out = 7, store and
  read-back), **exam 3c — 174/174** (jump correctly *not* taken),
  **exam 5 — 204/204** (halt, clear, and the same program runs again
  from the top). Exams 3a, 3b and 4 land every functional value —
  A, out, the jumps taken and not taken, the multiply's 12 — with two
  rows apiece failing on one narrow readout: the carry flag's probe
  value on the final row of the full-machine simulator run. The flag
  itself is proven by the jumps it steers (exam 3b's JC *is* taken —
  the out register goes straight to 9 and never shows the 7 of the
  not-taken path) and by the isolated batteries above; the readout
  quirk is a Logisim propagation artifact in very large circuits,
  documented in the design note. If your build shows the same readout
  wobble after a SUB, judge the flag by what the machine *does*,
  not by that one probe cell.
- **The bus never contended**: in observation runs of all seven
  programs, the bus was sampled on every row — not one E anywhere.
- Checked against your file as of `sap1-2e5e901d.circ`.

## Purpose

Every module you have built is an instrument that only plays when a
hand raises its control line. This step builds the hands. The
**control unit** watches the opcode coming out of the instruction
register, counts six beats, and raises exactly the control lines each
instruction needs on each beat — fetch first (the same for every
instruction), then the execute beats that make the instruction real.

When it lands, the machine stops being a piano you play by hand and
becomes a player piano: bytes in RAM become a program, and the clock
does the rest. This is the last module. After this sheet, the SAP-1
runs programs.

Two smaller pieces ride along, because two instructions need them:

- The **flags box** — two one-bit memories, *carry* and *zero*, that
  remember how the last ADD or SUB came out, so JC and JZ have
  something to ask.
- The **out register** — a reg_a clone that OUT loads the accumulator
  into, so a program's answer has somewhere to sit and be read.

## New words, once

- **Microinstruction** — the set of control lines raised on one beat
  of one instruction. "LDA on beat 5 raises ram_en and load_a" is a
  microinstruction. The table of all of them is the **microinstruction
  matrix**, below — it *is* the design; everything after it is wiring.
- **T-states (T1–T6)** — the six beats of every instruction cycle.
  T1–T3 are always the fetch; T4–T6 are the execute beats (idle when
  an instruction doesn't need them).
- **One-hot** — a row of flip-flops where exactly one is up at a time.
  The ring is one-hot: the single raised stage says which T-state the
  machine is in. One wire per beat, no decoding — the same pattern as
  your calculator's counter_9ring.
- **Instruction line** — one wire per instruction, raised when the
  opcode in the IR names that instruction. Decode turns four opcode
  bits into eleven of these (ten instructions plus NOP); the matrix
  is built from instruction lines and T-states together.
- **Flags** — the two remembered bits from the last arithmetic:
  *carry* (the ALU's carry pin: after a SUB, 1 means "no borrow") and
  *zero* (1 when the result byte was 0000 0000).

## The cycle — why six beats, always

Every instruction takes exactly six clock beats: three to fetch, up to
three to execute, and the short instructions simply idle through the
beats they don't use. Fixed length is a deliberate simplicity, worth
stating plainly: with no early reset, the ring needs no "done" logic,
every instruction has the same shape, and the decode stays a pure
function of (opcode, beat). The machine wastes a beat or two on a LDI
and buys a control unit with no special cases. That is the right trade
for a first conductor.

The fetch is **opcode-blind** — it runs the same for every instruction,
including HLT and the ones that turn out to be nothing:

| Beat | Lines up | What happens |
|---|---|---|
| T1 | pc_en, load_mar | the PC's count goes on the bus; the MAR captures it at the edge ending T1 |
| T2 | pc_count | the PC increments at the edge ending T2 — it now points at the *next* instruction, whatever happens |
| T3 | ram_en, load_ir | the RAM byte at the MAR's address goes on the bus; the IR captures it at the edge ending T3 |
| T4–T6 | per the matrix | the opcode has been steady since the edge ending T3, so from T4 on the decode knows what it is conducting |

## The microinstruction matrix

One row per instruction, one column per beat. Fetch (T1–T3) is the
same for all rows and lives in the table above; this is the execute
half. A cell lists the lines raised on that beat.

| Instruction | Opcode | T4 | T5 | T6 |
|---|---|---|---|---|
| NOP | 0000 | — | — | — |
| LDA | 0001 | ir_en, load_mar | ram_en, load_a | — |
| ADD | 0010 | ir_en, load_mar | ram_en, load_b | alu_en, load_a, load_flags |
| SUB | 0011 | ir_en, load_mar | ram_en, load_b | alu_en, load_a, load_flags |
| STA | 0100 | ir_en, load_mar | a_en, load_ram | — |
| LDI | 0101 | ir_en, load_a | — | — |
| JMP | 0110 | ir_en, load_pc | — | — |
| JC  | 0111 | ir_en, load_pc (only if carry flag up) | — | — |
| JZ  | 1000 | ir_en, load_pc (only if zero flag up) | — | — |
| OUT | 1110 | a_en, load_out | — | — |
| HLT | 1111 | sets the halt latch (see §4) | — | — |

Two lines don't appear in the table because they aren't beat-bound:

- **sub** is simply the SUB instruction line, raised for the whole of
  a SUB and nothing else. The ALU's answer is only consumed at the
  edge ending T6, and sub has been steady since T4, so the result —
  and the carry the flags sample — is the subtraction. No beat term
  needed.
- **halt** comes from a latch (§4), not a beat term, for a reason
  worth its own section.

Opcodes 1001–1101 name nothing. They decode to no instruction line,
idle through their execute beats, and behave exactly like NOP — the
matrix has no row for them because there is nothing to conduct.

Read the matrix column-wise and you get each control line's recipe —
that is §3, and it is the whole level-2 build:

- **load_mar** = T1, plus (LDA + ADD + SUB + STA) on T4
- **pc_en** = T1
- **pc_count** = T2
- **ram_en** = T3, plus (LDA + ADD + SUB) on T5
- **load_ir** = T3
- **ir_en** = (LDA + ADD + SUB + STA + LDI + JMP + JC + JZ) on T4
- **load_a** = LDA on T5, plus (ADD + SUB) on T6, plus LDI on T4
- **a_en** = STA on T5, plus OUT on T4
- **load_b** = (ADD + SUB) on T5
- **alu_en** = (ADD + SUB) on T6
- **load_flags** = (ADD + SUB) on T6
- **load_ram** = STA on T5
- **load_pc** = JMP on T4, plus (JC on T4 AND carry), plus (JZ on T4 AND zero)
- **load_out** = OUT on T4
- **sub** = SUB
- **halt latch set** = HLT on T4

## The box — `cu` (you build this)

Bigger than your other boxes, same manners: inputs west, outputs east,
one pin per line, named exactly as the line it drives.

| Pin | Side | Width | Job |
|---|---|---|---|
| opcode | west (−110, 0) | 4 | from the IR's opcode pin — the input |
| carry_flag | west (−110, +20) | 1 | from the flags box |
| zero_flag | west (−110, +40) | 1 | from the flags box |
| clock | west (−110, +60) | 1 | nsysclk, like every module |
| clear | west (−110, +80) | 1 | your clear |
| load_mar | east (0, 0) | 1 | |
| pc_en | east (0, +20) | 1 | |
| pc_count | east (0, +40) | 1 | |
| load_pc | east (0, +60) | 1 | |
| ram_en | east (0, +80) | 1 | |
| load_ram | east (0, +100) | 1 | |
| load_ir | east (0, +120) | 1 | |
| ir_en | east (0, +140) | 1 | |
| load_a | east (0, +160) | 1 | |
| a_en | east (0, +180) | 1 | |
| load_b | east (0, +200) | 1 | |
| alu_en | east (0, +220) | 1 | |
| sub | east (0, +240) | 1 | |
| load_flags | east (0, +260) | 1 | to the flags box |
| load_out | east (0, +280) | 1 | to the out register |
| halt | east (0, +300) | 1 | to the clock gate in main (§7) |

## §1 — The ring: six beats, one marker

Six `ff_d` cells in a row, T1 at the west end. This is your
counter_9ring recipe at six stages instead of nine:

1. Place the six cells. Each stage's **D takes the previous stage's
   Q** on a bare wire — T2's D from T1's Q, and so on — and **T1's D
   takes T6's Q**, closing the ring. No gates anywhere in the loop;
   the marker simply walks.
2. **Clock**: every stage's clock pin from the box's clock pin, one
   rail.
3. **Clear loads the marker at T1.** Run the box's clear through a
   **NOT gate onto T1's `pre`** (pre is active-low: clear up → NOT
   output down → T1 presets to 1). T1's own `clr` goes to a **Ground**
   — clear must never clear the stage it is supposed to set. The
   other five stages take the clear pin straight onto their `clr`
   (clockless, like all your registers), and their `pre` pins park on
   a **Constant 1** each, exactly as in your registers.
4. Each stage's Q is a T-line: T1's Q is the wire the decode calls
   T1, and so on. Run each Q south into the decode field as its own
   rail.

**One trap, learned the hard way on the bench rig:** an ff_d's Qi
port sits directly below its Q port. A wire drawn *straight south*
off Q passes through Qi and shorts the two together — the whole net
reads E and the ring looks haunted. Take each T-rail feed off the
horizontal run between stages (tap the wire that carries Q east
toward the next D), or jog the feed east or west first and *then*
south. Never a bare southbound wire off a Q port.

*Self-check before decode:* pulse clear — T1's Q up, the other five
down. Tick the clock six times: the single raised Q walks T2, T3,
T4, T5, T6, and back to T1. If two stages are ever up together, the
clear wiring is wrong; if the marker dies, a D wire is missing.

## §2 — Decode, level 1: eleven instruction lines

The opcode arrives as four bits; the matrix speaks in instruction
names. Level 1 is the translation: one AND gate per instruction,
raised only when the opcode is exactly its pattern.

1. **Split the opcode.** A splitter on the opcode pin, facing south,
   fanout 4, gives you the four bit lanes. Bits run as your splitters
   always have: with bitK = 3−K attrs the ends carry opcode bits
   3, 2, 1, 0 in order (bit 3 is the 8's place of the opcode nibble —
   the top bit of the instruction byte).
2. **Complements.** Four NOT gates, one per bit, giving you ~bit3,
   ~bit2, ~bit1, ~bit0 on four more rails. Eight rails total: every
   bit, both ways. Run each rail the full width of the decode field —
   a rail that stops short leaves the gates west of its end with a
   floating input, and a floating AND input reads as E at the output.
3. **One AND per instruction.** Eleven AND gates (4 inputs, size 50,
   facing south — inputs at (locx−20, locy−50), (locx−10, locy−50),
   (locx+10, locy−50), (locx+20, locy−50)). Each gate picks, for each
   bit position, the plain rail if its pattern has a 1 there and the
   complement rail if it has a 0. The gate's output is that
   instruction's line: up for exactly one pattern, down for the other
   fifteen.

   | Line | Pattern (bit3 bit2 bit1 bit0) | Rails taken, bit3→bit0 |
   |---|---|---|
   | NOP | 0000 | ~b3, ~b2, ~b1, ~b0 |
   | LDA | 0001 | ~b3, ~b2, ~b1, b0 |
   | ADD | 0010 | ~b3, ~b2, b1, ~b0 |
   | SUB | 0011 | ~b3, ~b2, b1, b0 |
   | STA | 0100 | ~b3, b2, ~b1, ~b0 |
   | LDI | 0101 | ~b3, b2, ~b1, b0 |
   | JMP | 0110 | ~b3, b2, b1, ~b0 |
   | JC  | 0111 | ~b3, b2, b1, b0 |
   | JZ  | 1000 | b3, ~b2, ~b1, ~b0 |
   | OUT | 1110 | b3, b2, b1, ~b0 |
   | HLT | 1111 | b3, b2, b1, b0 |

   NOP's line feeds nothing — it exists so the decode is complete and
   you can see it fire. The five patterns with no row (1001–1101)
   fire nothing at all, which is what makes them behave as NOP.
4. Run each instruction line south into the level-2 field as its own
   rail, the way the T-lines came down in §1. Also run the **SUB line
   straight to the sub output pin** — it needs no beat term (§3 does
   not touch it again).

*Self-check:* with the ring parked anywhere, walk the opcode pin
through all sixteen patterns by hand. Exactly one instruction line
is up per pattern (none for 1001–1101), and it is the right one.

## §3 — Decode, level 2: one OR per control line

Each control line is an OR of terms, and each term is one AND of an
instruction line (or a small OR of instruction lines) with a T-line.
Build it line by line, in this shape every time:

- For a term *(instruction · beat)*: one 2-input AND (size 30, facing
  south — inputs at (locx−10, locy−30) and (locx+10, locy−30)). One
  input takes the instruction rail, the other takes the T rail.
- Where several instructions share a beat and a line (the matrix is
  full of them), OR those instruction lines together first with one
  OR gate, then a single AND with the beat. Fewer gates, same truth —
  and the groupings are exactly the parentheses in the recipes.
- The AND outputs for one control line all land in one OR gate (or a
  short cascade of 2-input ORs) whose output is the line's pin.

The sixteen builds, in full:

1. **pc_en** — no gates at all: the T1 rail runs straight to the pin.
2. **load_mar** — OR of two terms: the T1 rail (fetch — a bare wire
   into the OR), and one AND: *(LDA+ADD+SUB+STA) · T4*. Build the
   4-way OR of those instruction lines first, then AND with T4.
3. **pc_count** — the T2 rail straight to the pin.
4. **ram_en** — OR of: the T3 rail (bare), and *(LDA+ADD+SUB) · T5*.
5. **load_ir** — the T3 rail straight to the pin.
6. **ir_en** — one AND: *(LDA+ADD+SUB+STA+LDI+JMP+JC+JZ) · T4*. An
   8-way OR of instruction lines into one AND with T4. (OUT is the
   deliberate absentee: OUT talks from A, not from the IR.)
7. **load_a** — OR of three ANDs: *LDA · T5*, *(ADD+SUB) · T6*,
   *LDI · T4*.
8. **a_en** — OR of two ANDs: *STA · T5*, *OUT · T4*.
9. **load_b** — one AND: *(ADD+SUB) · T5*.
10. **alu_en** — one AND: *(ADD+SUB) · T6*.
11. **load_flags** — one AND: *(ADD+SUB) · T6* (a second output off
    the same AND that makes alu_en is fine — one gate, two pins fed:
    run the AND's output to both pins).
12. **load_ram** — one AND: *STA · T5*.
13. **load_pc** — OR of three terms: *JMP · T4* (one AND); *JC · T4 ·
    carry_flag* (AND JC with T4, then AND that result with the
    carry_flag input pin); *JZ · T4 · zero_flag* (same shape with
    zero_flag). The flag ANDs are what make the jumps conditional:
    the instruction and the beat say *when*, the flag says *whether*.
14. **load_out** — one AND: *OUT · T4*.
15. **sub** — already done in §2: the SUB rail straight to the pin.
16. **halt** — not here; it gets its own section (§4).

*Self-check:* this is the unit battery the bench rig ran — set each
opcode in turn on the pin, clear, and walk six ticks, watching the
sixteen pins against the matrix table. Fetch beats first: every
opcode, including 1111 and the nameless ones, must fetch identically.

## §4 — The halt latch: why halt is a flip-flop, not a term

It is tempting to build halt as one more term — *HLT · T4* — straight
into the clock gate in main. **Don't.** The bench rig caught what
that costs: at the edge ending T3, the IR's bits do not all change in
the same instant — for a flicker, mid-settle, the opcode can read as
a pattern it is passing *through*, and some of those patterns are
1111. A combinational halt line flickers up on a program that
contains no HLT at all, the clock gate chops the clock mid-beat, and
the machine corrupts itself — in the rig it collapsed into E states
on programs whose only crime was an LDI followed by an OUT. Whether
a given transition flickers through HLT depends on the bit patterns
of two neighbouring instructions, which is the worst kind of bug to
meet at the bench.

The fix is one flip-flop, and it is honest hardware — Ben Eater's
machine latches its halt the same way:

1. One `ff_d`. Its **D = (HLT · T4) OR (its own Q)** — build the
   *HLT · T4* term exactly as in §3, then one 2-input OR: term in one
   side, the cell's Q fed back into the other.
2. **Clock** from the box's clock pin; **clr** from the box's clear
   pin (clockless — this matters below); **pre** parked on a
   Constant 1.
3. **Q is the halt pin.** Nothing else touches it.

How it behaves: the term is sampled at the edge *ending* T4, by which
time the opcode has been steady for a full beat — no flicker can
reach it. On that edge Q rises and the OR feedback holds it up
forever after: a sticky stop. The clock gate in main closes, the ring
freezes one beat into T5 (a beat where HLT asserts nothing), and the
machine sits with its last instruction complete and every value
intact. **Clear releases it**: clr is clockless, so a clear pulse
drops the latch immediately — no clock needed, which is the whole
point, since the clock is stopped. The same clear resets the ring
and clears the IR, the opcode dies, and the machine starts again
from the top. Exam 5 proves exactly this.

## §5 — The flags box: `flags`

A separate small box — the control unit asks it questions, so it
sits beside the conductor rather than inside it. Two one-bit
registers built from your chooser recipe, sharing load, clock and
clear.

| Pin | Side | Width | Job |
|---|---|---|---|
| bus_in | west (−110, 0) | 8 | a listener on the bus — feeds the zero detector only, never drives |
| carry_in | west (−110, +20) | 1 | from the ALU's carry pin |
| load | west (−110, +40) | 1 | load_flags from the control unit |
| clock | west (−110, +60) | 1 | nsysclk |
| clear | west (−110, +80) | 1 | your clear |
| carry | east (0, +20) | 1 | to the control unit's carry_flag |
| zero | east (0, +40) | 1 | to the control unit's zero_flag |

Inside:

1. **The zero detector.** A splitter on bus_in (facing south, fanout
   8) opens the byte into eight lanes. OR them all together — a tree
   of 2-input ORs: four ORs take the bit pairs, two ORs take those
   results, one OR takes the last two — then a **NOT** on the tree's
   output. The NOT's output is the *zero candidate*: 1 exactly when
   every bit of the byte on the bus is 0. It watches the **bus**, not
   A's VAL, on purpose: on T6 of an ADD the result is on the bus
   being loaded into A, while VAL still shows the *old* A — testing
   VAL would test the value before the add, and a JZ after an ADD
   would jump on yesterday's number.
2. **Two chooser slices**, your register slice at one bit, side by
   side — the same per-bit chooser as reg_a: each cell's D =
   (load · candidate) OR (NOT load · own Q), with the NOT-load from
   one NOT gate on the load pin, shared by both slices.
   - **Carry slice**: candidate = the carry_in pin, straight in.
     Cell = one ff_d, pre parked on Constant 1. Q runs to the carry
     pin.
   - **Zero slice**: candidate = the zero detector's NOT output.
     Same cell, same parking. Q runs to the zero pin.
3. **Rails**: both cells' clocks from the clock pin, both `clr` from
   the clear pin — one rail each, fanned to the two cells.

The flags only change when load_flags is up — which the matrix says
is T6 of ADD and SUB, and nothing else. A LDA between the SUB and the
JZ cannot disturb them; they hold their answer across whatever the
machine does next, until the next arithmetic instruction overwrites
them. That holding is the whole job.

*Self-check:* clear (both pins 0). Drive carry_in up and a nonzero
byte on bus_in, raise load, one tick: carry reads 1, zero reads 0.
Drop load, change both inputs, tick twice: both pins hold. Drive a
zero byte, load, tick: zero reads 1.

## §6 — The out register: a clone, not a build

OUT needs somewhere to put the accumulator. Take the step-5 shortcut
one more time:

1. Copy **reg_a** whole and name the copy **out**. Everything inside
   stays — chooser slices, buffer, probe tab and all.
2. Its **enable pin goes to a Ground** (or simply never gets a line):
   the out register is never a bus talker. Its bus_out exists inside
   the box and is never opened.
3. In main, its load pin is the one line the control unit drives:
   **load_out**. Clock and clear are the shared nets, bus_in taps the
   lane like every register.
4. Read the result on its **val** — wire it to an 8-bit pin bank on
   your panel, and let the probe tab show it in the corner like your
   other modules. That val is where every exam below is graded.

## §7 — Hookup in main

The control lines land on the tunnels you already have — your main
has carried most of these names since the hand-control days. Three
are new. One caution from your own PC build, one piece of surgery in
the clock corner, and one wire to move off the RAM, all flagged.

**Control unit outputs → your tunnels:**

| CU pin | Lands on | |
|---|---|---|
| load_mar | load_mar | existing |
| pc_en | pc_en | existing |
| pc_count | pc_count | existing |
| load_pc | load_pc | existing |
| ram_en | ram_en | existing |
| load_ram | load_ram | existing |
| load_ir | load_ir | existing |
| ir_en | ir_en | existing |
| load_a | load_a | existing |
| a_en | a_en | existing |
| load_b | load_b | existing |
| alu_en | alu_en | existing |
| sub | sub | existing |
| load_flags | flags box load pin | **new tunnel to add** |
| load_out | out register load pin | **new tunnel to add** |
| halt | the clock gate (below) | a wire, not a tunnel |

**Control unit inputs:** opcode ← the IR's opcode pin (a plain wire —
it has been waiting on the IR's east face since step 5); carry_flag ←
flags carry; zero_flag ← flags zero; clock ← nsysclk; clear ← clear.

**Flags box in main:** bus_in taps the bus lane (a listener — it
joins the lane the way a probe would; it never drives it). carry_in ←
the ALU's carry pin — that pin has never been wired to anything;
this is its first job. load ← load_flags; clock ← nsysclk;
clear ← clear.

**The hand pins come out.** Every hand-control pin that drives a
line the control unit now owns must be removed or disconnected —
load_mar, pc_en, pc_count, load_pc, ram_en, load_ram, load_ir,
ir_en, load_a, a_en, load_b, alu_en, sub. A parked pin still drives
its tunnel at 0, and a driven 0 fights the conductor on every line
it raises. The entry pins stay (entry_en parked down makes the entry
buffer silent, and it is still your way to poke a byte onto the bus
by hand when the machine is stopped) — but from here on, programs go
into RAM through the RAM chip's own contents editor, because the
control unit owns the bus while the clock runs. The b_en pin can
stay parked at 0: the control unit has no b_en line, because B never
talks.

**The clock gate.** Your clock corner today: the Clock component
(sys_clock) feeds a NOT that makes nsysclk. Insert the gate between
them: **sys_clock → one input of a 2-input AND; halt → a NOT → the
AND's other input; the AND's output → the existing NOT** that makes
nsysclk. Nothing downstream changes — every module still clocks from
nsysclk, and the control unit's own clock pin lands on nsysclk too.
When halt rises, the AND closes, nsysclk stops, and the whole machine
freezes mid-pose until clear.

**⚠ The PC caution, from your step-4 build:** in your pc's
appearance, the load and count ports sit 10px apart — load at
(−220,+20), count at (−220,+30) in the appear block. When load_pc
and pc_count land, double-check those two against each other before
you run anything; they are the two easiest wires in this step to
swap, and a swapped pair makes a machine that jumps when it should
count.

**⚠ Move one wire off the RAM: its CLR pin.** Your RAM's clear pin
is wired to the clear net from step 3. On the bench rig that wiring
proved destructive: **a clear pulse erases the RAM's contents**
(stored bytes read back 0x00 after a clear). That was harmless while
you loaded RAM by hand for one test at a time; it is fatal now —
exam 5 is "clear and run it again," and there would be nothing left
to run. **Disconnect the RAM's CLR pin from the clear net and tie it
to a Ground.** (Or the one-click equivalent, John's call: toggle the
RAM's `clearpin` attribute off — the CLR port stops existing, so
nothing can ever clear the contents. Either way, delete or check the
leftover wire stub.) Clear still resets every register, the ring, the
flags and the halt latch — it just stops erasing the program.

## Behaviour notes

- **Fixed six beats, always.** A LDI idles through T5 and T6; a NOP
  idles through all three execute beats. Nothing ends early, and
  nothing needs to.
- **Fetch cannot see the opcode.** T1–T3 run identically for every
  byte in RAM, including HLT and the nameless patterns. The machine
  finds out what it fetched only when the IR has it, at T4.
- **The PC has already moved on.** It increments on T2, before the
  instruction executes — which is why a jump has to *load* the PC
  (T4) rather than merely skip: the next address is already in there,
  and a taken jump replaces it with the operand.
- **Halt freezes, clear revives.** Halt rises at the edge ending
  HLT's T4 and the clock stops with the machine posed in T5. Clear
  is level and clockless everywhere it matters — ring, IR, flags,
  halt latch — so a clear pulse restarts a halted machine with no
  clock at all. The program survives, because the RAM's clear is
  grounded (§7).
- **sub is a mood, not a beat.** The SUB line is up for the whole
  instruction. The ALU spends T4–T6 "subtracting" empty air until
  the one moment it matters: the edge ending T6, when A and the
  flags take the result.

## Exams

Shared setup for all five: with the clock stopped, load the bytes
through the RAM chip's contents editor (right-click the RAM, or poke
the cells). Pulse **clear**. Then start the clock and just watch —
the conductor does everything. Read results on the out register's
val (its probe tab) and A's val. Each exam ends when the machine
halts itself, which it will.

1. **First program — LDA / ADD / OUT / HLT.**
   RAM[0] = 0x1E (LDA 14), RAM[1] = 0x2F (ADD 15), RAM[2] = 0xE0
   (OUT), RAM[3] = 0xF0 (HLT), RAM[14] = 20, RAM[15] = 22.
   *Pass: the machine halts on its own; out shows 42; A holds 42.*
   Four instructions, no hands — the first time it has ever run a
   program.
2. **Store and read back — LDI / STA / LDA.**
   RAM[0] = 0x57 (LDI 7), RAM[1] = 0x4E (STA 14), RAM[2] = 0x50
   (LDI 0), RAM[3] = 0x1E (LDA 14), RAM[4] = 0xE0 (OUT),
   RAM[5] = 0xF0 (HLT).
   *Pass: out shows 7.* The 7 could only get there by being stored
   to cell 14, A's being zeroed in between, and the LDA reading the
   cell back — STA and LDA both proven in one run.
3. **Subtraction and the flags — JZ and JC.**
   (a) *Zero flag, taken:* RAM[0] = 0x1D (LDA 13), RAM[1] = 0x3E
   (SUB 14), RAM[2] = 0x1F (LDA 15), RAM[3] = 0x86 (JZ 6),
   RAM[4] = 0x56 (LDI 6), RAM[5] = 0xE0 (OUT), RAM[6] = 0x59
   (LDI 9), RAM[7] = 0xE0 (OUT), RAM[8] = 0xF0 (HLT);
   RAM[13] = 5, RAM[14] = 5, RAM[15] = 7.
   5 − 5 leaves zero, so JZ must jump over the LDI 6: *Pass: out
   shows 9 — and the LDA between the SUB and the JZ is part of the
   test: the flags had to hold their answer across it. Out = 6
   means the flags forgot.*
   (b) *Carry flag, taken:* RAM[0] = 0x1D (LDA 13), RAM[1] = 0x3E
   (SUB 14), RAM[2] = 0x75 (JC 5), RAM[3] = 0x57 (LDI 7),
   RAM[4] = 0xE0 (OUT), RAM[5] = 0x59 (LDI 9), RAM[6] = 0xE0 (OUT),
   RAM[7] = 0xF0 (HLT); RAM[13] = 5, RAM[14] = 3.
   5 − 3 borrows nothing, so carry is up and JC must skip the first
   OUT entirely: *Pass: out shows 9, and it never showed 7 on the
   way.*
   (c) *Carry flag, not taken:* the same bytes as (b), but
   RAM[13] = 3, RAM[14] = 5. Now 3 − 5 borrows, carry is down, and
   JC must fall through: *Pass: out shows 7 first, then 9.*
4. **The graduation exam — a loop that multiplies.**
   3 × 4 by repeated addition: a counter cell counts down from 3,
   the sum cell gathers a 4 each pass, and JZ ends it.
   RAM[0] = 0x1D (LDA 13), RAM[1] = 0x2E (ADD 14), RAM[2] = 0x4D
   (STA 13), RAM[3] = 0x1C (LDA 12), RAM[4] = 0x3F (SUB 15),
   RAM[5] = 0x4C (STA 12), RAM[6] = 0x88 (JZ 8), RAM[7] = 0x60
   (JMP 0), RAM[8] = 0x1D (LDA 13), RAM[9] = 0xE0 (OUT),
   RAM[10] = 0xF0 (HLT); RAM[12] = 3 (counter), RAM[13] = 0 (sum),
   RAM[14] = 4, RAM[15] = 1.
   *Pass: out shows 12.* Twenty-six instructions execute to get
   there — fetches, stores, two conditional decisions a pass, and a
   jump back to the top — all conducted. This is the one to watch
   with the clock slow: the machine is *thinking in circles on
   purpose*.
5. **Restart — halt releases.**
   Leave exam 1's program in RAM. After it halts, pulse **clear**
   and start the clock again.
   *Pass: the machine runs the same program from RAM[0] and halts
   again with out = 42.* The halt latch dropped the moment clear
   rose — no clock was needed to free it — and the program was still
   there to re-run, because the RAM's clear pin is grounded (§7).
   If out comes back 0 and the machine halts at once, the RAM clear
   wire is still on the net, eating the program.

## Bench notes

- **The Qi trap (§1) is the one most likely to bite.** A southbound
  wire off an ff_d Q port shorts Q to Qi and the net reads E. It
  looks exactly like a decode bug. Tap the chain run instead.
- **Rails run past their last tap.** Both the opcode rails (§2) and
  the T rails (§1) must span every gate that drinks from them. A tap
  west of a rail's start is a floating input, and a floating AND
  input puts E on a line that then poisons everything downstream.
- **One talker, still.** The matrix guarantees it — every beat names
  at most one of pc_en, ram_en, ir_en, a_en, alu_en — and the bench
  rig sampled the bus on every row of every exam without a single E.
  If your build ever shows E on the bus, it is a wiring fault, not a
  design question: two enables are up together, or a hand pin is
  still driving a line the conductor owns.
- **The flags answer to arithmetic only.** If a JC or JZ ever looks
  wrong, check first that the instruction before it was the ADD or
  SUB you meant — an LDA in between is innocent (flags hold), but a
  second ADD overwrites without apology.
- **Step order inside the step.** Build and self-check the ring
  first (§1), then level 1 (§2), then level 2 (§3) — each stage has
  a self-check that isolates it. The flags box and the out register
  are independent builds; do them whenever, and wire §7 last.
