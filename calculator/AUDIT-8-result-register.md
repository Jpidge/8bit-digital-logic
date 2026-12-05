# Audit #8 — result_register (M5)

Date: 2026-11-26 (overnight, from John's save
`calculator_circruit-35fe7e13.circ`). Method: full net trace of the
`result_register` circuit from the file — every gate input resolved
to its driving net. Verdict: **the register is correct and complete.**
No faults found.

## Verified, per bit (all 16)

- **Selector:** `¬OP1·S + OP1·(¬OP0·P + OP0·DIV)` — the lean form
  (John's design: the S mux from the sheet's uniform tree is dropped;
  OP1 alone routes S). S-side AND takes ¬OP1; P/Q-side AND takes OP1
  straight; P-side AND takes ¬OP0; divider-side AND takes OP0.
- **Sources:** bits 0–7 take S0–S7 / P0–P7 / Q0–Q7. Bits 8–15 take a
  constant 0 in the S seat (explicit value 0x0 in the file), P8–P15,
  and R0–R7 in the divider seat (bit 8 ← R0 … bit 15 ← R7) — the
  quotient-low / remainder-high packing.
- **Cell:** `LOAD_RES·(selector out) + ¬LOAD_RES·(own stored bit)`
  into D, for every bit.
- **Flip-flops:** all 16 are John's `d_ff_nand`. `pre` carries a
  Constant placed exactly on the port, no value set in the file —
  a bare Constant defaults to 1, the parked position for the
  active-low preset. CLOCK bus reaches all 16 clk ports; CLEAR bus
  reaches all 16 clr ports.
- **Outputs:** each flip-flop's stored bit drives exactly one SR
  output pin, and the numbering agrees end to end (the bit whose
  S seat is S5 drives SR5, and so on for all 16).
- **Shared lines:** exactly one NOT each for ¬OP0, ¬OP1, ¬LOAD_RES,
  bused to all 16 bits.
- **Counts:** 96 ANDs (6/bit), 48 ORs (3/bit), 16 flip-flops,
  24 constants (16 pre + 8 S-seat zeros), 61 pins — nothing missing,
  nothing extra.

## Not yet present (by design — next step)

Flags. The register takes no C8 or B inputs yet. Z can be made from
SR0–SR7 alone (NOR of the low byte); C needs the adder's C8 brought
in; ERR needs OP plus the B bank (divisor) — per SPEC §8.
