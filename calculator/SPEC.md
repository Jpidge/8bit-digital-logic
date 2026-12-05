# 8-Bit Calculator — Canonical Design Spec (v1, 2026-11-14)

All values in this file are PINNED. The blueprint page must use them exactly.
Do not invent, round, or substitute numbers, op codes, tables, or traces.

## 1. What it is

A gate-level 8-bit calculator built from logic gates, flip-flops, and multiplexers.
Inputs: two 8-bit binary numbers A and B, and a 2-bit operation select OP.
Operations: add, subtract, multiply, divide.
Output: a result up to 16 bits wide, shown on five 7-segment displays (max value 65025),
plus quotient/remainder for division, plus status flags.

Inputs are entered as 8-bit binary values (switches, or a keypad + encoder front-end —
that front-end is an optional add-on and is NOT part of the core schematic set).

## 2. Operation codes (PINNED)

- OP = 00 → ADD: A + B
- OP = 01 → SUB: A − B
- OP = 10 → MUL: A × B (16-bit product)
- OP = 11 → DIV: A ÷ B (quotient + remainder)

## 3. Architecture — modules (PINNED list)

- M1: Input registers — two 8-bit registers (REG A, REG B), each = 8 D flip-flops with a load enable.
- M2: Adder/Subtractor core — one 8-bit ripple-carry adder that also subtracts
  (bank of 8 XOR gates on the B inputs + carry-in trick). Built from 8 full adders.
- M3: Multiplier — sequential shift-and-add machine (8 cycles), reuses the M2 adder.
- M4: Divider — sequential restoring-division machine (8 cycles), reuses the M2 adder/subtractor.
- M5: Result select — 4-to-1 multiplexer (16 bits wide) + 16-bit result register + flags.
- M6: Display path — binary-to-BCD converter (double dabble) + five 7-segment decoders + displays.
- M7: Control unit — finite state machine that sequences load / execute / done and drives M3/M4 cycles.

## 4. The full adder (PINNED truth table)

Full adder: inputs A, B, Cin → outputs S (sum), Cout.
S = A XOR B XOR Cin; Cout = (A AND B) OR (Cin AND (A XOR B)).
Gate build: 2 XOR, 2 AND, 1 OR.

| A | B | Cin | S | Cout |
|---|---|-----|---|------|
| 0 | 0 | 0   | 0 | 0    |
| 0 | 0 | 1   | 1 | 0    |
| 0 | 1 | 0   | 1 | 0    |
| 0 | 1 | 1   | 0 | 1    |
| 1 | 0 | 0   | 1 | 0    |
| 1 | 0 | 1   | 0 | 1    |
| 1 | 1 | 0   | 0 | 1    |
| 1 | 1 | 1   | 1 | 1    |

## 5. M2 Adder/Subtractor — connections (PINNED)

