# frac_gen, described in chunks

You asked for this one in chunks, so each section is one cluster, in the order you'd meet it walking the circuit left to right, top to bottom. Short version first: **frac_gen makes the two fraction digits.** It takes the divider's remainder, multiplies it by 10, subtracts the divisor over and over while counting, and the count is the tenths digit. Then it takes what's left, does it again, and that's the hundredths digit. 45 ÷ 6 gives remainder 3, 3 × 10 = 30, 30 minus 6 five times = .50, and the second pass gives .00 — so the displays read 7.50. It only runs when the job is DIV and the divisor isn't zero; anything else leaves the fraction at .00.

Words used below, defined once: **FF** = one of your d_ff_nand flip-flops, a one-bit memory cell. **OP** = the job chosen (00 ADD, 01 SUB, 10 MUL, 11 DIV). **GE** = "greater or equal", the carry-out of the adder: 1 means the subtraction didn't go below zero. **R12** = the 12-bit working register that holds the number being worked on. **CNT** = the 4-bit counter that counts subtractions — that count *is* the digit.

## Chunk 1 — The 31 flip-flops, in five groups

There are 31 d_ff_nand cells, and they fall into five groups by job, not by where they sit:

- **7 in the state ring** across the top (y=250): IDLE, LX1, SUB1, L1, C2, SUB2, L2. These are the machine's steps — one lit at a time, the ring walks through them.
- **12 in the working register R12** (y=1250): RQ0–RQ11. This holds the number being worked on.
- **4 in the counter** (y=1560): CNT0–CNT3. This counts subtractions.
- **4 in the tenths latch F1** (y=400): FQ1_0–FQ1_3. Holds the tenths digit once it's counted.
- **4 in the hundredths latch F2** (y=600): FQ2_0–FQ2_3. Holds the hundredths digit.

Your count was right, and your "two groups of 16" is nearly exact: the bottom half is exactly 16 (12 register + 4 counter), and the top half is 15 (7 ring + 4 + 4 latches). The bottom 16 is the group you described — each flip-flop there is fed by two AND gates and an OR gate, laid out one column per bit, bit 0 on the left, bit 11 on the right.

## Chunk 2 — The pins: what comes in, what goes out

