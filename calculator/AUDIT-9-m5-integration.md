# Audit #9 — M5 integration on main (result register + flags)

Date: 2026-11-26 (from John's save `calculator_circruit-59ac28fc.circ`).
Method: full net trace of main around the `result_register` instance,
plus a re-audit of the register's internals in the same file.
Verdict: **integration is correct. No faults found.**

## Main wiring — verified

- P0–P15 ← multiplier m0o–m15o, straight, no rotation.
- Q0–Q7 ← divider Q0–Q7; R0–R7 ← divider R0–R7, straight.
- S0–S7 tapped onto the existing adder→accumulator bus (the
  accumulator's B load inputs share those nets by design).
- C8 ← adder C8out. OP0, OP1 ← their own new pins on main, nothing
  else on those nets. LOAD_RES ← its own pin. CLOCK and CLEAR on the
  shared buses with every other unit.
- SR0–SR7 → display selector a0–a7, straight. The accumulator's old
  a-side taps are fully removed — no net carries both an SR output
  and an accumulator output. ei side (entry peek) untouched;
  DS0–DS7 → converter untouched.
- SR8–SR15 parked (no nets) — by design until display widening.
  Z and C outputs present on the register, parked on main for now.

## Flags — built since Audit #8, verified in this file

- **Z:** one 8-input OR whose inputs are the stored-bit nets of
  SR0–SR7 (each traced to its flip-flop), through a NOT to the Z
  pin. Taps the frozen answer, as designed.
- **C:** a 17th cell beside the sixteen — `LOAD_RES·C8 +
  ¬LOAD_RES·(own stored bit)` into D, Constant on pre, shared
  CLOCK/CLEAR buses, stored bit out to the C pin.
- Register internals re-audited in this file (the row shifted when
  the C cell was added): all 16 selectors identical to Audit #8,
  sources and SR numbering still bit-true. Counts now: 98 AND /
  50 OR / 17 FF / 25 const / 4 NOT / 64 pins.

## Still open (by design, not faults)

- ERR on main (for M7's divide-by-zero branch).
- SR8–SR15 display path (display widening step).
- M5 value exams in main: ADD 0x002A, SUB 0x0019 (C=1),
  MUL 0x008F, DIV 45÷6 → 0x0307.
