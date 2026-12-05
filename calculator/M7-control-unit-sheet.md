# M7 — Control Unit (the conductor)

**Status:** M4 verified in main 2026-11-23 — the 45÷6 exam passed
hands-free (quotient 7, remainder 3, DIV_DONE raised). M5 (result
register + selector) and REG B (entry register + display selector)
have their sheets. This sheet is the sequencer that drives them all:
it presses the machine's buttons in the right order and watches for
DONE. Same format as the other sheets — mechanism, hints, exams. You
build it; the sheet keeps the map.

## The mechanism, in one breath

Four states, two flip-flops, and a handful of decode gates. The
control unit is a **state register** holding one of IDLE, LOAD,
EXECUTE, DONE. Each clock tick it moves to the next state by the
rules below, and each state drives a fixed set of control lines:
LOAD pulses the resets and the latches; EXECUTE raises the RUN line
of the unit the opcode picked and waits for that unit's DONE; DONE
pulses the result register's load and kicks the display. When DONE
finishes, it falls back to IDLE and waits for the next GO. ADD and
SUB need no run at all — the adder is combinational, so their
EXECUTE is a single tick and the answer is already sitting on S.

## The pieces

### The state register — two flip-flops

Two of your `d_ff_nand` flip-flops, call their stored bits **S1**
and **S0**. Four states:

| S1 | S0 | State   | What it means |
|----|----|---------|---------------|
| 0  | 0  | IDLE    | Waiting. Nothing driven. |
| 0  | 1  | LOAD    | One tick: resets and latches. |
| 1  | 0  | EXECUTE | Run the picked unit; wait for its DONE. |
| 1  | 1  | DONE    | One tick: latch the result, kick the display. |

The state register drinks **SYS_CLK directly** — not the valve, not
any gated clock. It has to advance even while the units are gated
off, or the machine can never leave IDLE.

### The transitions — the whole machine in four lines

- **IDLE → LOAD** when GO is pressed. Otherwise stay in IDLE.
- **LOAD → EXECUTE**, always, after one tick.
- **EXECUTE → DONE** when the picked work is finished:
  - ADD/SUB (OP = 00/01): after one tick — the adder has no DONE,
    it just *is* done.
  - MUL (OP = 10): when the multiplier's DONE goes high.
  - DIV (OP = 11): if ERR is up, immediately — the run never
    starts. Otherwise when DIV_DONE goes high.
- **DONE → IDLE**, always, after one tick.

Build the next-state logic the way you build everything else: decode
the current state with ANDs ("in IDLE" = ¬S1·¬S0, "in LOAD" =
¬S1·S0, and so on), AND each decode with its condition (GO, DONE,
ERR…), and OR the terms that land in the same next state into that
flip-flop's D input. Each D input is an OR of "the ways we arrive
here". Work it out state by state on paper first — the table above
is the spec, and the gates are just the table written down.

### The outputs — what each state drives

| Line | When it is high |
|------|-----------------|
| CTR_CLR | LOAD only — one pulse, resets the picked unit's counter before its run |
| LOAD_ENTRY | LOAD only — latches the entry pins into REG B |
| LOAD_MUL | LOAD and OP = 10 |
| LOAD_DIV | LOAD and OP = 11 |
| RUN_MUL | EXECUTE and OP = 10 and the multiplier's DONE is still low |
| RUN_DIV | EXECUTE and OP = 11 and ERR is low and DIV_DONE is still low |
| LOAD_RES | DONE only — one pulse, freezes the answer into the result register |
| DISPLAY_RUN | DONE only — one pulse, starts the display conversion |

Three things worth noticing. First, LOAD_ENTRY fires in LOAD for
every op — the entry register is where the second operand lives from
here on; REG A is the accumulator, which already holds the running
value, so LOAD does nothing for it. Second, ADD and SUB need no
LOAD_MUL/LOAD_DIV and no RUN line — their whole EXECUTE is one
tick of nothing, and the answer is waiting on S when DONE arrives.
Third, the SUB line into the adder's C0in is **opcode, not state**:
SUB = OP = 01, i.e. ¬OP1·OP0 straight from the OP pins. Don't gate
it on EXECUTE — the adder needs its mode set before LOAD, not
during.

### ERR — the flag M5 built, the branch M7 reads

ERR = (OP = 11) AND (entry = 0), built on the flags sheet: an
8-input NOR of the entry register's outputs E0–E7, ANDed with
OP1·OP0, live on main. In EXECUTE with OP = 11, ERR high means:
skip RUN_DIV entirely, go straight to DONE. The result register
still latches in DONE (whatever was there stays — nothing was run,
nothing was overwritten). ERR is live, so it stays lit as long as
OP = 11 and the entry stays 0, and clears when the next operation
dials a nonzero divisor (or a different OP) — no LOAD pulse
clears it by itself. This is the SPEC's divide-by-zero decision (§6, pinned):
the flag goes up and the run never starts.

