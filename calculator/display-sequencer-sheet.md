# Display sequencer (disp_seq) — the stagehand

Verified against calculator_circruit-84aa66d1.circ (Audit #42, 2026-11-29).
Job: when a run finishes, show the result with no hands. Triggered by the
control unit's DONE pulse; works the routine — clear the converter's ring,
snapshot the result, run the conversion until the converter says DONE.

Facts it is built on (from the file):
- display_sel_register.show is driven ONLY by the LOAD_SEL hand pin. Down =
  the selector presents the result (registered, one-tick lag); up = entry peek.
  The sequencer never touches it — leave LOAD_SEL down and the result is
  already at the converter's door when the snapshot comes.
- DCR.LOAD is driven only by the LOAD_CONV hand pin; DCR.RUN_CONV only by
  control_unit.DISPLAY_RUN; DCR.CTR_CLR is on the shared CTR_CLR bus.
  The sequencer joins each of the three through its own OR gate at the
  converter's doorstep, so the hand pins and the peek keep working.
- DCR.DONE currently goes nowhere. Tap it: tunnel CONV_DONE.
- control_unit.DONE already has a tunnel ("DONE 10"). That is the trigger.

## The subcircuit: disp_seq

Pins in: TRIG, SYS_CLK, CLEAR, CONV_DONE.
Pins out: SEQ_CLR, SEQ_LOAD, SEQ_RUN.

Parts: 5 d_ff_nand (BUSY + ring R0–R3), gates: 3 OR, 3 AND, 3 NOT.
(Corrected 2026-11-29 — an earlier draft said 4 OR; the design uses three
ORs inside disp_seq. The three doorstep ORs on main are separate.)

### BUSY (one d_ff_nand)
- clk = SYS_CLK, clr = CLEAR, pre = Constant 1 (parked, as always).
- D = (TRIG OR BUSY's Q) AND (NOT FINISH) — one OR, one AND, one NOT.
- FINISH = R3's Q AND CONV_DONE — one AND. FINISH also feeds the ring (below).

### The ring (four d_ff_nand, R0–R3 — the counter_9ring recipe)
- All four clk = SYS_CLK.
- Clear line SCLR = BUSY's Qi OR CLEAR (one OR). At rest BUSY is 0, Qi is 1,
  so the ring is held cleared whenever the sequencer is idle.
- R0: clr on Ground; pre fed by NOT SCLR (one NOT) — clear presets R0.
- R1, R2, R3: clr = SCLR; pre = Constant 1 each.
- D lines: R1 ← R0's Q. R2 ← R1's Q.
  R3 ← R2's Q OR (R3's Q AND (NOT CONV_DONE)) — one AND, one OR, one NOT.
  R3 is sticky: it holds itself until the converter reports done.
  R0 ← FINISH.

### Outputs
- SEQ_CLR = R1's Q. SEQ_LOAD = R2's Q. SEQ_RUN = R3's Q.

Walk: TRIG sets BUSY at the next rising edge. Ring: R1 (ring clear, one tick),
R2 (snapshot armed; the snapshot tick lands on the edge into R3), R3 (run —
holds while CONV_DONE is down). CONV_DONE up → FINISH: next edge the ring
goes home to R0, BUSY drops, SCLR re-asserts and holds the ring at rest.
Whole routine ≈ 13 ticks after the DONE pulse.

## Bench exam (before main)
Buttons/LEDs: TRIG, CONV_DONE, CLEAR, hand clock; LEDs on SEQ_CLR, SEQ_LOAD,
SEQ_RUN (BUSY optional).
1. Pulse CLEAR: all three outputs dark.
2. TRIG up, tick once, TRIG down (BUSY sets).
3. Tick: SEQ_CLR lights. Tick: SEQ_LOAD lights. Tick: SEQ_RUN lights —
   and stays lit, tick after tick.
4. Raise CONV_DONE. One tick: SEQ_RUN drops, everything dark, home.

## Main wiring
1. TRIG: tunnel "DONE 10" (already on main) → disp_seq.TRIG.
2. CONV_DONE: tap DCR.DONE with a new tunnel "CONV_DONE" → disp_seq.CONV_DONE.
3. disp_seq SYS_CLK and CLEAR: tunnels off the existing buses.
4. Three 2-input OR gates in a row at the converter's doorstep — cut each
   DCR wire just before its port:
   - CTR_CLR port: OR(tunnel "CTR_CLR", tunnel "SEQ_CLR") → DCR.CTR_CLR.
     (Only the converter gets the OR; multiplier/divider keep the raw bus.)
   - LOAD port: OR(tunnel "LOAD_CONV", tunnel "SEQ_LOAD") → DCR.LOAD.
   - RUN_CONV port: OR(tunnel "DISPLAY_RUN", tunnel "SEQ_RUN") → DCR.RUN_CONV.
5. disp_seq's three outputs get tunnels "SEQ_CLR", "SEQ_LOAD", "SEQ_RUN".

Notes:
- DISPLAY_RUN still pulses during DONE, before the sequence — one stray
  conversion tick on stale cells, overwritten by the snapshot. Harmless.
- The entry peek still works by hand whenever the sequencer is at rest
  (its outputs are all 0 then): LOAD_SEL up, LOAD_CONV, RUN_CONV as before.
- Known limit: a second run finishing while a sequence is still showing
  gets its display skipped. One display at a time.

## Proof run
13 × 11 by the numbers (A-load, entry 11, OP = MUL, GO procedure), then
hands OFF. Within about a dozen ticks after DONE, the displays should
read 143 by themselves.

## Build notes from the first build (Audit #45, calculator_circruit-11269d12.circ)

- R1's pre Constant must land EXACTLY on the pre port. In the first build
  it sat 10 px west of the port: the preset floated, R1's latch was
  poisoned, and SEQ_CLR sat red no matter how often CLEAR was pulsed.
  A floating pin is not a state — no reset cures it.
- The west-edge trap: a vertical wire run along a gate's input edge shorts
  BOTH inputs together (it passes through both input points). Feed each
  gate input horizontally, at that input's own height. This bit twice in
  the first build — once on BUSY's D-AND, once on R3's D-OR.
- Stubs that stop short are not connections. In the first build the
  CONV_DONE corner was all stubs: FINISH's top input bare, TRIG's wire
  ending 30 px short of the OR, CONV_DONE's wire ending before FINISH
  and the hold-NOT. Check each landing by zooming in, not by eye.

## Optional hardening — take LOAD_SEL out of the loop (Audit #43)

The sheet above works on one standing instruction: leave LOAD_SEL down.
If it is up when a run finishes (after an entry peek, say), the snapshot
captures the entry instead of the result and the display shows the wrong
number. Two gates remove the precondition entirely.

Inside `disp_seq`, add one AND gate and one output pin:
- New input pin LOAD_SEL, new output pin SHOW.
- AND gate: inputs LOAD_SEL and BUSY's Qi output. Its output is SHOW.

On main, re-point two wires:
- The LOAD_SEL hand pin now feeds `disp_seq`.LOAD_SEL (it feeds the
  selector today).
- The selector's `show` pin now takes `disp_seq`.SHOW.

Why it is safe: BUSY sets on the first edge after the DONE pulse, so
SHOW falls to 0 three full ticks before the snapshot edge — the selector
has the result ready with cycles to spare. While the sequencer is idle,
BUSY's Qi is 1, so SHOW follows the hand pin exactly as today and the
entry peek is untouched. (Verified against the file, Audit #43:
BUSY's Qi is the latch's complement output; the selector needs show = 0
one clock before the snapshot, and this gives it three.)