Left edge, top to bottom: SYS_CLK, CLEAR, LOAD_RES, OP0, OP1, then REM0–REM7 (the divider's remainder), then DIV0–DIV7 (the divisor). Right edge: F1_8, F1_4, F1_2, F1_1 (tenths digit, as four bits) and F2_8, F2_4, F2_2, F2_1 (hundredths). Everything else in the circuit is built from these.

## Chunk 3 — The door: should we run at all?

Top-left corner. Three questions have to all answer yes before anything starts:

- **ISDIV** is an AND of OP1 and OP0 — it is 1 only when the job is DIV (OP = 11).
- **DIVNZ** is an OR of all eight divisor bits, built from two 4-input ORs (DNZ1 for DIV0–3, DNZ2 for DIV4–7) — it is 1 only when the divisor isn't zero.
- **START** is a 3-input AND of LOAD_RES, ISDIV, and DIVNZ. It fires for exactly one clock tick when main pulses LOAD_RES for a real division.

**NSTART** is just NOT START, used by the ring to stay put when there's nothing to do. **CLRN** is NOT CLEAR, and it feeds the IDLE flip-flop's preset (pre): while CLEAR is up, CLRN is 0, and since pre is active-low, that pins IDLE at 1. Every other flip-flop has its preset tied to a bare Constant 1 (parked) and its clear tied to CLEAR.

## Chunk 4 — The clock: everything moves on the falling edge

One NOT gate at (400,150) inverts SYS_CLK into **NCLK**, and every flip-flop in here clocks from NCLK. So all 31 cells capture on the **falling** edge of SYS_CLK — same as the rest of the machine. One clock bus, one spine at x=440, drops down to every cell's clk pin.

## Chunk 5 — The state ring: seven steps, one lit at a time

Seven flip-flops in a row at y=250, IDLE at x=800, then LX1, SUB1, L1, C2, SUB2, L2, each 180 apart. Above each one, at y=140, sits its D gate — the little piece of logic that decides when that step turns on next tick:

- **IDLE** turns on when the last step (L2) finishes, or when IDLE is already lit and START is *not* firing. Its D is an OR of PH_L2 and (PH_IDLE AND NSTART).
- **LX1** turns on when IDLE is lit and START fires.
- **SUB1** turns on when LX1 is lit, or when SUB1 is already lit and GE is still 1 — it holds there, subtracting, until GE drops.
- **L1** turns on when SUB1 is lit and GE is 0 (NGE) — the subtraction run is over.
- **C2** turns on straight from L1 — no gate, its D is just PH_L1. One quiet tick (the counter clears here); the ×10 of the leftover for the second pass already happened during L1, while the latch was taking the count.
- **SUB2** turns on when C2 is lit, or holds while GE is 1 — same pattern as SUB1, second pass.
- **L2** turns on when SUB2 is lit and GE is 0. Then the ring falls back to IDLE.

So the whole job is: load, subtract until it goes negative, latch the count, shift the leftover over, subtract again, latch the count, rest.

## Chunk 6 — The traffic signals: one cluster that turns steps into enables

Middle-left, around y=420–620, a cluster of small gates turns "which step is lit" into the enable signals the rest of the circuit uses. Each one is just a named combination:

- **LX** = LX1 OR L1 — "we're in a load step" (load the register with a ×10 value).
- **SB** = SUB1 OR SUB2 — "we're in a subtract step".
- **SBGE** = SB AND GE — "subtracting, and the result is still non-negative". This is the one that actually lets the register load a new subtraction result. (An earlier draft of this circuit fed it the wrong signal here — it got LX instead of SB, and the register never loaded. The fix is one wire; the sim battery caught it.)
- **EN** = LX OR SBGE — "load the register this tick", either with a ×10 value or with a fresh subtraction.
- **NEN** = NOT EN — used by the hold gates, so the register keeps its value when EN is off.
- **NSUB** = NOT SB — "we're *not* subtracting", used to pick the ×10 path through the adder.
- **NLX1** = NOT LX1 — "not the first load", used to pick the register (not the remainder) as the source.
- **CLRCNT** = LX1 OR C2 OR CLEAR — clears the counter at the start of each pass.
- **CLRF** = CLEAR OR LX1 OR LOAD_RES — clears both digit latches when a new job starts.
- **CNTEN** = SB AND GE — "count this subtraction" (same two signals as SBGE, different gate).
- **NCNTEN** = NOT CNTEN — "hold the counter".
- **NL1**, **NL2** = NOT L1, NOT L2 — "not the latch moment", used by the digit latches to hold their value.

## Chunk 7 — The source picker: remainder, or the register?

Eight columns, x=500 to x=1550, one per remainder bit. Each column has three gates:

- **SRCA** is an AND of PH_LX1 and REM — open only on the very first load, when the source is the fresh remainder.
- **SRCB** is an AND of NLX1 and RQ — open on every other load, when the source is the register's own leftover.
- **SRC** is an OR of the two — the chosen source bit.

Below them, one NOT per bit: **NDIV** = NOT DIV, the divisor flipped bit by bit, because the adder subtracts by adding the flipped divisor plus one. (There's also a tunnel pair at the cell end feeding the shift feeds for the ×10 path — bits 8, 9, 10 have no source, so they read Ground, which is 0.)

## Chunk 8 — The adder-input muxes: ×10 or subtract?

Two rows of six columns (x=500–1250, y=900 and y=1030), one column per adder bit, 12 bits total. Each column is the same six-gate pattern:

- **AAX** picks the ×10 path for the A input: SRC shifted left 3 (that's the ×8 part).
- **AAS** picks the subtract path for the A input: the register bit RQ, gated by SB.
- **AA** is an OR of the two — the adder's A input for that bit.
- **ABX** picks the ×10 path for the B input: SRC shifted left 1 (the ×2 part).
- **ABS** picks the subtract path for the B input: the flipped divisor bit NDIV, gated by SB (bits 8–11 use a Constant 1, since the divisor is only 8 bits).
- **AB** is an OR of the two — the adder's B input.

So in a load step (SB = 0): A = source shifted left 3, B = source shifted left 1, and the adder adds them — that's source × 10. In a subtract step (SB = 1): A = register, B = flipped divisor, and with carry-in = 1 the adder does register − divisor. Same adder, two jobs, chosen by which ANDs are open.

## Chunk 9 — The 12-bit adder and GE

One adder12 subcircuit at (2400,885), on the right. Its carry-in is SB (1 when subtracting, 0 when multiplying by 10). Its 12 sum outputs are AS0–AS11, and its carry-out is **GE** — 1 when the result didn't go below zero, 0 when it did. GE is the signal the ring watches to know when a subtraction run is finished, and the signal SBGE and CNTEN use to allow a load or a count.

## Chunk 10 — The working register R12: the pattern you spotted

Twelve columns, x=500 to x=2150, one per bit, bit 0 on the left. This is the group you described — each column is the same three gates feeding one flip-flop at y=1250:

- **RLD** is an AND of EN and the adder sum AS — "load the new result".
- **RHD** is an AND of NEN and the register's own bit RQ — "hold what you have".
- **DR** is an OR of the two — the flip-flop's D input. Exactly one of the two ANDs can be open at a time, so D is either the new sum or the old value, never both, never neither.

The flip-flops' clear is CLEAR, preset parked at 1. After a load step, R12 holds the ×10 value. After each subtract tick, it holds the new difference. It is the only thing in the circuit that holds a 12-bit number — everything else counts or latches.

## Chunk 11 — The counter: the digit itself

Four columns, x=500 to x=950, one per counter bit. Each column is four gates feeding one flip-flop at y=1560:

- **CTX** is an XOR of the counter bit and its carry-in — the toggle bit. (Carry-in is 1 for bit 0, CNT0 for bit 1, and TG2/TG3 — ANDs of the lower bits — for bits 2 and 3.)
- **CTA** is an AND of CNTEN and CTX — "count up by one".
- **CTB** is an AND of NCNTEN and the counter bit — "hold".
- **DC** is an OR of the two — the flip-flop's D input. Same load-or-hold pattern as the register, one bit wider in the middle.

The counter's clear is CLRCNT, so it zeroes at the start of each pass. It counts one per subtraction tick. When the run ends, its value *is* the digit — 5 subtractions means the digit is 5.

## Chunk 12 — The two digit latches: catching the count

Eight columns at x=1900–2350, four for tenths (y=400) and four for hundredths (y=600). Each column is the same three-gate pattern you spotted — two ANDs and an OR into each flip-flop:

- **F1A / F2A** is an AND of the latch moment (PH_L1 for tenths, PH_L2 for hundredths) and the counter bit — "take the count now".
- **F1B / F2B** is an AND of NOT the latch moment (NL1 / NL2) and the latch's own bit — "hold what you have".
- **DF1 / DF2** is an OR of the two — the flip-flop's D input.

Clear is CLRF, so both latches zero when a new job starts. The flip-flops' Q outputs drive the output pins directly: F1_8 = FQ1_3, F1_4 = FQ1_2, F1_2 = FQ1_1, F1_1 = FQ1_0, and the same for F2.

## Chunk 13 — One division, walked through: 45 ÷ 6

Main has already done the division: quotient 7 is in the result register, remainder 3 is on REM, divisor 6 is on DIV, and LOAD_RES pulses.

1. **IDLE, START fires.** LOAD_RES, ISDIV (OP = 11), and DIVNZ (6 ≠ 0) are all 1, so START = 1 for one tick. The ring moves IDLE → LX1.
2. **LX1.** LX = 1, so EN = 1 and the register loads. Source is the remainder (SRCA open, SRCB closed): A = 3 shifted left 3 = 24, B = 3 shifted left 1 = 6, the adder gives 30. R12 = 30. The counter clears (CLRCNT). The ring moves to SUB1.
3. **SUB1, tick 1.** SB = 1, so the adder does R12 − DIV: 30 − 6 = 24, GE = 1. SBGE = 1, so EN = 1 and R12 loads 24. CNTEN = 1, so the counter goes 0 → 1. GE still 1, so SUB1 holds.
4. **SUB1, ticks 2–5.** 24 → 18 → 12 → 6 → 0. Counter climbs to 5. On the tick that gives 0, GE is still 1 (0 is not below zero), so it loads and counts.
5. **SUB1, tick 6.** 0 − 6 = −6, GE = 0. Nothing loads, nothing counts. The ring moves SUB1 → L1.
6. **L1.** Two things happen on the same tick. The counter reads 5 and the tenths latch takes it: F1 = 5. *And* because LX is 1 during L1, the register loads the ×10 of its own leftover at the same time: the source picker is now taking RQ (not the remainder), so the adder does 0 × 10 = 0, and R12 loads 0. That quiet ×10 during the latch step is how the second pass gets its starting number — there's no separate load step for it. The ring moves L1 → C2.
7. **C2.** One quiet tick while the counter clears (CLRCNT fires here). The ring moves C2 → SUB2. (The leftover in R12 is 0, since the last subtraction landed exactly on 0, and the ×10 of 0 is 0.)
8. **SUB2, tick 1.** Subtracting straight away from the ×10'd leftover: 0 − 6 goes below zero immediately, GE = 0, nothing loads, nothing counts. The ring moves SUB2 → L2.
9. **L2.** The counter reads 0 and the hundredths latch takes it: F2 = 0. The ring falls back to IDLE. The displays read 7.50.

If the divisor had been zero, DIVNZ would be 0, START would never fire, and the latches would stay cleared — .00. If the job weren't DIV, ISDIV would be 0, same result.

## Chunk 14 — How to read it on screen

Top row is the brain: door at the far left, the ring across the top, the traffic signals just below it. Middle is the arithmetic: source picker at y=700–840, the adder muxes at y=900–1160, the adder itself at the far right. Bottom is the memory: the register at y=1250, the counter at y=1560, and the two digit latches up on the right at y=400 and y=600, next to the outputs. Signals flow left to right and top to bottom, the same as your circuits. The dense part is the middle — the mux rows interleave on 5-pixel offsets because two rows of twelve columns have to share the same space, and the long horizontal buses (clock at y=820, clear at y=880, SB/NSUB down the west side) cross everything. If a wire looks like it touches something it shouldn't, check the audit: every net in here was verified point by point, and the sim battery (10 divisions, divide-by-zero, non-division, back-to-back) passes.
