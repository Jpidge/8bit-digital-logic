# SAP-1 Step 2 — The ALU (add and subtract)

_Verified 2026-12-03: the ALU design was built in scratch and run in real Logisim v5.0.0 two ways. Standalone battery, 9 / 9: add, subtract both directions, overflow wrap with carry, 0 − 0, A − A, and the bus floating while the enable is down. System battery, 31 / 31, using your actual reg_a and reg_b boxes (with the VAL pins added) on the bus: entry loads, add onto the bus, subtract onto the bus, the result loaded into B, overflow, and A − A. Your registers needed no changes for this step beyond the VAL pins you already added._

## What this step adds

Step 1 built the road and two registers that can talk on it. This step builds the first thing that *computes*: a box that always watches A and B through their VAL pins, adds them or subtracts them, and can put the answer on the bus when told. One new idea does the heavy lifting: subtraction is addition wearing a disguise, and the disguise is one bank of XOR gates plus the carry-in.

## New words

- **Ones' complement** — a value with every bit flipped: 0s become 1s, 1s become 0s. Flipping 00010001 (17) gives 11101110 (238). Note that 17 + 238 = 255: a value and its flip always sum to all-ones.
- **Two's complement** — the flip plus one. 17 flipped and incremented is 239, and 239 behaves exactly like −17 in 8-bit arithmetic: 42 + 239 = 281, which wraps past 255 to 25, and 42 − 17 = 25. This is how the machine subtracts without a subtractor.
- **Borrow** — what subtraction calls a carry that didn't happen. On a subtract, the carry pin reads 1 when the subtraction came out clean (A ≥ B) and 0 when it had to borrow (A < B, answer wrapped). Same pin, two readings; the operation tells you which.

## The box

One new subcircuit, named **alu**. Its face follows the register convention: plain role names inside the box, identity in the lines outside.

| Pin | Width | Direction | Job |
|---|---|---|---|
| a_in | 8 | in | A's stored value, wired straight from A's VAL pin |
| b_in | 8 | in | B's stored value, wired straight from B's VAL pin |
| sub | 1 | in | 0 = add, 1 = subtract |
| enable | 1 | in | Opens the output buffer onto the bus |
| bus_out | 8 | out | The answer, through the controlled buffer |
| carry | 1 | out | The adder chain's final carry-out, always on |

The VAL feeds are plain wires with no enables and no buffers. The ALU is a listener at the window, never a talker on those lines; it only talks when its own enable opens bus_out.

## Inside the box

Parts:

- 2 × **Splitter** (fanout 8) — one fans a_in out to single bits, one fans b_in out
- 8 × **XOR Gate** — the flip bank, one per B bit
- 8 × **FullAdder** — your own cell from the calculator work (A, B, Cin in; S, Cout out), chained into an 8-bit adder
- 1 × **Splitter** as combiner — gathers the eight S bits back into one 8-bit value, same reversed bit setting as your register combiners (bit0 = 7 … bit7 = 0 if your S bits land in the same order theirs do; check against your own combiner and match it)
- 1 × **Controlled Buffer** (width 8) — between the combiner trunk and bus_out, exactly like the one in each register

Layout, in words: a_in's splitter at the top west, b_in's splitter below it. Eight adder rows running east, bit 0 at the top, bit 7 at the bottom, matching how your register cells stack. The flip bank stands between b_in's splitter and the adders' B inputs. The combiner and buffer sit at the east end where the S bits gather. SUB runs down one column and touches every XOR gate and the first carry-in. Leave yourself the same breathing room your registers have; nothing in this box needs to be tight.

Connections, per bit k (0 = top row, 7 = bottom row):

1. a_in splitter end k → FullAdder k's **A** input. A goes in untouched, always.
2. b_in splitter end k → XOR gate k's first input.
3. **sub** → XOR gate k's second input. One SUB line feeds all eight XOR gates.
4. XOR gate k's output → FullAdder k's **B** input. This is B, flipped when SUB is up and plain when it isn't — call it B′.
5. FullAdder k's **Cout** → FullAdder k+1's **Cin**, for k = 0 to 6. One wire each, a chain running down the rows.
6. **sub** → FullAdder 0's **Cin**. The same SUB line, second job (see below).
7. FullAdder k's **S** → combiner end for bit k.
8. FullAdder 7's **Cout** → the **carry** pin. The chain's last word.
9. Combiner trunk → buffer input; **enable** → buffer control; buffer output → **bus_out**.

