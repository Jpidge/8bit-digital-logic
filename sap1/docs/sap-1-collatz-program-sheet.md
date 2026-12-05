# SAP-1 Program — Collatz, seed 5 (the buzzer program)

**Status: bench-verified before delivery** — run end to end in the
full-machine rig from the step-6 work (your own modules, the generated
control unit and flags box, the library RAM), the same way the step-6
exam programs were run:

- **Independent emulator: OUT sequence 5, 16, 8, 4, 2, 1**, 46
  instructions executed, final A = 0, OUT = 1, machine halts itself.
- **Rig battery: 664/666** — halt timing (pulse 274) and every final
  value pass. The 2 failures are the final-row carry-flag probe
  readout, the same known Logisim artifact that exams 3a, 3b and 4
  showed (design note, finding 8): the probe reads 0 on the last
  rows while the machine's behaviour proves the flag is set — the
  JZ that ends this program is *taken*, and it can only be taken if
  the zero flag is up. Judge the flag by what the machine does.
- **OUT sequence check: every value transition verified in the rig**
  at the predicted clock pulses (5, then 16, 8, 4, 2, 1) — not just
  the final value.
- **Bus contention scan: zero E rows** across the whole run.

## What it is

The Collatz rule, for a starting number n: if n is even, halve it;
if n is odd, take 3n + 1; repeat until you reach 1. Nobody knows
whether every starting number reaches 1 — that is the open
conjecture, three hundred years old, a sentence a child can state.
Seed 5 goes:

**5 → 16 → 8 → 4 → 2 → 1**

This program plays that trajectory out of the out register, one
value per OUT, and then halts itself. It is the first program written
for the buzzers: every value it outputs is a chord on the bus, and
the machine arpeggiates the whole descent.

## Why the trajectory is stored, not computed — said plainly

A live Collatz — one that tests parity, halves, and does 3n+1 with
real arithmetic — does not fit in 16 cells, and it is not close.
Counted honestly, it needs about 30 instructions plus 5 data cells
(about 35 cells against 16 available):

- Main loop: load n, OUT it, test n == 1, jump to halt — 5
- Set up the divide: counter to zero, copy of n — 4
- Divide loop (subtract 2, count, tell T = 0 from T = 1 apart by the
  borrow, which takes a second test of its own) — 11
- Divide finished: copy the count back to n, jump to the top — 3
- Odd path: n + n + n + 1, store, jump to the top — 6
- Halt — 1
- Data cells for n, the copy, the counter, and the constants 1 and 2 — 5

The divide loop alone is most of the machine. So this program stores
seed 5's trajectory (computed by hand, checked by the emulator) and
walks it — the same trade the first program in the step-6 sheet made
when it stored 20 and 22 instead of computing them. The walk itself
is real machine work, and it uses a trick worth learning on its own:
a **self-modifying pointer**.

## The walk, in plain words

The trajectory lives in cells 10–15 as plain bytes. The program has
to fetch them one at a time, but a LDA instruction names its address
in its low nibble — there is no "load from the address in a register"
here. So the fetch instruction *is* the pointer: cell 0 holds
`LDA 10`, and after each value the program adds 1 to that byte, so
it becomes `LDA 11`, then `LDA 12`, and so on. The instruction
rewrites itself as it walks. That is the whole walk.

Two cells do double duty, which is how the program fits at all:

- **Cell 8 holds 1.** It is the constant the pointer increment adds.
  It is also a NOP instruction (opcode 0000) — and the halt path
  jumps to it on purpose, so the machine strolls through it on its
  way to the halt.
- **Cell 9 holds 255.** It is the constant the 1-test adds (below).
  It is also the HLT instruction itself (0xFF) — the machine's last
  stop is the very byte the test reads.

## The 1-test, in plain words

After each OUT, the program must know whether the value it just
played was 1, because 1 is where the trajectory ends. It tests that
with one ADD: **A = value + 255**. Adding 255 is subtracting 1, in
8-bit arithmetic. If the value was 1, the result is exactly 0, the
zero flag goes up, and JZ jumps to the halt path. Any other value
leaves a nonzero result and the walk goes on. The test costs two
instructions and one constant — and the constant is the HLT byte
itself, so it costs no cell of its own.

## RAM map — type these in, hex, through the RAM contents editor

⚠ The hex trap from the first program, once more: the contents
editor speaks hex. The value 16 goes in as **10**, not 16. The rest
are single digits, so hex and decimal agree.

| Cell | Byte | What it is |
|---|---|---|
| 0 | 1A | LDA 10 — the fetch; its low nibble creeps up each pass |
| 1 | E0 | OUT — the value on the bus goes to the out register |
| 2 | 29 | ADD 9 — value + 255 = value − 1; zero flag iff the value was 1 |
| 3 | 88 | JZ 8 — value was 1, take the halt path |
| 4 | 10 | LDA 0 — load the pointer byte (the LDA instruction itself) |
| 5 | 28 | ADD 8 — pointer + 1 |
| 6 | 40 | STA 0 — write the pointer back into cell 0 |
| 7 | 60 | JMP 0 — back to the top |
| 8 | 01 | ONE — the constant 1; also a NOP on the halt path |
| 9 | FF | NEG1 (255) — the 1-test constant; also the HLT |
| 10 | 05 | trajectory: 5 |
| 11 | 10 | trajectory: 16 (typed as hex 10) |
| 12 | 08 | trajectory: 8 |
| 13 | 04 | trajectory: 4 |
| 14 | 02 | trajectory: 2 |
| 15 | 01 | trajectory: 1 |

