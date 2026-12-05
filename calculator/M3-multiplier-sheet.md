# M3 Multiplier — Build Sheet (2026-11-22)

Exam: **13 × 11 = 143**. Boss test: **255 × 255 = 65025**.
Design source: SPEC.md §6, with ONE correction (see "The carry" below).

## The mechanism

Three registers:

- **M** — the multiplicand (= A). Loaded once, never changes during the run.
- **Q** — the multiplier (= B), the bottom section of the pair. Its bits are consumed one per cycle, lowest first.
- **P_high** — the top half of the growing product, the top section of the pair. Starts at 0.

P_high and Q sit side by side as **one 16-bit shift register** (P_high : Q)
that shifts **right**. One cycle, repeated 8 times, all in a single clock tick:

1. Form T = P_high + (M if Q's lowest bit is 1, else 0) — a 9-bit result.
2. The whole pair shifts right through T: the carry bit of T enters P_high's
   top, T's bits fill the rest of P_high, T's lowest bit crosses into Q's top,
   Q's lowest bit falls off the end (it was just spent).

After 8 cycles, (P_high : Q) holds the full 16-bit product.

**Names (agreed 2026-11-22):** P and Q are the two section names of the
16-cell pair — P on top, Q on the bottom (Q's outputs are Q0–Q7). A
flip-flop's stored-bit output is called its **flip-flop output**, never its
"Q pin" — the two Q's collided and cost us a round of confusion.

The conditional add is one bank of 8 AND gates on the adder's B input:
B_i = M_i AND Q[0]. Q[0] is the bottom cell of the Q section — the bit about
to fall off the end. Q[0] = 1 → the adder sees M. Q[0] = 0 → the adder sees 0
and P_high passes through unchanged. Your fa8b does the adding.

## The carry — SPEC CORRECTION (flagged 2026-11-22)

SPEC §6 says "a 0 enters at the top of P." That is wrong whenever
P_high + M overflows 8 bits, and the overflow bit is real product data.
Verified by exhaustive simulation of both variants (all 65,536 pairs):

- Carry wired in (serial-in = the adder's C8): **0 wrong pairs.**
  13×11 = 143, 255×255 = 65025.
- Spec-literal (0 enters top, carry dropped): 22,962 wrong pairs.
  13×11 still gives 143 — but 255×255 gives **1**.

So: the bit that enters P_high's top on each shift is the adder's **C8**,
not ground. When Q[0] = 0 the adder is adding 0, so C8 is 0 automatically —
the one wire is correct in both cases. The exam cannot catch this mistake;
the boss test can. Wire C8.

## The exam trace — 13 × 11 (M = 00001101)

| Cycle | Q[0] | T = P_high + (M or 0) | P_high : Q after the shift |
|-------|------|------------------------|-----------------------------|
| start | — | — | 00000000 : 00001011 |
| 1 | 1 | 0 + 13 = 000001101 | 00000110 : 10000101 |
| 2 | 1 | 6 + 13 = 000010011 | 00001001 : 11000010 |
| 3 | 0 | 9 + 0 = 000001001 | 00000100 : 11100001 |
| 4 | 1 | 4 + 13 = 000100001 | 00001000 : 11110000 |
| 5 | 0 | 8 | 00000100 : 01111000 |
| 6 | 0 | 4 | 00000010 : 00111100 |
| 7 | 0 | 2 | 00000001 : 00011110 |
| 8 | 0 | 1 | 00000000 : 10001111 |

Final: 00000000 10001111 = **143** ✓. (The carry never fires in the exam —
that's the trap. It fires constantly in 255 × 255.)

## Build order

1. **The shift pair alone.** Sixteen of your cells (d_ff_nand + mode gates)
   wired as one right-shifting register with two modes: LOAD (P_high ← 0,
   Q ← B pins) and RUN (the fused shift step, serial-in from a pin for now).
   Bench: load Q = 10101010, run 8 ticks, watch the bits march right and
   fall off the end; P_high stays 0 with serial-in grounded.
2. **The conditional add.** The AND bank (B_i = M_i · Q[0]) + your fa8b
   across P_high. Rewire the pair's RUN-mode data so each P_high cell takes
   its D from the adder's output bits (offset by one — the shift happens
   *through* the adder), Q's top cell takes T's lowest bit, and P_high's
   top cell takes C8. Bench by hand-stepping the exam trace above.
   **PASSED 2026-11-22: hand-ticked exam, final P:Q = 00000000:10001111
   = 143 ✓. BOSS TEST PASSED 2026-11-22, verified from the timing
   waveform: final P = 11111110, Q = 00000001 (65025) ✓; C8out rises
   after tick 1 and P7 sets at tick 2 — the c8in carry path is PROVEN.
   (Rowan briefly recorded the boss as passed early on a misread
   message and corrected it the same day; this pass is the real one,
   read off the chronogram.)**
3. **The run control.** Your counter + valve + NOT again, third time:
   count the cycles, done = decode 8 (c3·¬c2·¬c1·¬c0), valve shuts itself.
   New pin names in your style: LOAD_MUL, RUN_MUL.
   **Step-3 wiring map (expanded 2026-11-22):**
   - Valve = the converter's 3-input AND again: SYS_CLK · RUN_MUL · ¬done.
   - Gated clock feeds exactly two things: mul_shift's clk and the
     counter's clk. (m_register doesn't need it — load is low during the
     run, so it holds either way.)
   - done = decode 8 off the counter: c3 · ¬c2 · ¬c1 · ¬c0. Same decode
     gate as the converter's 9, with c0 NOTted instead of direct. When
     the counter reaches 8, done rises, the valve shuts, the counter
     parks at 8 (its own clock is the gated one), done stays up, the
     valve stays shut. Self-stopping, no latch needed.
   - Load phase (valve is shut, so the load tick needs its own road):
     register clock = (SYS_CLK · LOAD_MUL) OR (gated clock). LOAD_MUL
     drives both load pins (mul_shift's and m_register's), so one tick
     loads the pair and M together. The counter's clock comes only from
     the valve, so it never counts the load tick.
   - Counter clr ties to the same clear pin as everything else — a
     clear before each run puts the counter at 0 and drops done.
   - mul_shift's run pin = RUN_MUL, plain. It stays high after done;
     harmless, because the clock is what's cut.
   - GO sequence: set In + M pins → pulse clear → LOAD_MUL high, one
     clock tick, LOAD_MUL low → RUN_MUL high and let SYS_CLK run →
     eight ticks pass, valve shuts itself, P:Q holds the product.
   - Proof: 13×11 hands-free → 00000000:10001111, counter parked at 8.
     Then 255×255 hands-free → 11111110:00000001.
   - **Build status 2026-11-22 ~19:48 CT:** John wired counter4b + valve +
     decode + load-road AND/OR onto the bench. Fault 1: the clock OR's
     top input was bare (LOAD AND's output stopped just short of it) —
     fixed by landing it on the input pin. Fault 2 (found by the load
     test, traced by John himself): the counter was clocked off the OR's
     output, so it drank the load tick (0001 with LOAD high, RUN low) —
     fixed by moving the counter's clock tap to the valve's output,
     between valve and OR. Fault 3 (first automated run, read off the
     timing waveform): the machine self-stops, but parks at **1001 (9),
     not 1000 (8)** — the decode gate is decoding 9, not 8: c0 is direct
     instead of negated (the converter's decode-9 gate carried over).
     Fix: c0 through a NOT bubble like c2/c1 → done = c3·¬c2·¬c1·¬c0.
     Why the two machines differ: the converter's counter drinks the
     load tick through the same valve (tick 1 = load, ticks 2–9 = eight
     shifts, park at 9); the multiplier's counter never sees the load
     tick (separate load road), so it must stop at 8. **STEP 3 PASSED
     2026-11-22 ~19:52 CT: John confirmed the c0 diagnosis, added the
     NOT bubble, and reports it working — counter parks at 8, valve
     self-shuts, hands-free. M3 is functionally complete on the bench.**
4. **Exams.** 13×11 = 143 first. Then ×0 (anything × 0 = 0), ×1
   (Q = 00000001: one add, seven plain shifts), and the boss:
   255×255 = 65025 = 11111110 00000001.

## Step 2 — explicit pin routing (added 2026-11-22, at John's request)

The M register circuit is named **m_register** (renamed from m_shift
2026-11-22 — it is a buffer, not a shifter).

**fa8b S outputs → into mul_shift, offset by one** (these land on the
cells' RUN-mode inputs inside mul_shift, so S7–S0 need their own pins
into the box — they cannot ride the In pins, which are busy carrying
the multiplier on the load tick):

| fa8b output | lands on |
|---|---|
| C8 | future_ac pin (P7's shift input) — wired |
| S7 | P6's shift input |
| S6 | P5's shift input |
| S5 | P4's shift input |
| S4 | P3's shift input |
| S3 | P2's shift input |
| S2 | P1's shift input |
| S1 | P0's shift input |
| S0 | Q7's shift input (top cell of the Q section) |

Q6–Q0 take no S wire — they keep the plain chain, each from the
flip-flop output of the cell above it. Old Q0 falls off the end, spent.

**mul_shift Q outputs:** only Q0 leaves the box — it fans out to all
eight AND gates (their second inputs). Q1–Q7 go nowhere for now;
they are the low half of the product forming (probes only).

**mul_shift In7–In0:** the multiplier, at load time only. Exam:
In = 00001011 (11), loaded into the Q section on the load tick while
P clears to 0.

## Parts from your own bin

- d_ff_nand cells + your load/shift/hold cell pattern (4th design in the family)
- fa8b (drop in your own chip; the final machine shares one adder under M7
  arbitration — that's a control problem for later, not an M3 problem)
- counter4b + valve + decode (the converter's run control, reused as-is)

## Not in this milestone

- The displays still only read 8-bit values. Reading a 16-bit product needs
  the full M6 (16 dabble shifts, 5 digits) — a later expansion. For M3,
  the exam is read off P's 16 bits directly (probes).
- No OP wiring, no result mux (M5), no GO button (M7). M3 is a bench
  subcircuit: pins in (M, Q, LOAD_MUL, RUN_MUL, CLR, SYS_CLK), 16 bits out.