## Bench build

Build it on a fresh circuit, **control_bench**. Pins: OP1/OP0, GO,
SYS_CLK, CLEAR — plus three hand-driven pins standing in for the
units and the flag, **MUL_DONE**, **DIV_DONE**, and **ERR**, so you
can raise them by hand and watch the sequencer wait and branch.

Once the bench exams pass, the sequencer becomes **one new
subcircuit of its own** (call it `control_unit`) and drops onto
main as a single box — same as the multiplier and divider did.
Its inputs on main: SYS_CLK, GO, OP0, OP1, ERR, the multiplier's
DONE, the divider's DIV_DONE, CLEAR. Its outputs are the control
lines in the table above, wired to the hand pins they replace. Output pins on every control line in
the table above, and two pins showing the state bits S1/S0 so you can
read where the machine is. No units on the bench — the sequencer
doesn't know what a multiplier is, only that something raises DONE.

## Proof — by hand, before it touches main

Drive the bench: set OP, press GO (one pulse), tick SYS_CLK by hand,
read the state pins and the control lines.

- **ADD 25 + 17:** OP = 00, GO → LOAD (CTR_CLR and LOAD_ENTRY pulse
  once) → EXECUTE (one tick, nothing runs) → DONE (LOAD_RES and
  DISPLAY_RUN pulse once) → IDLE. Four ticks, start to finish.
- **MUL 13 × 11:** OP = 10, GO → LOAD (LOAD_MUL pulses) → EXECUTE
  (RUN_MUL high). Raise MUL_DONE by hand → DONE (LOAD_RES pulses)
  → IDLE. RUN_MUL falls the tick DONE lands.
- **DIV 45 ÷ 6:** OP = 11, GO → LOAD (LOAD_DIV pulses) → EXECUTE
  (RUN_DIV high). Raise DIV_DONE by hand → DONE → IDLE.
- **ERR, anything ÷ 0:** OP = 11, ERR raised by hand, GO → LOAD → EXECUTE
  (RUN_DIV **never** rises) → DONE in one tick, ERR lit → IDLE.
- **Back-to-back:** run ADD, then immediately press GO again with
  OP = 10. The second op's LOAD resets the counters clean — the
  first run leaves nothing behind.

## Traps

1. **GO held high re-triggers.** After DONE falls back to IDLE, a
   GO still held high walks straight back into LOAD and the machine
   runs the same op again. GO is a pulse — press it and let go. (If
   you ever build a real button for it, this is where an
   edge-detector would live; for now, the rule is the fix.)
2. **CTR_CLR in LOAD only.** Clear the counter in EXECUTE and you
   kill the run halfway — the unit counts from zero again while its
   registers keep their old bits. The reset belongs to LOAD, before
   anything moves.
3. **RUN must fall when DONE lands.** The unit's own valve
   (clock·RUN·¬done) already self-shuts inside, but M7's RUN line
   is the outer promise: drop it in DONE, or the next op starts
   with a stale RUN already high.
4. **LOAD_RES and DISPLAY_RUN are one-tick pulses.** A level held
   high re-latches the result register every clock and re-kicks the
   converter — the answer gets overwritten by the next thing that
   settles on the selector.
5. **Check entry = 0 before RUN_DIV rises.** The ERR test belongs at
   the door of EXECUTE, not after the first shift — one shift of a
   divide-by-zero is already a run that never should have started.
6. **The state register drinks raw SYS_CLK.** Gate the sequencer's
   clock through the valve and it freezes in IDLE forever — it can
   only move when the clock it watches is the clock that ticks.
7. **SUB is opcode, not state.** It comes off the OP pins directly.
   If you route it through EXECUTE's decode, the adder spends LOAD
   in ADD mode and the subtractor arrives one tick late.

## After this step

The machine runs hands-free: set the entry pins, set OP, press GO,
watch DONE, read the display. What remains is the M6 widening —
the 16-bit double-dabble and five digits, so 255 × 255 reads 65025
instead of truncating — and then the SPEC §12 battery, one GO press
per exam: 25+17=42 · 42−17=25 · 13×11=143 · 255×255=65025 ·
45÷6=7 r 3 · anything÷0 → ERR lit, no run.

### DISPLAY_RUN on main — one open landing, flag it now

On the bench, DISPLAY_RUN is one output pin. On main it has no
single pin to land on: the display converter takes two — LOAD_CONV
(one-tick snapshot) and RUN_CONV (held high until the converter's
own DONE rises; its valve is SYS_CLK·RUN_CONV·¬DONE).

So when the box lands on main: DISPLAY_RUN's pulse can drive
LOAD_CONV directly, but RUN_CONV needs a hold — a small latch set
by the pulse and cleared by the converter's DONE, or the sequencer
staying in DONE until CONV_DONE rises. That's a design choice, not
a wiring detail; decide it when the box lands, not while building
the bench.
