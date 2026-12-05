# SUPERSEDED — do not build (2026-11-28, Audit #27)

This sheet's premise was falsified by John's timing log: DONE never rose during the failing run, so DONE was never the thing chopping the valve. The real mechanism is DISPLAY_RUN falling mid-phase on the DONE→IDLE exit tick, chopping that tick's valve pulse to a stub. The live fix is the registered RUN: one d_ff_nand inside the converter, D = RUN_CONV, clk = ¬SYS_CLK, clr on the clr bus, pre parked at 1, with the valve taking the registered RUN instead of the raw pin. Keep this file only as a record of a ruled-out theory.

---

# Registered DONE — build sheet for the display converter (2026-11-28)

The counter is proven. The remaining suspect is the valve:
DONE is decoded from the counter, and ¬DONE gates the very
clock that drives the counter — a feedback loop that can
chop the counter's clock mid-pulse. This sheet makes DONE
change only on a clock edge, so it can never chop a pulse.

The converter's DONE output pin, the valve, and the decode
gate keep their jobs. One flip-flop is added; one bubble
moves.

## The idea, in one paragraph

Today the DONE decode (count = 9) reaches the valve as a
live combinational level: the moment the count hits 9, DONE
rises and the valve closes — while the clock is still high.
Instead, decode count = **8**, and feed that into a new
flip-flop clocked by the valve clock itself. That flip-flop
— call it DONE_reg — rises on the ninth valve clock, which
is the same moment the count becomes 9. The converter's
DONE output comes from DONE_reg, and the valve takes its
¬DONE from DONE_reg's Qi pin. DONE can now only ever change
on a valve edge, and the valve's clock budget is unchanged:
nine clocks per conversion, exactly as before.

## The parts

- 1 × d_ff_nand (DONE_reg)
- 1 × Constant, value 1, for its pre port
- No new gates. The NOT gate that currently makes ¬DONE
  becomes unused — take it out when you are done.

## Step 1 — move the decode from 9 to 8

Find the DONE decode AND gate in the converter (the
4-input AND at about (630,1000), whose output is the DONE
pin). Today it decodes count 9: c3 up, c2 and c1 bubbled,
c0 up.

Add a bubble to the input fed by the counter's **c0** wire.
The gate now decodes count 8: c3 up, c2, c1 and c0 all
bubbled.

Check: on the bench, clear the counter, tick the clock
pin, and watch this AND's output. It must rise when the
count reads **1000** (c3 up, the rest down) — one tick
earlier than the old DONE did.

## Step 2 — add DONE_reg

Place one d_ff_nand near the counter and wire it:

- **D**: the decode AND's output (the count-8 decode from
  Step 1).
- **clk**: the valve clock net — the same wire that feeds
  the counter's clock pin and all twenty converter
  flip-flops. Tap it.
- **clr**: the counter-clear net — the output of the
  clear OR gate (clr OR CTR_CLR), the same wire that feeds
  the counter's clear pin. Tap it. This is the detail that
  keeps the machine from deadlocking: when the next run's
  LOAD clears the counter, it must clear DONE_reg too, or
  the valve could never open again.
- **pre**: a Constant, value 1, sitting on the port.
- **Q**: this is the converter's DONE now. Move the DONE
  output pin's wire from the decode AND to DONE_reg's Q.
- **Qi**: this is ¬DONE now. Move the two valve ANDs'
  ¬DONE inputs from the old NOT gate's output to
  DONE_reg's Qi.

Remove the old NOT gate (it has no consumers left).

## Step 3 — verify the count budget is unchanged

On the bench, with the counter's own clock and clear pins:

1. clear up, clear down. Count reads 0000, DONE reads 0.
2. Tick the clock pin nine times. After the ninth tick the
   count must read **1001** and DONE must be **1** — same
   as the old build. The ninth tick is the one that sets
   DONE_reg, so DONE rises on the same edge the count
   becomes 9.
3. Clear again. DONE must fall back to 0 with the count.
   If it does not, DONE_reg's clr is not on the
   counter-clear net — check Step 2.

## In the machine

1. Run the timing-log diagnostic first, if you have not
   already: the counter's clock net and DONE through a
   full GO cycle and the landing on IDLE. Before this
   change you would expect to see the clock chopped or
   doubled around the landing; after it, exactly one clean
   pulse per tick you poke, and DONE rising once and
   staying.
2. Run a full GO cycle on main, twice back to back. The
   second run is the deadlock test: DONE_reg must have
   been cleared by the second run's LOAD, or the display
   would never start its second conversion.
3. Run one conversion through the display and confirm the
   digits settle to the same answer as before — the clock
   budget is nine, unchanged, so the display must behave
   identically.