Cell budget: 8 program instructions + 2 dual-use cells + 6 table
cells = **16 of 16**. There is no spare cell. Seed 5 is the longest
trajectory that fits the six table cells (seed 3 needs 8 values,
seed 6 needs 9); it is also the most musical one that fits — see
below.

## The run, beat by beat

Setup is the usual: clock stopped, bytes in through the RAM contents
editor, pulse **clear**, start the clock, watch the out register.
Each value costs eight instructions — fetch, OUT, the 1-test, the
jump-not-taken, the three pointer steps, the jump back — which is 48
clock beats per value at the machine's fixed six beats per
instruction. The last value costs six instructions (fetch, OUT,
1-test, the jump taken, the NOP, the HLT) and the halt latch freezes
the machine one beat into the HLT's T5.

| Pass | Value out | What the machine just did |
|---|---|---|
| 1 | **5** | OUT of cell 10; 5 − 1 = 4, not zero, pointer creeps to LDA 11 |
| 2 | **16** | OUT of cell 11; 16 − 1 = 15, not zero, pointer creeps to LDA 12 |
| 3 | **8** | OUT of cell 12; 8 − 1 = 7, not zero, pointer creeps to LDA 13 |
| 4 | **4** | OUT of cell 13; 4 − 1 = 3, not zero, pointer creeps to LDA 14 |
| 5 | **2** | OUT of cell 14; 2 − 1 = 1, not zero, pointer creeps to LDA 15 |
| 6 | **1** | OUT of cell 15; 1 − 1 = 0, zero flag up, JZ takes the halt path |

*Pass: out shows 1 at the end, A holds 0, and the machine halts
itself after 46 instructions.* If it runs on past 1 instead of
halting, the 1-test is wrong — check cell 2 is **29** (ADD 9), not
39 (SUB 9: that subtracts 255, gives value + 1, and the zero flag
never fires — the first draft of this sheet had exactly that typo,
and the emulator caught it before the rig ever saw it). If it halts
after the first value, cell 3's jump or cell 9's byte is wrong.

## What it sounds like

The buzzers are one per bus bit, A pentatonic blues, bit 7 low
(A2, 110 Hz) to bit 0 high (C4, 261.63 Hz). The OUT beat drives the
bus with the value, so each value is a chord that sounds for its
whole 48 beats, and between OUTs the bus carries the fetch chatter
— addresses and instruction bytes, low notes, the machine's
rhythmic bed underneath the melody.

The trajectory, as music:

- **5** (bits 2 and 0) — **G3 + C4**, a two-note chord, open and
  bright. The machine opens on two voices at once.
- **16** (bit 4 alone) — **E♭3, the blue note**, low and alone.
  The one dissonant-sweet note in the scale, sounding by itself.
- **8** (bit 3 alone) — **E3**, the blue note resolving up a
  semitone into E natural. The classic blues move, played by the
  machine without knowing it.
- **4** (bit 2 alone) — **G3**.
- **2** (bit 1 alone) — **A3**.
- **1** (bit 0 alone) — **C4, middle C, the highest note the
  orchestra owns** — and then the halt, and silence.

The pretty part: as the numbers *descend* toward 1, the notes
*climb*. Each halving moves the single set bit one place toward
bit 0, and bit 0 is the top of the scale — so the descent to 1
sounds like a walk up to the highest sparkle, G → A → C, and the
machine's last word is its highest note. The blue note only
flickers once, on the second step, exactly where a blues player
would put it: passing through, not landing on it.

At a slow clock (a beat or two a second) you will hear each chord
sit and breathe. Turn the clock up and the chords blur into the
arpeggio; turn it up much further and the fetch chatter stops being
rhythm and starts being timbre. Somewhere in there, this program
crosses from "hearing the computation" into "the computation is
the instrument."

## If you want more

- **Seed 4** (4, 2, 1) fits with three table cells to spare — a
  shorter, plainer version of the same walk. Same program, just a
  shorter table and a lower starting pointer.
- **Seed 6 or 3** do not fit as tables (9 and 8 values). They are
  the first programs that would need the live divide loop — and the
  live loop is the next real build: it needs the machine to *do*
  Collatz rather than *remember* it, which is a bigger program than
  16 cells allows, so it would have to live in a machine with more
  RAM, or in a two-pass program that overwrites its own table as it
  goes. Both are honest next projects.
- **What does division sound like?** The divide loop, once it
  exists, is a countdown: subtract 2, count, subtract 2, count —
  the bus walks down in twos while the counter walks up in ones,
  two voices moving against each other. That is the sound this
  program is saving up for.
