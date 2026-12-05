# Build notes — calculator-widened-automated.circ

**What this file is:** a copy of your file (`calculator_circruit-6442007e.circ`, the one that passed the exam battery) with three finished builds added, plus the fraction generator from SPEC §9. Your original file is untouched. Everything below was verified in a circuit simulator before delivery; the file also loads clean in the Logisim jar.

## The three builds, piece by piece

### 1. Display widening — 16 bits in, five digits out
- `display_conv_register` now runs the full double-dabble: 16 shifts, five BCD digits (ten-thousands down to ones). The new row mirrors your existing row — same cells, same correctors, flipped — and the ring is a new `counter_17ring` (your `counter_9ring` recipe with eight more stages; DONE now means 1 load pulse + 16 shift pulses).
- `display_sel_register` is 16 bits wide. Bits 8–15 have no entry side (the entry is still 8 bits), so their entry-side AND input is tied to Ground — the entry peek still shows just the 8-bit entry, high byte zero.
- On main, two new displays continue the row: that's five integer digits total. The ones digit's decimal point is lit by a Constant sitting on its DP pin — always on, per SPEC §9.
- Verified by simulation: 65025 → 6 5 0 2 5, 10000, 9999, 40960, plus the old values (143, 255, 42, 100, 0).

### 2. SUB hand-pin cure
- The adder's carry-in is now `SUBTRACT = HSUB OR (NOT OP1 AND OP0)`. Set OP to 01 and subtraction happens on its own; the hand pin still works too (it's the HSUB term now). The little gate cluster lives by the hand pins on main, south-facing, house style (the NOT is a negated gate input, no extra NOT gate).

### 3. Run-procedure automation — new `auto_seq` circuit + a START pin
- New on main: a **START** pin (bottom, by the other hand pins) and a **READY** LED.
- Press START once with the first number on the entry: `auto_seq` pulses GO for exactly one clock, waits for the display sequence to finish, pulses LOAD_ACC (that's the A-load), and lights READY.
- Set the second number and the OP, press START again: it pulses GO once more, waits for the display sequence, and returns to idle. READY goes out.
- During the first press, a FORCEADD signal holds the OP at 00 (ADD) no matter where the OP switches sit — the A-load always adds. Your OP switches take over again for the second press.
- Holding START down does not retrigger it — an ARM flip-flop inside has to see START released before another press counts.
- All the hand pins still work exactly as before. GO, LOAD_ACC, and the OP lines now pass through small doorstep gates on main (hand signal OR auto signal; OP passes unless FORCEADD is holding it at ADD). Manual running is unchanged.

### 4. Fraction digits — new `frac_gen` circuit + two displays
- Two more displays east of the ones digit read tenths and hundredths, so the full readout is `65025.00` at the top end, and 45 ÷ 6 reads **7.50**.
- `frac_gen` watches LOAD_RES. Only when the OP is DIV and the divisor isn't zero does it work: it takes the divider's remainder, multiplies by 10, counts subtractions of the divisor (that's the tenths digit), then does it again for hundredths. Any other OP — and divide-by-zero — leaves the fraction at .00.
- The digits **truncate**, they don't round (SPEC §9 left that open; truncation is what the hardware naturally does — 1 ÷ 3 reads .33).
- Verified by simulation: 3/6 → .50, 1/3 → .33, 1/7 → .14, 2/7 → .28, 5/8 → .62, 7/9 → .77, 15/16 → .93, 199/200 → .99, divide-by-zero → .00, non-division → .00.

## Things worth knowing before you dig in

- **`frac_gen`, `auto_seq`, and `adder12` are drawn-wire now** (updated later on 2026-11-29, after you objected to the first delivery). The first version of these three was tunnel-wired inside — every connection a tunnel sitting on a port, almost no drawn wires — which made them impossible to read or learn from. All three have been re-laid with ordinary drawn wires in your style: signal flow left to right, clock and clear as buses, one column per bit. Zero tunnels remain inside them, and each was re-verified after the re-lay: a geometric audit (no shorts between nets, no disconnected points, no diagonal wires) plus the same simulation battery the tunnel version passed, run again post-splice in both delivered files. Drag parts around if you like — the wires follow like they should.
- One cluster inside `frac_gen` (the adder-input muxes) sits on 5-pixel offsets instead of the 10-pixel grid. That's deliberate — the two mux rows interleave there, and the offsets are what keep them from landing on top of each other. It works exactly as built; it just won't snap if you nudge it.
- On main, two of your feeder wires got a small jog so the new display bits could pass: the DS7 feeder jogs at y=1240 and the In0 feeder jogs at y=1480. Same nets, same endpoints — just routed around the new ports they would otherwise have touched.
- In `display_sel_register`, the NOT-show bus for bit 8 is bridged with two tunnels instead of a wire, because the straight wire would have crossed the show tap and shorted show to NOT-show.
- In the converter's subcircuit appearance, the decorative port markers weren't rearranged when the outline widened — cosmetic only, the ports themselves are correct.
- `disp_seq` needed no changes: it waits for CONV_DONE however long the conversion takes, and the 16-shift conversion just takes longer.

## What was checked
- Every new circuit simulated standalone (converter: 11 values; frac_gen: 10 divisions + divide-by-zero + non-division + back-to-back; auto_seq: full two-press script incl. holding START down; adder12: randoms + edges).
- Net audits on every changed net on main; component census against your original — nothing of yours was removed, counts only grew.
- CORRECTION (2026-11-30): the v4.1.0 complaint about the name "counter_9ring" was NOT a quirk — it was a real defect. When the ring was cloned, the inner `<a name="circuit" val="counter_9ring"/>` attribute was left stale, so v5.0.0 never registered the new `counter_17ring` and the converter ran the wrong ring. Fixed the same night (one attribute, both delivered files); the converter now passes 88/88 in real v5.0.0. The original wording above was wrong and is superseded by this note.
