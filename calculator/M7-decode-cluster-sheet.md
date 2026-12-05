# M7 — the decode cluster (the conductor's voice)

**Status:** companion to the M7 control-unit sheet, the M7 truth
table, and the FIN field sheet. The sequencer core is built and
Audit #12 is clean — it knows *where* it is. This sheet builds the
wires that tell the rest of the machine *what to do* about it.
Same format — mechanism, build steps, exams, traps. Build it on
`control_unit` (the bench circuit), prove it on its own, then it
is the box.

## The mechanism, in one breath

Eight control lines, each one a single AND recognizer (or just a
wire). Every line is a state decode ANDed with an opcode decode
ANDed, for the RUN lines, with "not done yet." The state decodes
are the same patterns the D1 cluster already computes — tap them,
do not rebuild them.

| Line | High when |
|------|-----------|
| CTR_CLR | in LOAD |
| LOAD_ENTRY | in LOAD |
| LOAD_MUL | in LOAD and OP = 10 |
| LOAD_DIV | in LOAD and OP = 11 |
| RUN_MUL | in EXECUTE and OP = 10 and MUL_DONE still low |
| RUN_DIV | in EXECUTE and OP = 11 and ERR low and DIV_DONE still low |
| LOAD_RES | in DONE |
| DISPLAY_RUN | in DONE |

As equations:

- **CTR_CLR = LOAD_ENTRY = ¬S1·S0**
- **LOAD_MUL = ¬S1·S0·is_mul**, where is_mul = OP1·¬OP0
- **LOAD_DIV = ¬S1·S0·is_div**, where is_div = OP1·OP0
- **RUN_MUL = S1·¬S0·is_mul·¬MUL_DONE**
- **RUN_DIV = S1·¬S0·is_div·¬ERR·¬DIV_DONE**
- **LOAD_RES = DISPLAY_RUN = S1·S0**

Read it as the D equations' little sibling: the D clusters
decide where the machine *goes*; this cluster decides what the
machine *says* while it is there.

## Step 0 — flip the eight pins to outputs — **DONE**

Audit #12 found the eight pins (CTR_CLR, LOAD_ENTRY, LOAD_MUL,
LOAD_DIV, RUN_MUL, RUN_DIV, LOAD_RES, DISPLAY_RUN) already placed
on the left of the circuit — but they were **input-type** pins.
The decode cluster *produces* these lines, so each pin had to be
flipped to **output** type before anything wires into it. John
flipped them 2026-11-27 ("now they're output pins. BOOM. mic
drop."). An input pin is a driver: wiring a gate into one means
two drivers on one net, and Logisim will have opinions — that is
why this step came first.

## The recognizers — build these first

These are the named wires the eight lines are built from. Three
state decodes, two opcode decodes, three complements.

1. **Tap in_LOAD.** The D1 cluster's upper AND (labeled
   `S0*S1i`) already computes ¬S1·S0 — that output wire *is*
   in_LOAD. Run a branch off it (a junction dot on the wire
   between the AND and the D1 OR) and name it `in_LOAD`. No new
   gate: tapping a wire is fan-out, not a second computation.
2. **Tap in_EXECUTE.** Same trick on the D1 cluster's lower AND
   (labeled `S1*S0i`): its output wire is S1·¬S0. Branch it,
   name it `in_EXECUTE`.
3. **AND gate, 2 inputs, call it AND_DONE.** Inputs: D1's Q
   (S1) and D0's Q (S0). Output: a wire named `in_DONE`. This
   is the only new state decode — the D clusters never needed
   S1·S0, so nobody has built it yet.
4. **NOT gate, call it NOT_OP0 — or tap the FIN field's.** If
   you built the FIN field first, its NOT2 already makes ¬OP0:
   tap that wire and skip this gate. Otherwise build one NOT
   with input the OP0 pin, output a wire named `not_OP0`.
5. **AND gate, 2 inputs, call it AND_MUL.** Inputs: the OP1 pin
   and `not_OP0`. Output: a wire named `is_mul`. High exactly
   when OP is 10.
6. **AND gate, 2 inputs, call it AND_DIV.** Inputs: the OP1 pin
   and the OP0 pin. Output: a wire named `is_div`. High exactly
   when OP is 11. (On main, the ERR field already has this exact
   gate — the is-div recognizer. On the bench, build it
   standalone; the reuse happens when the box lands.)
7. **NOT gate, call it NOT_MD.** Input: the MUL_DONE pin.
   Output: a wire named `not_MUL_DONE`.
8. **NOT gate, call it NOT_DD.** Input: the DIV_DONE pin.
   Output: a wire named `not_DIV_DONE`.
9. **NOT gate, call it NOT_ERR.** Input: the ERR pin. Output: a
   wire named `not_ERR`.

## The eight lines — four wires, four ANDs

10. **CTR_CLR pin ← `in_LOAD`.** A plain wire. No gate.
11. **LOAD_ENTRY pin ← `in_LOAD`.** Same wire, second pin. The
    entry register and the counters reset on the same tick — one
    wire, two listeners.