## Why SUB does two jobs

With SUB down, each XOR passes its B bit through unchanged (bit ⊕ 0 = the bit), and carry-in starts at 0: the chain computes A + B + 0.

With SUB up, each XOR flips its B bit (bit ⊕ 1 = the flip), so the chain receives ones' complement B — and carry-in starts at 1, adding the plus-one that turns the flip into two's complement. The chain still only ever adds: A + flipped-B + 1, which is A − B. One control line, two duties, and both are needed; flip without the +1 is off by one on every subtraction.

This is also why the flip bank sits on B and not on A: subtraction isn't symmetric, and the machine always computes A − B, never B − A. (Your calculator's adder already worked this way — its SUBTRACT hand pin drove the carry-in directly. The new part here is the XOR bank automating the flip that the calculator's panel handled by how you set the entry.)

## Hookup in main

- **val** of reg_a → **a_in** of alu. **val** of reg_b → **b_in**. Plain 8-bit wires.
- **bus_out** of alu → the bus spine, same as the registers' drops.
- **carry** → leave it as a pin on the box face for now; in main, run it to a probe or an LED so you can watch it during the exams. It earns a real job later, when the flags register arrives with the control unit.
- Two new hand pins: **SUB** → alu sub, **ALU_EN** → alu enable.

The one-talker rule grows: the bus now has four possible talkers — entry, A, B, and the ALU. Still exactly one enable up at a time.

## Exams

Run them in order. "Tick LOAD_B" means your usual procedure: LOAD_B up with the value on the bus, SYS_CLK up then down, LOAD_B down.

**Exam 1 — The window works.** Load A = 42 from entry, then B = 17. Drop every enable.
*Pass:* the bus floats, and both registers read back their values through their enables. Nothing new to see yet — the proof is exam 2 working with A_EN and B_EN down the whole time.

**Exam 2 — Add.** Raise ALU_EN, SUB down.
*Pass:* the bus reads 59 (00111011), carry 0. The ALU produced this from the VAL feeds alone; neither register ever spoke.

**Exam 3 — Subtract.** Keep ALU_EN up, raise SUB.
*Pass:* the bus reads 25 (00011001), carry 1 — no borrow, the subtraction came out clean.

**Exam 4 — The first computation cycle.** Keep SUB and ALU_EN up. Tick LOAD_B. Then drop ALU_EN and LOAD_B.
*Pass:* B reads back 25 through B_EN, A still holds 42. A value has now been computed and stored: the machine did arithmetic and kept the result.

**Exam 5 — Overflow.** Load A = 255, B = 1. ALU_EN up, SUB down.
*Pass:* the bus reads 0 and carry reads 1. The true answer, 256, doesn't fit in 8 bits; the carry pin is the ninth bit that fell off the end.

**Exam 6 — Borrow.** Load A = 17, B = 42. ALU_EN up, SUB up.
*Pass:* the bus reads 231 (11100111) and carry reads 0. 231 is −25 wrapped into 8 bits (256 − 25), and carry 0 is the borrow flagging that the answer wrapped.

## Bench notes

1. **The chase.** B feeds the ALU through VAL, so during exam 4 the moment B takes the 25, the bus answer changes to 42 − 25 = 17, and if the clock were still high with LOAD_B up it would chase its own tail. Your cells grab the value as the clock falls, so use the discipline you already have: LOAD_B up, SYS_CLK up then down in one motion, LOAD_B down. The scratch battery lands B = 25 cleanly this way. When the control unit arrives it will pulse each load for exactly one step and this stops being a thing you manage by hand.
2. **Carry means two things.** Adding: 1 means the sum overflowed 8 bits. Subtracting: 1 means no borrow, 0 means borrowed. Exams 5 and 6 are the pair that teaches your eye the difference.
3. **The library Adder.** Logisim's Arithmetic library has a ready-made Adder component, and the scratch proof of this design used the identical logic. Your own FullAdder chain is the build here — you already proved an 8-bit adder in the calculator, and this box is that chain with the flip bank in front of it. Nothing new to learn inside the adder; the new machinery is all around it.
