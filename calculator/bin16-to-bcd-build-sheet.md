# bin16_to_bcd — Step-by-Step Build (middle route, step 1)

_Spelled-out edition, written 2026-11-30 at John's request — every step
pin-to-gate, no guessing. This replaces the earlier hints version of this
sheet. Blueprint: Claude's display52 PDF and bin16_to_bcd screenshot;
cell counts (13/10/7/3) and the add3 function verified against
calculator_v3.circ, and the finished staircase design verified in real
Logisim v5.0.0. The probe tables in Part 3 were computed from the
algorithm and cross-checked against that verified design.
Build it on a bench first. Integration into main is a separate decision
and is not part of this sheet._

## What you are building, in plain words

Our converter turns a 16-bit number into decimal digits **over time**:
it shifts the value through a register, 17 ticks, one bit per tick.
This circuit does the same job **in space**. It lays all 16 shifts out
side by side as a staircase of little boxes, and the answer just sits
at the far end — no clock, no ticks, nothing to run. It is the first
circuit in this project with no clock at all.

The method is double-dabble, the same one the converter uses:

1. Take the next input bit, highest bit first.
2. Before shifting it in, look at every decimal digit: any digit that
   has reached 5 or more gets +3 added to it. (The shift is about to
   double the digit. Five doubled is 10, which must carry into the
   next digit — adding 3 first makes the doubling produce that carry
   on its own, and skips the six 4-bit codes a decimal digit never
   uses.)
3. Shift everything left by one bit, bringing the new input bit into
   the bottom of the ones digit.
4. After all 16 bits, the five digits are the answer.

**The map.** Picture a grid. Columns run left to right, numbered 1 to
16 — one column per shift. Rows run top to bottom, one per decimal
digit: ten-thousands (TTH) on top, then thousands (TH), hundreds (H),
tens (T), ones (O) at the bottom. Each column does two things, in this
order: **correct** (add3, where a cell sits), then **shift** (wiring).
The value enters at the left as 16 input pins, V15 down to V0, and the
five digits come out at the right.

Only one new box is needed: **add3**. Everything else is wiring.

---

## Part 1 — Build add3, and prove it before anything else

add3 takes one 4-bit digit in and puts one 4-bit digit out:

- 0, 1, 2, 3, 4 pass through unchanged.
- 5, 6, 7, 8, 9 get +3: so 5 becomes 8, 6 becomes 9, 7 becomes 10,
  8 becomes 11, 9 becomes 12.

You are building it out of parts already in the project: a tiny gate
cluster that answers the question "is this digit 5 or more?", and a
4-bit adder (four of your fulladder_1bit) that adds 3 only when the
answer is yes.

### Step 1.1 — The pins

Create the circuit `add3`. Place four input pins on the west side,
top to bottom, and name them:

- **A8** (the digit's 8s bit)
- **A4** (the 4s bit)
- **A2** (the 2s bit)
- **A1** (the 1s bit)

Place four output pins on the east side, top to bottom: **S8, S4, S2,
S1** — same weights.

### Step 1.2 — The "5 or more" cluster (2 OR gates, 1 AND gate)

Call the cluster's output **GE5** (read it as "greater-or-equal 5").
It is built from the digit bits like this: a digit is 5 or more when
its 8s bit is set, **or** its 4s bit is set together with at least one
of its low bits.

1. Place a 2-input OR gate. Wire **A2** into its first input and
   **A1** into its second input. Call this signal **ANYLOW** — it is 1
   whenever the digit's low half is anything but 00.
2. Place a 2-input AND gate. Wire **A4** into its first input and
   **ANYLOW** into its second input. Call this signal **MID** — it is
   1 for digits 5, 6, 7 (4s bit set, low half nonzero).
3. Place a second 2-input OR gate. Wire **A8** into its first input
   and **MID** into its second input. Its output is **GE5**.

Check the cluster against the digits before you go on: GE5 must be 0
for 0–4 and 1 for 5–9. (4 is 0100: ANYLOW is 0, so MID is 0, and A8 is
0 — GE5 stays 0. 5 is 0101: ANYLOW is 1 and A4 is 1, so MID is 1 —
GE5 is 1. 9 is 1001: A8 alone turns GE5 on.)

### Step 1.3 — The adder chain (4 × fulladder_1bit)

Place four fulladder_1bit instances in a column, lowest bit at the
bottom. Name them in your head FA1 (1s), FA2 (2s), FA4 (4s), FA8 (8s).
Wire each one exactly like this:

- **FA1:** A pin ← **A1**. B pin ← **GE5**. Cin ← a **Ground**
  component (0). Its S goes to output pin **S1**. Its Cout goes to
  FA2's Cin.
- **FA2:** A pin ← **A2**. B pin ← **GE5** (the same GE5 wire — it
  fans out to both FA1 and FA2). Cin ← FA1's Cout. S → **S2**. Cout →
  FA3's Cin.
- **FA4:** A pin ← **A4**. B pin ← a **Ground** (0). Cin ← FA2's Cout.
  S → **S4**. Cout → FA8's Cin.
- **FA8:** A pin ← **A8**. B pin ← a **Ground** (0). Cin ← FA4's Cout.
  S → **S8**. Its Cout: **leave it bare.** The biggest sum this cell
  can ever make is 9 + 3 = 12, which fits in four bits, so that carry
  is always 0. A text label saying so is a kindness to future you.

Why this works: when GE5 is 0, both low B inputs are 0 and the chain
adds 0000 — the digit passes through. When GE5 is 1, the B inputs read
0011 (the two high Bs are grounded, the two low Bs are GE5) and the
chain adds exactly 3. The cluster from Step 1.2 is the whole decision;
the chain is just your adder doing what it already does.

### Step 1.4 — Prove add3 (do not skip this)

On a bench, put hand pins on A8–A1 and plain output pins (or four
LEDs) on S8–S1. Run all ten exams:

| In | Out | | In | Out |
| --- | --- | | --- | --- |
| 0 | 0 | | 5 | 8 |
| 1 | 1 | | 6 | 9 |
| 2 | 2 | | 7 | 10 |
| 3 | 3 | | 8 | 11 |
| 4 | 4 | | 9 | 12 |

Ten for ten, or stop and fix the cell. A wrong add3 makes the whole
staircase lie in ways that look exactly like wiring faults, so this
proof is what buys you trust in everything after it.

---

## Part 2 — The staircase

### Step 2.1 — Lay out the bench

New bench circuit. Sixteen input pins for the value, named **V15**
down to **V0** (V15 is the highest bit; it is consumed first). Twenty
output pins at the far right: five groups of four, one group per
digit, each group weighted 8, 4, 2, 1. Name them by their digit:
**TTH8 TTH4 TTH2 TTH1**, then TH, H, T, O the same way.

Everything on the 10px grid, drawn wires, no tunnels — house rules,
same as always.

### Step 2.2 — Place the add3 cells, exactly these positions

A cell sits in a row's column when the digit arriving at that column
*can* have reached 5. (Ones can reach 5 after only 3 bits have been
shifted in, so its cells start early. Ten-thousands can never reach 5
in 16 bits, so it gets none.) Place add3 instances, A pins facing
west, at exactly these row/column positions:

| Row | Cells in columns | Count |
| --- | --- | --- |
| O (ones) | 4 through 16 | 13 |
| T (tens) | 7 through 16 | 10 |
| H (hundreds) | 10 through 16 | 7 |
| TH (thousands) | 14 through 16 | 3 |
| TTH (ten-thousands) | none | 0 |

**33 instances total.** Count them when you finish placing. If your
count is not 33, stop — a missing or extra cell is a wrong answer
that still looks tidy.

### Step 2.3 — The one wiring rule (the shift), stated once

Every column boundary works the same way. Learn this one pattern and
you wire the whole staircase by repeating it.

At column *k*, each row has a **corrected digit**: the four bits
(S8, S4, S2, S1) coming out of that row's add3 cell — or, where the
row has no cell in column *k*, the four arriving wires themselves,
unchanged.

The four wires that **leave** column *k* for row *r* — they become
the A inputs of the next column (or the output pins, after column
16) — are:

- next **A8** ← this column's **S4** of row *r*
- next **A4** ← this column's **S2** of row *r*
- next **A2** ← this column's **S1** of row *r*
- next **A1** ← this column's **S8** of the **row below** *r* (the
  next lower digit). Two special cases: for the bottom row (O), next
  A1 ← **V(16−k)** — the next input bit. For the top row (TTH), there
  is no row above it, so nothing takes its A1 from below the table —
  TTH's A1 comes from TH's S8, like every other row.