12. **AND gate, 2 inputs, call it AND_LM.** Inputs: `in_LOAD`
    and `is_mul`. Output: the **LOAD_MUL** pin.
13. **AND gate, 2 inputs, call it AND_LD.** Inputs: `in_LOAD`
    and `is_div`. Output: the **LOAD_DIV** pin.
14. **AND gate, 3 inputs, call it AND_RM.** Inputs:
    `in_EXECUTE`, `is_mul`, `not_MUL_DONE`. Output: the
    **RUN_MUL** pin.
15. **AND gate, 4 inputs, call it AND_RD.** Inputs:
    `in_EXECUTE`, `is_div`, `not_ERR`, `not_DIV_DONE`. Output:
    the **RUN_DIV** pin.
16. **LOAD_RES pin ← `in_DONE`.** A plain wire.
17. **DISPLAY_RUN pin ← `in_DONE`.** Same wire, second pin.

Gate count: 7 ANDs, 4 NOTs (3 if the FIN field's ¬OP0 is tapped).
No flip-flops, no clock — like FIN, the cluster is
combinational: it answers the instant the state or the OP pins
change.

## Parking the machine — how to hold a state for the proof

The lines depend on state, so the proof parks the machine and
reads the pins. From a CLEAR pulse:

- **IDLE (00):** after CLEAR, before GO.
- **LOAD (01):** raise GO, one tick, lower GO.
- **EXECUTE (10):** from LOAD, one more tick.
- **DONE (11):** from EXECUTE, raise FIN, one tick.

## Proof — the eight lines, state by state

Set the state by the parking steps above, set OP and the hand
pins, read the eight output pins. Do not tick while reading —
the cluster has no memory.

| # | State | OP | MUL_DONE | DIV_DONE | ERR | Should read |
|---|-------|----|----------|----------|-----|-------------|
| 1 | IDLE | 00 | 0 | 0 | 0 | **all eight low** — IDLE drives nothing |
| 2 | LOAD | 00 | 0 | 0 | 0 | CTR_CLR **1**, LOAD_ENTRY **1**, rest 0 |
| 3 | LOAD | 10 | 0 | 0 | 0 | CTR_CLR **1**, LOAD_ENTRY **1**, LOAD_MUL **1**, rest 0 |
| 4 | LOAD | 11 | 0 | 0 | 0 | CTR_CLR **1**, LOAD_ENTRY **1**, LOAD_DIV **1**, rest 0 |
| 5 | EXECUTE | 10 | 0 | 0 | 0 | RUN_MUL **1**, rest 0 |
| 6 | EXECUTE | 10 | 1 | 0 | 0 | **all low** — MUL_DONE raised, the run is over |
| 7 | EXECUTE | 11 | 0 | 0 | 0 | RUN_DIV **1**, rest 0 |
| 8 | EXECUTE | 11 | 0 | 0 | 1 | **all low** — ERR up, the run never starts |
| 9 | EXECUTE | 11 | 0 | 1 | 0 | **all low** — DIV_DONE raised, the run is over |
| 10 | DONE | 00 | 0 | 0 | 0 | LOAD_RES **1**, DISPLAY_RUN **1**, rest 0 |

Row 8 is the divide-by-zero branch in its other clothes: FIN
takes EXECUTE to DONE in one tick *and* RUN_DIV never rises.
Both halves of the branch live in this sheet's proof — the FIN
field decides the leaving, this cluster decides the silence.

## Traps

1. **Tap, don't rebuild.** in_LOAD and in_EXECUTE already exist
   as the D1 cluster's AND outputs. A second pair of ANDs
   computing the same terms would work but would be two gates
   lying about being one idea — and the day one of them gets
   rewired and the other doesn't, the machine argues with
   itself. One wire, many listeners.
2. **in_DONE is new — don't hunt for it.** The D clusters never
   compute S1·S0 (their equations don't need it), so there is no
   existing wire to tap. AND_DONE is the one state decode you
   build from scratch here.
3. **The RUN lines watch the DONEs fall, not rise.** RUN_MUL
   needs ¬MUL_DONE, RUN_DIV needs ¬DIV_DONE — the line stays up
   *while the work is unfinished* and falls the tick the unit
   finishes. If a RUN line reads 0 in EXECUTE with the right OP,
   check the NOT on its DONE first.
4. **RUN_DIV needs ¬ERR too — not just ¬DIV_DONE.** Forgetting
   the ERR input is the one fault this cluster can hide: the
   line would rise on a divide-by-zero run, and the divider
   would be told to run on a zero divisor. Row 8 of the proof
   exists to catch exactly that.
5. **SUB is not a decode line.** SUB = ¬OP1·OP0, opcode-only,
   straight off the OP pins on main — the adder needs its mode
   set before LOAD, not during EXECUTE. Do not gate it on state,
   and do not look for it among these eight pins.

## After this step

The box is complete: a state register, a FIN field, and a voice.
The bench exams in the M7 sheet become full runs — watch the
eight lines pulse in the right states while the state pins walk
00 → 01 → 10 → 11. Then the control unit drops onto main as one
box, and the hand pins (GO, OP, FIN, the DONEs, ERR) become
wires to the real units.
