# M5 value exams — run on main

The M5 sheet proves the register on the bench (ADD 25+17, SUB 42−17,
MUL 13×11, DIV 45÷6, zero, ERR). This sheet is the same exams driven
through the real machine, now that the register is wired into main
(Audit #9). Nothing new is built here — the exams only prove what
is already wired.

## The two things to know first

**Loading the accumulator.** The accumulator loads from the adder's
S bus, and the adder is always computing AC ± E. So a value gets
into AC in two moves: CLEAR everything (AC = 0, E = 0), then put
the value in E and pulse LOAD_ACC once — S reads 0 + value, and
the accumulator takes it. Then put the second operand in E.
The accumulator never changes while you do the second part; it is
latched.

**Clear before you load, never after.** The CLEAR bus reaches
every unit. A clear pulse after the operands are set wipes them —
the accumulator and the entry both go to zero, and the multiplier
and divider counters reset. So each exam starts with CLEAR, then
the operands go in, then the run. If you need a second run of the
same exam, start over from CLEAR.

**"One tick"** means: raise the pin, let the clock make one rise,
lower the pin. LOAD_RES held high re-latches on every clock rise,
so raise it and lower it promptly. If the simulator is paused,
advance it a single tick instead of letting it run.

## Setup (same for every exam)

1. CLEAR: raise, one tick, lower. AC = 0, E = 0.
2. Set the eight entry pins (the unlabeled pins west of the entry
   register) to the first operand. Pulse LOAD_ENTRY once. E = first
   operand.
3. SUBTRACT = 0. The adder now shows S = first operand.
   Pulse LOAD_ACC once. AC = first operand.
4. Set the entry pins to the second operand. Pulse LOAD_ENTRY
   once. E = second operand. The adder now shows the ADD/SUB
   result on S.

## Exam 1 — ADD: 25 + 17 = 42

- First operand 25, second 17 (setup above). SUBTRACT = 0.
- S should read 00101010 (42), C8 = 0.
- OP = 00. LOAD_RES: one tick. SR = **0x002A**, Z = 0, C = 0.
- Display (LOAD_SEL down) shows 42.

## Exam 2 — SUB: 42 − 17 = 25

- First operand 42, second 17. SUBTRACT = **1**.
- S should read 00011001 (25), C8 = 1 (no borrow).
- OP = 01. LOAD_RES: one tick. SR = **0x0019**, C = **1**, Z = 0.
- Display shows 25.

## Exam 3 — MUL: 13 × 11 = 143

- First operand 13, second 11. SUBTRACT = 0 (the adder's output
  is irrelevant here — only the multiplier runs).
- GO: LOAD_MUL high one tick, low. RUN_MUL high and let the
  clock run. Eight ticks pass, the valve shuts itself, P holds
  0000000010001111 (143). RUN_MUL low.
- OP = 10. LOAD_RES: one tick. SR = **0x008F**. Display shows 143.
- Do not read C on this one — C is the adder's carry, and the
  adder is doing nothing meaningful during a multiply.

## Exam 4 — DIV: 45 ÷ 6 = 7 remainder 3

- First operand 45, second 6. SUBTRACT = 0.
- GO: LOAD_DIV high one tick, low. RUN_DIV high and let the
  clock run. Eight ticks pass, the valve shuts itself,
  Q = 00000111 (7), R = 00000011 (3). RUN_DIV low.
- OP = 11. LOAD_RES: one tick. SR = **0x0307** = 775.
  That number is the byte-order check: quotient low, remainder
  high. If you read 0x0703, the bytes are swapped.
- The display shows only the low byte — 7. The high byte (3) is
  on SR8–SR15, which have no display path yet: read them by
  hovering the SR pins (or put temporary LEDs on SR8–SR15 and
  take them off after).
- Do not read C on this one, same reason as MUL.

## Exam 5 — Zero: 5 − 5 = 0

- First operand 5, second 5. SUBTRACT = **1**.
- S = 00000000, C8 = 1.
- OP = 01. LOAD_RES: one tick. SR = **0x0000**, Z = **1**, C = 1.
- Display shows 0.

## Exam 6 — ERR: divide by zero (after ERR is built on main)

- OP = 11, E = 00000000 (divisor zero). ERR = **1**.
- The register is untouched — nothing was run, nothing latched.
  SR keeps whatever it held before.

## If an exam fails

- Wrong by exactly one bit: a source wire landed one pin off.
  Check that bit's four taps against the M5 sheet's source table.
- 0x0703 on the DIV exam: the divider seat is swapped — the
  register's R pins are taking Q, or its Q pins are taking R.
- Z wrong on an exam that should be zero: Z reads the stored
  bits, so if SR is right and Z is wrong, the Z OR is tapping the
  wrong eight wires — it must be SR0–SR7, not the selector
  outputs and not SR8–SR15.
- SR right but C wrong on ADD/SUB: the C cell's DATA_IN is not
  C8, or its LOAD_RES is not the register's LOAD_RES.