Control line SUB = 1 when subtracting (OP=01), else 0. For each bit i (0..7):
- B'[i] = B[i] XOR SUB  (the XOR bank: SUB=1 inverts every B bit)
- Full adder FAi: input A = A[i], input B = B'[i], carry-in = C[i]
- C[0] = SUB (this is the "+1" of two's complement)
- C[i] = Cout of FA(i−1), chained FA0 → FA7 (ripple carry)
- Sum bit S[i] = FAi sum output
- Final C[8] = Cout of FA7 → the carry flag. For SUB, C[8]=1 means "no borrow" (result ≥ 0).

Worked examples (PINNED, binary verified):
- ADD: A=25 (00011001), B=17 (00010001), SUB=0 → S=00101010 = 42, C8=0.
- SUB: A=42 (00101010), B=17 (00010001), SUB=1 → B inverted = 11101110, C[0]=1 →
  S=00011001 = 25, C8=1 (no borrow).

## 6. M3 Multiplier — shift-and-add (PINNED)

Registers: M = multiplicand (8 bits, = A), Q = multiplier (8 bits, = B),
P = product accumulator (16 bits, starts 0). High byte of P pairs with Q as one
16-bit shift register (P_high : Q). One cycle, repeated 8 times:
1. If Q's lowest bit Q[0] = 1, add M to the high byte of P using the M2 adder (P_high = P_high + M).
2. Shift the combined (P_high : Q) register one place right; the bit that falls off Q's right end is done/discarded; the adder's carry-out C8 enters at the top of P (when Q[0] = 0 the adder adds 0, so C8 is 0 automatically).
After 8 cycles P holds the full 16-bit product.

CORRECTION (2026-11-22, supersedes the original "a 0 enters at the top of P"):
the bit entering the top of P on each shift is the add's carry-out C8, not 0.
Dropping the carry loses real product data. Verified by exhaustive simulation
of both variants over all 65,536 input pairs: carry version 0 wrong pairs
(13×11 = 143, 255×255 = 65025); original text 22,962 wrong pairs
(255×255 → 1, though 13×11 still passes). Full build detail:
files/M3-multiplier-sheet.md.

Worked example (PINNED): 13 × 11 = 143.
13 = 00001101, 11 = 00001011. Partial products by multiplier bit:
- bit0 = 1 → +13 (00001101)
- bit1 = 1 → +26 (00011010)
- bit2 = 0 → +0
- bit3 = 1 → +104 (01101000)
- bits 4–7 = 0 → +0
- Total = 143 (10001111). Max product: 255 × 255 = 65025 (needs all 16 bits).

## 7. M4 Divider — restoring division (PINNED)

Registers: A = partial remainder (starts 0), Q = dividend (starts = A input), M = divisor (= B input).
One cycle, repeated 8 times:
1. Shift the combined (A : Q) register one place left.
2. Try A = A − M (using M2 in subtract mode).
3. If the result is negative (borrow), restore A = A + M and set Q's lowest bit to 0.
   If the result is zero or positive, keep it and set Q's lowest bit to 1.
After 8 cycles: Q = quotient, A = remainder.
Divide-by-zero: if B = 0 at start, the control unit sets the ERR flag and does not run
(B=0 is detected by an 8-input NOR of all B bits).

Worked example (PINNED, full verified trace): 45 ÷ 6 = 7 remainder 3.
45 = 00101101, 6 = 00000110. A shown after the left shift; trial = A − 6.

| Cycle | A (after shift) | A − 6 | Action | Q after cycle |
|-------|-----------------|-------|--------|---------------|
| 1 | 0  | −6 | negative → restore, Q bit 0 | 01011010 |
| 2 | 0  | −6 | negative → restore, Q bit 0 | 10110100 |
| 3 | 1  | −5 | negative → restore, Q bit 0 | 01101000 |
| 4 | 2  | −4 | negative → restore, Q bit 0 | 11010000 |
| 5 | 5  | −1 | negative → restore, Q bit 0 | 10100000 |
| 6 | 11 | +5 | keep, Q bit 1 | 01000001 |
| 7 | 10 | +4 | keep, Q bit 1 | 10000011 |
| 8 | 9  | +3 | keep, Q bit 1 | 00000111 |

Final: quotient Q = 00000111 = 7; remainder A = 3. Check: 6 × 7 + 3 = 45.

## 8. M5 Result select + flags (PINNED)

A 16-bit-wide 4-to-1 multiplexer, selected by OP:
- OP=00 → adder output (zero-extended), carry flag = C8.
- OP=01 → subtractor output (zero-extended), carry flag = C8 (1 = no borrow).
- OP=10 → multiplier P register.
- OP=11 → divider: quotient in the low byte, remainder in the high byte.
Result is latched into the 16-bit result register when the control unit reaches DONE.
Flags:
- Z (zero): 1 when the result's low byte is all zeros (8-input NOR of result bits 0–7).
- C (carry): from the adder's C8 for ADD/SUB.
- ERR: 1 when OP=DIV and B=0.

## 9. M6 Display path (PINNED)

The result register holds binary; humans read decimal. Conversion = double dabble
(shift-and-add-3): repeat 16 times — for each BCD digit ≥ 5, add 3; then shift the
combined (BCD : binary) register left. After 16 shifts, five BCD digits (each 4 bits)
hold the decimal value (max 65025 = 5 digits). Each BCD digit drives one 7-segment
decoder; each decoder drives one display. Leading-zero digits may be blanked.

**Display extension (decided 2026-11-25, John):** division shows the remainder on its
own display, separate from the main readout (exact answer beside the decimal one).
The main readout grows a decimal point and two fraction digits, always on — whole
results read .00, point always lit. The fraction digits come from division only:
after the quotient is done, the divider keeps going on the remainder — remainder ×10,
divide, twice (school long division's "bring down a zero") — yielding two digits 0–9.
Rounding of the second digit (round half up vs truncate) is still open.

7-segment decoder truth table (PINNED; segments a,b,c,d,e,f,g; 1 = lit):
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

## 10. M7 Control unit — states (PINNED)

IDLE → (GO pressed) → LOAD (A and B latched into REG A / REG B) → EXECUTE:
- ADD or SUB: 1 clock in the adder, then DONE.
- MUL: run the M3 cycle 8 times (internal counter 0→8), then DONE.
- DIV: if B=0, set ERR and go to DONE; otherwise run the M4 cycle 8 times, then DONE.
DONE: result latched into the result register, display updates → back to IDLE.

## 11. Overall operation flowchart (PINNED sequence)

START → Enter A → Enter B → Choose OP → Press GO → latch A, B →
branch on OP → (ADD: one pass through adder) / (SUB: XOR bank on, one pass) /
(MUL: 8 shift-and-add cycles) / (DIV: B=0? → ERR : 8 shift-subtract-restore cycles) →
select result through OP multiplexer → latch result → convert to BCD → display → END.

Per-operation flows:
- ADD flow: A,B → adder (SUB=0) → S + carry → mux → display.
- SUB flow: B → XOR bank (SUB=1) → adder with C[0]=1 → S + no-borrow flag → mux → display.
- MUL flow: P=0, M=A, Q=B → loop 8×: {Q[0]=1? add M to P_high} → shift right → after loop P = product → mux → display.
- DIV flow: A_rem=0, Q=A, M=B → B=0? ERR → loop 8×: {shift left; A−M; negative? restore + Q bit 0 : keep + Q bit 1} → quotient Q, remainder A_rem → mux → display.

## 12. Test vectors for building along (PINNED)

- Full adder: 1 + 1 + Cin 1 → S=1, Cout=1.
- Adder: 25 + 17 = 42. Subtractor: 42 − 17 = 25 (C8=1).
- Multiplier: 13 × 11 = 143. Also 255 × 255 = 65025 (max, all five display digits).
- Divider: 45 ÷ 6 = 7 r 3. Divide by zero (any A, B=0, OP=11) → ERR flag, no run.
- Display: result 143 shows as digits 0-0-1-4-3; result 65025 shows 6-5-0-2-5.

## 13. Design language for the page (PINNED)

Dark technical-blueprint feel: deep navy/charcoal background (#0B1324 family),
light line work, accent colors Blue #219EBC, Amber #FFB703, Coral #F17470 used sparingly
(one accent per diagram role: signals/data in blue, control lines in amber, flags/errors in coral).
Diagrams as clean inline SVG with labeled wires and buses (bus labels like A[7:0]).
Mobile-friendly single page with a section per module, anchor navigation at top.