And one loose end, stated so it never worries you: a column's **S8 of
the TTH row** has nowhere to go mid-staircase (it is the 20th bit of
the register, and a 16-bit input can never raise it — it is 0 at
every column until the outputs, where it is simply TTH's 8s output
bit). Leave it unwired at columns 1–15; wire it to TTH8 at the end.

That rule is the shift. Each digit's bits move one lane up, the top
bit of each digit crosses into the bottom of the next digit, and a
fresh input bit enters at the very bottom. You are drawing, in wires,
exactly the shift the converter does in ticks.

### Step 2.4 — Wire column 1

The digits arriving at column 1 are all zero — nothing has been
shifted in yet.

1. For every row, all four arriving wires are **Ground** (0).
2. No row has a cell in column 1, so every corrected digit is 0000.
3. Apply the shift rule: the wires leaving column 1 are 0 everywhere
   except the ones row's A1 wire, which is **V15**.

So column 1 is four short Ground-fed wire groups and one real wire.
After column 1, the ones digit reads V15 and everything else reads 0.

### Step 2.5 — Wire columns 2 and 3 the same way

No cells yet in any row (the earliest cell anywhere is ones,
column 4). At each boundary, apply the shift rule to the arriving
wires: lanes move up, O's S8 (still 0) feeds T's A1, and the new
input bit — **V14** at column 2's outgoing wires, **V13** at column
3's — enters at O's A1. The digits are still just the raw input bits
accumulating in the ones row; nothing can have reached 5 yet, which
is exactly why there are no cells here.

### Step 2.6 — Wire column 4: the first cell

Column 4 is where the staircase starts earning its name.

1. Place the shift wiring for columns 1–3 first (Steps 2.4–2.5), so
   the ones digit arriving at column 4 is the first three input bits
   as a small number, 0–7.
2. The ones row's add3 cell in column 4 takes that arriving digit on
   its A pins. If the three bits made 5, 6, or 7, the cell puts out
   8, 9, or 10; otherwise it passes the digit through.
3. All other rows in column 4: no cells, wires pass through.
4. Apply the shift rule to column 4's corrected digits. The new bit
   entering O's A1 is **V12**. Note what the cell bought: if ones was
   corrected to 8, 9, or 10, its S8 is 1, and that 1 crosses into the
   tens row's A1 — a correct decimal carry, produced by wiring.

### Step 2.7 — Wire the rest, column by column

Repeat the same two moves for every remaining column, 5 through 16:

1. **Correct:** each row that has a cell in this column (per the
   table in Step 2.2) takes its arriving digit through the cell.
   Rows without a cell pass their four wires straight through the
   column, unchanged.
2. **Shift:** apply the rule from Step 2.3 at the boundary. The input
   bit entering O's A1 at column *k*'s outgoing wires is **V(16−k)**:
   column 5 takes V11, column 6 takes V10, and so on down to column
   16, which takes **V0**, the last bit.

After column 16's shift, the outgoing wires land on the output pins:
each row's four outgoing wires (in A8, A4, A2, A1 order) are that
digit's 8, 4, 2, 1 output pins. Wire them straight across, same
order, no crossing.

**Placement tip:** keep a strict column pitch — every column the same
width, cells in a row at the same height in every column. The shift
wiring at each boundary is then the same little diagonal pattern,
copied fifteen times, and a boundary that looks different from its
neighbours is a boundary to re-check.

---

## Part 3 — Bench exams

Put the value on V15–V0 with hand pins, read the five digits off the
output pins (or borrow five bin2dec decoders and displays from main
if you want it in lights).

### Step 3.1 — Final exams

