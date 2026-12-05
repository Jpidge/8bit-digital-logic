# GO latch (go_latch) — one tap runs the machine

**Build this AFTER the value exams pass (SUB, DIV, divide-by-zero,
back-to-back) and after the display sequencer.** It automates the run
choreography, and automating on top of unverified arithmetic gives wrong
answers faster. (Prepared 2026-11-29, not yet delivered to John.)

## Why it needs its own clock edge

The entry loads on a SYS_CLK RISING edge while LOAD_ENTRY (IDLE·GO) is high,
and the state machine steps on FALLING edges. A latch clocked on the rising
edge would raise GO one edge too late — the state would jump to LOAD before
the entry ever loaded. So this latch is clocked on the FALLING edge: one NOT
between SYS_CLK and its clk, the same trick as Part 2.

## The subcircuit: go_latch

Pins in: RUN, SYS_CLK, CLEAR, IN_LOAD. Pin out: GO.

Parts: 1 d_ff_nand, 1 OR, 1 AND, 2 NOT.

- clk = NOT(SYS_CLK) — falling edge.
- clr = CLEAR, pre = Constant 1 (parked, as always).
- D = (RUN OR Q) AND (NOT IN_LOAD) — one OR, one NOT, one AND.

## Main wiring

- A Button labeled RUN feeds go_latch.RUN.
- IN_LOAD: tunnel "LOAD 01" (the in_LOAD net).
- SYS_CLK and CLEAR: tunnels off the existing buses.
- One 2-input OR on main: GO = hand GO pin OR go_latch.GO → tunnel GO.
  The hand pin keeps working exactly as today.

## Walk

Tap RUN. Next falling edge, GO rises. Next rising edge, the entry loads
(LOAD_ENTRY = IDLE·GO is already high). Next falling edge, the machine
enters LOAD. IN_LOAD rises, the latch's D drops, GO falls at the following
falling edge. The free-running clock does the rest; the machine walks home
to IDLE on its own.

Tap, don't hold: a held RUN re-arms when the machine comes home to IDLE.
GO high during EXECUTE or DONE is inert — the state machine only acts on GO
while it is in IDLE — so a stray GO can't disturb a running machine.

## Bench exam (before main)

Hand clock, RUN button, IN_LOAD button, LED on GO.
1. Pulse CLEAR: GO dark.
2. RUN up, clock down (falling edge): GO lights.
3. Raise IN_LOAD, clock down: GO drops.
4. Lower IN_LOAD, release RUN: stays dark. Home.
