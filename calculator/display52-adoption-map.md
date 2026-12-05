# display52 — Adoption Map

_A decision aid, not a decision. Written 2026-11-30 after Rowan's review of
Claude's `calculator_v3.circ` + display52 PDF (verified in real Logisim
v5.0.0: 7 test sets, all pass — 45÷6=7.50, 255×255=65025.00, 100÷7=14.28,
divide-by-zero, snapshot hold, entry peek). Adoption is John's call._

## The one-line version

display52 replaces the whole display path — converter, display sequencer,
frac_gen, and the display selector — with one combinational block. It drops
into the widened build as a single instance on main, feeds the same seven
bin2dec decoders and displays, and needs no ticks, no sequencer, no
RUN_CONV. Everything upstream of the display (M7, the arithmetic units,
result_register, entry_register, auto_seq) is untouched.

## What it replaces, exactly

| Today (widened build) | In display52's world |
|---|---|
| display_conv_register (16-bit, 17-tick ring counter) | bin16_to_bcd — double-dabble unrolled in wiring, 33 add3 cells, instant |
| disp_seq (BUSY + 4-stage ring, Fix 1) | nothing — no sequencer exists in this design |
| frac_gen (7-phase ring, ~160 ticks) | frac_digit ×2 — long division in wiring, one digit each, instant |
| display_sel_register (entry vs result mux) | value_select inside display52 (SHOW_ENTRY picks E or R) |
| RUN_CONV / DISPLAY_RUN / CONV_DONE / CTR_CLR wiring | gone — no signals exist to wire |
| result_register's ERR gate on main | DIV0 out of display52 (see the one decision below) |

## Port map — display52 into the widened main

Checked against the actual widened file (main: 1× display_conv_register,
1× disp_seq, 1× frac_gen, 1× display_sel_register, 7× bin2dec, 8 displays,
auto_seq present).

**Inputs (display52 pin ← main source):**

- R0–R15 ← result_register SR0–SR15
- E0–E7 ← entry_register E0–E7
- OP0, OP1 ← the OP pins
- SHOW_ENTRY ← LOAD_SEL (the pin that shows the entry)
- LOAD_RES ← LOAD_RES
- SYS_CLK ← SYS_CLK
- CLEAR ← CLEAR

**Outputs (display52 pin → main destination):**

- TTH, TH, H, T, O (4 bits each) → the five whole-digit bin2dec instances,
  left to right; O is the ones, whose decimal point stays tied on
- F1 → the tenths bin2dec; F2 → the hundredths bin2dec
- DIV0 → the ERR light (see below)

**Removal:** delete the four instances above from main, plus their
tunnels (DCR0–DCR15, FG1_1–FG2_8, CONV_DONE, DISPLAY_RUN, CTR_CLR).
Leave the circuit definitions in the file — deleting instances only keeps
the whole move reversible. Seven bin2dec instances drive seven of the
eight displays; the eighth display's role is the one thing to confirm on
the bench before deleting anything.

## The one decision: the ERR light

- **Today:** ERR = OP1·OP0·NOR(E0–E7), live from the OP pins and the
  entry, on main.
- **display52's DIV0:** latched at LOAD_RES — it records "this result was
  a divide by zero" and holds it. Showing the entry clears it while held.
- The latched behavior is arguably nicer (the error survives typing a new
  entry). It is still a behavior change: choose it, don't inherit it
  silently. Options: take DIV0 as the light, or keep the existing ERR
  gate and ignore DIV0.

## What stays the same after the port

- M7 / control_unit, auto_seq two-press, the run procedure, the
  arithmetic units, the result and entry registers, the displays and
  decoders.
- The SPEC exam battery for the widened build (already in files/) still
  gates the port — it applies verbatim, and it should be re-run after
  the swap. display52's outputs are the same seven digits the battery
  expects.
- Truncation, not rounding (same settled choice). Leading zeros stay
  visible (00007.50). No minus sign — a negative SUB still wraps, as
  today.

## The three ways to take it

1. **Adopt whole.** Port per the map above, re-run the widened battery,
   delete the old display path. Fastest route to a display that cannot
   have another oscillation saga — there is no choreography left to
   go wrong.
2. **Rebuild it yourself from the blueprint (the middle path).** The PDF
   and the three screenshots are the sheet: bin16_to_bcd is one column
   per shift, add3 only where a digit can reach 5 (33 cells total);
   frac_digit is times10 + four trial_subtracts, twice; save_divide is
   nine hold_bits. Two or three bench sessions, and the understanding
   is yours the same way the rest of the machine is.
3. **Keep ours.** The widened display path is verified and works. The
   cost is the one you already paid: a clocked display path is the
   subsystem most likely to bite again, and its next bite would be
   another Audits #20–28.

## The honest trade, restated

display52 is the better display architecture. It is not the better
learning project. The question is which one this machine is.