| V | Digits out |
| --- | --- |
| 0 | 00000 |
| 13 | 00013 |
| 100 | 00100 |
| 143 | 00143 |
| 255 | 00255 |
| 9999 | 09999 |
| 10000 | 10000 |
| 32768 | 32768 |
| 65025 | 65025 |
| 65535 | 65535 |

### Step 3.2 — Probe tables (for checking mid-staircase)

The digits on the wires **leaving** each column are fully determined.
If a final exam fails, probe these: the first column whose reading
disagrees with the table is the column with the fault, and the fault
is in that column's cells or its boundary wiring.

**V = 13** (only the last four columns do anything):

| Leaving column | TTH | TH | H | T | O |
| --- | --- | --- | --- | --- | --- |
| 13 | 0 | 0 | 0 | 0 | 1 |
| 14 | 0 | 0 | 0 | 0 | 3 |
| 15 | 0 | 0 | 0 | 0 | 6 |
| 16 | 0 | 0 | 0 | 1 | 3 |

Read the 13 exam the way the machine lives it: the ones digit reaches
6 at column 15; at column 16 the cell corrects it to 9 before the
shift, and the shift carries its top bit into tens — 1 and 3.

**V = 255:**

| Leaving column | TTH | TH | H | T | O |
| --- | --- | --- | --- | --- | --- |
| 9 | 0 | 0 | 0 | 0 | 1 |
| 10 | 0 | 0 | 0 | 0 | 3 |
| 11 | 0 | 0 | 0 | 0 | 7 |
| 12 | 0 | 0 | 0 | 1 | 5 |
| 13 | 0 | 0 | 0 | 3 | 1 |
| 14 | 0 | 0 | 0 | 6 | 3 |
| 15 | 0 | 0 | 1 | 2 | 7 |
| 16 | 0 | 0 | 2 | 5 | 5 |

**V = 65025** (the full staircase at work — every row's cells fire):

| Leaving column | TTH | TH | H | T | O |
| --- | --- | --- | --- | --- | --- |
| 1 | 0 | 0 | 0 | 0 | 1 |
| 2 | 0 | 0 | 0 | 0 | 3 |
| 3 | 0 | 0 | 0 | 0 | 7 |
| 4 | 0 | 0 | 0 | 1 | 5 |
| 5 | 0 | 0 | 0 | 3 | 1 |
| 6 | 0 | 0 | 0 | 6 | 3 |
| 7 | 0 | 0 | 1 | 2 | 7 |
| 8 | 0 | 0 | 2 | 5 | 4 |
| 9 | 0 | 0 | 5 | 0 | 8 |
| 10 | 0 | 1 | 0 | 1 | 6 |
| 11 | 0 | 2 | 0 | 3 | 2 |
| 12 | 0 | 4 | 0 | 6 | 4 |
| 13 | 0 | 8 | 1 | 2 | 8 |
| 14 | 1 | 6 | 2 | 5 | 6 |
| 15 | 3 | 2 | 5 | 1 | 2 |
| 16 | 6 | 5 | 0 | 2 | 5 |

### Step 3.3 — If an exam fails

- **One digit wrong, others right:** the fault is in that digit's row
  — one cell, or one boundary's lane wiring. Use the probe tables to
  find the first column where that row goes wrong.
- **Wrong only above a certain value:** a cell missing where the
  table in Step 2.2 says one belongs (the digit outgrew the cells
  below that value and lies from there up). Recount the row.
- **Everything wrong from an early column:** suspect a V bit landing
  in the wrong column — the V fan-in is the one place a single
  misplaced wire corrupts every value while leaving the wiring
  looking plausible. Check V(16−k) against each column, one by one.

---

## What this proves, and what comes next

A passing staircase proves the combinational whole-number path: five
digits, instant, no sequencer, no ticks. It is the heart of
display52's display, and it does the converter's job by entirely
different means.

After this: step 2 is frac_digit (remainder × 10, then four trial
subtractions against divisor × 8, × 4, × 2, × 1 — the digit is the
four FIT signals), and step 3 is save_divide (9 flip-flops latching
the DIV flag and the divisor at LOAD_RES, so a later entry can't
change how an old result reads). Those get their own sheets when you
reach them.
