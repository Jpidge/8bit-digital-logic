# SPEC Exam Battery — Widened Build

_File: `calculator-widened-automated.circ` (ring fix + cleaned main + START wire
+ grid-fixed frac_gen, all verified in real Logisim v5.0.0)._
_This is the battery that closes the widened build: the original SPEC §12
exams, re-proved on the widened machine, plus the exams that only the
widened build can pass._

## How to run each exam

Two ways, same machine. Use either.

**By hand (manual procedure):** A-load via a throwaway ADD run — set the
first number, OP = ADD, GO straddles exactly one full up-down SYS_CLK
cycle, wait ~12 extra ticks for the display sequence — then LOAD_ACC one
tick. Then set the second number + OP and run the same way.

**By auto_seq (two-press):** set the first number, press START (the A-load
runs, READY lights), set the second number + OP, press START again.

**Rules that must hold on every run:**
- GO up, tick, GO down — the pulse must straddle a tick.
- CLEAR is clockless: raise it, lower it, done. No tick.
- `pre` is parked at 1 on every register.
- Pass means: display digits exact, flags exact, machine back at IDLE,
  no red or E on a deliberate run. Redlines while just clicking around
  do not count.

## The battery

Tick a row only when the machine itself shows it. Assent is not a result.

| # | Exam | A | B | OP | Expected display | Expected flags | Pass |
|---|------|---|---|----|------------------|----------------|------|
| 1 | ADD | 25 | 17 | 00 | 42.00 | Z=0, C=0 | ☐ |
| 2 | SUB | 42 | 17 | 01 | 25.00 | Z=0, C=1 (no borrow) | ☐ |
| 3 | MUL | 13 | 11 | 10 | 143.00 | Z=0 | ☐ |
| 4 | DIV | 45 | 6 | 11 | 7.50, remainder 3 on its own display | Z=0 | ☐ |
| 5 | Divide-by-zero | 45 | 0 | 11 | no new result | ERR=1, machine back at IDLE | ☐ |
| 6 | Back-to-back | 13×11, then 45÷6 | — | — | 143.00, then 7.50 | flags fresh on the second run | ☐ |
| 7 | Widened max | 255 | 255 | 10 | 65025.00, all five digits lit (6-5-0-2-5) | Z=0 | ☐ |
| 8 | Carry + zero | 255 | 1 | 00 | 0.00 | Z=1, C=1 | ☐ |
| 9 | Subtract to zero | 5 | 5 | 01 | 0.00 | Z=1, C=1 (no borrow) | ☐ |
| 10 | Fraction, thirds | 1 | 3 | 11 | 0.33 | Z=1 (quotient 0) | ☐ |
| 11 | Fraction, sevenths | 1 | 7 | 11 | 0.14 | Z=1 (quotient 0) | ☐ |
| 12 | Fraction, near one | 199 | 200 | 11 | 0.99 | Z=1 (quotient 0) | ☐ |
| 13 | Fraction, halves | 3 | 6 | 11 | 0.50 | Z=1 (quotient 0) | ☐ |
| 14 | Fraction reset | 13×11 after any DIV | — | 10 | 143.00, fraction reads .00 (no leftover digits) | Z=0 | ☐ |
| 15 | Entry peek | any E | — | — | LOAD_SEL up → LOAD_CONV → RUN_CONV shows E | accumulator untouched | ☐ |

## Notes

- Fraction digits are **truncating, as built** (the fraction generator
  subtracts and counts; it never rounds up). 1÷3 reads 0.33, never 0.34.
- Fraction digits come from **division only**. Every other operation
  reads .00. Exam 14 exists to catch a stale fraction latch.
- The decimal point is always on. Whole results read .00 by design.
- Exams 1–6 are the original SPEC §12 battery, re-proved here on the
  widened build. They passed on the 8-bit machine on 2026-11-29; a pass
  here means the widening changed nothing about the arithmetic.
- Exams 7–15 are new with the widening and were verified in the
  builder's simulator and in real v5.0.0 test vectors — but a bench
  pass on your file is the one that counts.
- The two parked edge exams (255÷1, 0÷7) are still parked, not in
  this battery. They are not forgotten; they are not today's work.
