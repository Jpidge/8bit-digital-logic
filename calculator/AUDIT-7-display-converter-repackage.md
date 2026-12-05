# Audit #7 — Display Converter Repackage

**Date:** 2026-11-25, ~17:02 CT
**File audited:** `calculator_circruit-3364f04d.circ`
**Scope:** the display_converter repackage (valve + counter moved inside
the box), the main-side cleanup that came with it, and a knock-on pass
over the display chain and the divider.
**Method:** file-geometry net tracing — every claim below is a net in
the file with its drivers and members listed, not a screenshot read.
Scripts: `~/workspace/.scratch/audit6/audit7a.py` through `audit7h.py`.
Butt-joint checks rely on the coincident-port semantics settled by
headless experiment in Audit #6 (a pin or port point landing exactly on
another port conducts with no wire).

**Verdict: the repackage is correct.** The converter now carries its
own run control, mirroring the multiplier and divider. One post-audit
fault was found and fixed the same day (see Addendum).

## Inside display_converter

Interface — in: In0–In7, load, SYS_CLK, RUN_CONV, clr, CTR_CLR.
Out: H/T/O nibbles (H8–H1, T8–T1, O8–O1), DONE. The old clk and shft
pins are gone.

- **Valve:** a 3-input AND whose inputs trace to SYS_CLK, RUN_CONV,
  and a NOT gate whose input sits on the DONE net —
  valve = SYS_CLK · RUN_CONV · ¬DONE. Self-shutting at done, same
  shape as the multiplier's valve.
- **Clock-OR:** a second AND takes load · SYS_CLK; the OR of that and
  the valve output is the register's clock row (verified on a
  flip-flop clk net). A load can clock the register without RUN —
  the audit #3 trap stays dead.
- **Counter:** counter4b now lives inside the box. Its clock is the
  valve output (see Addendum — this changed). Its clear comes
  through an OR gate: clr OR CTR_CLR, the old main-side arrangement
  internalized.
- **Decode:** a 4-input AND drives the DONE pin, fed from the counter
  — decode 9 (c3 · ¬c2 · ¬c1 · c0, read at dot level from John's
  crops and consistent with the traced nets). One load tick plus
  eight shifts, then DONE rises.
- **Clear bus:** the clr pin's net reaches all 20 register cells'
  clr inputs (8 binary + 12 BCD flip-flops).
- **Shift:** the shft pin is abolished. The cells take their
  load/shift choice from the load line and its NOT — when the gated
  clock ticks and load is down, the register shifts. Nothing dangles
  where the pin was.

## In main

- The loose valve gates and the main-side counter4b are **gone** —
  main has no AND/OR/NOT gates and no counter left.
- The ENABLE_DISP and ENABLE_CONV pins are gone. A single pin,
  **RUN_CONV**, drives the converter's RUN_CONV input — joining
  RUN_MUL and RUN_DIV as a uniform family.
- LOAD_CONV → converter load; CLEAR → converter clr (the CLEAR bus
  now reaches entry, accumulator, selector, converter, multiplier,
  divider); CTR_CLR → converter CTR_CLR, on one net shared with the
  multiplier's and divider's CTR_CLR.
- The shared SYS_CLK net lands on all six clock consumers, the
  converter included.
- DS → converter In is bit-true, all eight bits (re-verified after
  the repackage).
- The converter's DONE output is on no wire in main. By design — it
  was brought out for M7, which doesn't exist yet.
- The display selector's show input is driven by a main pin named
  **LOAD_SEL** (lineage: SHOW → ENABLE_SEL → LOAD_SEL).

## Display chain (knock-on checks)

- The display cluster (converter, three bin2dec decoders, displays)
  was relocated as a group. At the new positions, the converter's
  H/T/O port points coincide exactly with the decoders' input points
  — all twelve butt joints land bit-true.
- All three decoders have all seven segment outputs wired, and the
  **C/D segment short found earlier the same day is fixed** — C and D
  are on separate nets on all three decoders.

## Divider state (for the record)

Unchanged by this audit and still open: inside the divider the R
output pins sit one place off (the R6 pin is driven by div_shift.R5,
the R0 pin carries Q7), and there is no R7 pin. This is M5's step 0 —
it must be re-landed before M5 latches a remainder. The R7 LED and
its wire in main still wait at the point the new port should land.

## Addendum — the off-by-one, found and fixed the same day

At 17:23 CT John loaded 5 and the display halted on 10. Diagnosis,
confirmed against the nets above: a load pulse clocks the **register**
through the load-AND / clock-OR path, but the **counter** was clocked
by the valve alone and never heard it. Load-first-then-run therefore
gave the register 1 load clock + 9 counted shift ticks = nine shifts,
and one extra double-dabble shift doubles the value (5 → 10 exactly,
via the add-3 correction).

Two fixes were offered: (a) raise LOAD_CONV and RUN_CONV together so
the load rides a counted valve tick; (b) move the counter's clock
from the valve output to the OR output, so the counter counts every
clock the register actually gets. John took (b) at 17:35 CT and
reports it works — the converter is now correct under any drive
sequence, which is the right property for a packaged unit M7 will
drive later. With (b) in place, the "Counter" bullet above should be
read as: counter clock = the clock-OR output.

## Standing after Audit #7

- Converter repackage: **closed** (this audit + John's bench result).
- Entry-register peek verified working by use: LOAD_SEL up →
  LOAD_CONV → RUN_CONV displays E without touching the accumulator.
- Next module: **M5** — step 0 is the divider R-column re-land, then
  result_bench (16-bit 4-to-1 selector, result register, Z/C/ERR
  flags; exam 45÷6 → 0x0307).
