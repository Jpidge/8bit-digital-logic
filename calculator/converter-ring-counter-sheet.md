# count9 — the converter's ring counter (build sheet)

**What this replaces and why.** The binary counter4b inside display_conv_register keeps dying in the machine (Audits #24–#28): a flip-flop in a counter, where each stage's D is a live function of Q outputs, produces illegal latch states in the converter's switching batch — while the same part runs clean in every register and the same counter runs clean on the bench. This part counts a different way: a marker walks a ring. Every D is a bare wire off a neighbor. Nothing computes, nothing complements itself.

**Scope.** This is a NEW subcircuit used ONLY inside display_conv_register. counter4b stays exactly as it is in the multiplier and divider, where it has never failed. Do not touch those.

## The face (3 pins in, 1 pin out)

- IN `clock` — takes the valve net, same wire the old counter's clock took.
- IN `clear` — takes the converter's counter-clear net (the OR of clr and CTR_CLR), same wire the old counter's clear took.
- OUT `DONE` — replaces the decode AND's output. The wire that ran from the AND to the NOT gate (the ¬DONE into the valve) now runs from this pin. The old decode AND gate comes out.

## Inside: ten stages in a ring

Parts: 10 × d_ff_nand, 1 × NOT gate. Nothing else. No ANDs, no ORs.

Lay the ten flip-flops in a row, left to right: stage 0, stage 1, … stage 9.

**Clock bus.** The `clock` pin fans to all ten clk ports. One wire, ten taps.

**Clear bus.** The `clear` pin fans to the clr ports of **stages 1–9 only**. Stage 0's clr is NOT on the bus — park it on a Ground (clr is active-high, so 0 means never clear).

**Preset — stage 0 only.** The `clear` pin also runs through the NOT gate, and the NOT's output lands on stage 0's `pre` port. pre is active-low, so: clear pulse up → the NOT's output drops to 0 → stage 0 is preset to 1 while the other nine are being cleared to 0. Clear pulse down → the NOT's output returns to 1 → pre parks. **Clearing this part loads the marker: stage 0 lit, stages 1–9 dark.** Stages 1–9 keep their `pre` parked at a Constant 1, same as everywhere else in the machine. Stage 0 gets NO Constant — its pre is the NOT gate, that's the whole trick.

**Why stage 0 stays off the clear bus (Audit #30 correction, 2026-11-28):** the first build had stage 0's clr on the bus AND its pre driven by the clear's NOT — so for the whole clear pulse, stage 0 was being cleared and preset at the same time. The two fight inside the latch (the illegal both-outputs state), and when the pulse ends both release in the same instant and the latch cannot pick a side — the simulation errors on the downbeat of clear. Stage 0 never needs clr: the preset IS its cleared state. Preset-only is the design.

**The ring (the D wiring — ten wires).**
- Stage 1's D ← stage 0's Q
- Stage 2's D ← stage 1's Q
- Stage 3's D ← stage 2's Q
- Stage 4's D ← stage 3's Q
- Stage 5's D ← stage 4's Q
- Stage 6's D ← stage 5's Q
- Stage 7's D ← stage 6's Q
- Stage 8's D ← stage 7's Q
- Stage 9's D ← stage 8's Q
- Stage 0's D ← stage 9's Q  ← the wrap wire, closing the ring

Use the Q ports only. The Qi ports stay bare on all ten stages — nothing in this part reads a complement, ever.

**DONE.** Stage 9's Q also runs to the `DONE` output pin. (Stage 9's Q therefore has two taps: the wrap wire to stage 0's D, and the DONE pin. A tap, not a series connection — same as everywhere.)

## How it counts

- After a clear: marker on stage 0. Zero clocks counted.
- Clock 1: marker walks to stage 1.
- Clock 2: stage 2. … Clock k: stage k.
- Clock 9: marker lands on stage 9 → **DONE rises** → the valve's ¬DONE term closes the valve. The dabble register has received exactly nine clocks, same as the old decode at count 9.
- If clocks somehow continued, clock 10 wraps the marker back to stage 0 and DONE falls — but the valve is already shut, so this never happens in service. It only matters for the bench exam below.

Note the marker is loaded by the converter's normal clear path: CTR_CLR pulses during every LOAD state, so every run starts with the marker freshly on stage 0. The main CLEAR bus resets it too, through the same OR.

## Bench exam (on a scratch circuit, before it goes in)

Pins: clock and clear as hand pins, DONE as an output pin, and put an LED or probe on each stage's Q if you want to watch the walk (optional — DONE plus a couple of stages is enough).

1. **Clear.** Raise clear, lower clear. Read: stage 0 = 1, stages 1–9 = 0, DONE = 0.
2. **Walk.** Tick the clock 8 times, one full up-and-down per tick. After each tick the single lit stage advances by exactly one: after tick 1, stage 1; after tick 8, stage 8. DONE still 0.
3. **The ninth tick.** Tick once more. Stage 9 lights, **DONE = 1**.
4. **Wrap.** Tick once more (10 total). Marker back on stage 0, DONE = 0.
5. **Re-clear mid-walk.** Tick 3 times (marker on stage 3), then raise and lower clear. Marker back on stage 0 immediately — clear is clockless, no tick needed.

All five phases pass = the part is proven.

## Putting it in (display_conv_register)

1. Delete the counter4b instance and the 4-input decode AND gate beside it.
2. Drop count9 in its place.
3. `clock` ← the valve OR's output net (the same net feeding the dabble flip-flops' clk ports).
4. `clear` ← the clear OR's output net (clr OR CTR_CLR — the net that fed the old counter's clear).
5. `DONE` → the wire that used to leave the decode AND: it feeds the NOT gate whose output is the valve's ¬DONE input, and the box's DONE output pin.
6. The registered-RUN flip-flop from Audit #28 can come out and the valve's 3-input AND can take the RUN_CONV pin again — or leave it in, it's harmless either way. Your call; the ring doesn't care which, because its D's are wires, not functions. (If you remove it, the conversion's pulses resume starting on the tick into DONE, as originally.)

## Then the machine exam

Full GO cycle with a value that needs the display (the ADD of 3 is fine): CLEAR, enter the value, GO, walk the ticks. In DONE, give it its nine ticks and watch the display land. Then run it **twice back to back** — the second run is the one that used to die coming back around. Then the standing regressions: 13×11 and 45÷6 end-to-end.
