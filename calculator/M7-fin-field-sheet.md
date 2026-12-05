# M7 — the FIN field (one wire that means "the picked work is finished")

**Status:** companion to the M7 control-unit sheet and the M7 truth
table. The sheet says EXECUTE leaves when "the picked work is
finished" — this sheet builds the wire that says so. Build it on
`control_bench`, prove it on its own, then land it in the D0
cluster. Same format as the other sheets — mechanism, build steps,
exams, traps.

## The mechanism, in one breath

FIN is one wire. It is high exactly when the operation the OP pins
picked is finished, and low while that operation is still running.
The state machine never reads OP, ERR, MUL_DONE, or DIV_DONE
directly — it reads only FIN. That is the whole point of the field:
five outside-world lines squeeze into one bit, and the conductor's
only question in EXECUTE is "FIN?"

| OP1 | OP0 | Op  | FIN is… |
|-----|-----|-----|---------|
| 0   | 0   | ADD | always 1 — the adder just *is* done |
| 0   | 1   | SUB | always 1 |
| 1   | 0   | MUL | MUL_DONE |
| 1   | 1   | DIV | ERR **or** DIV_DONE |

As an equation:

**FIN = ¬OP1 + OP1·¬OP0·MUL_DONE + OP1·OP0·(ERR + DIV_DONE)**

Read it as three recognizers OR'd together — the same "an AND
gate is a pattern-recognizer" idea from last night:

- **¬OP1** — recognizes "OP is 00 or 01" (ADD or SUB): finished
  immediately, no DONE to wait for.
- **OP1·¬OP0·MUL_DONE** — recognizes "OP is 10 and the multiplier
  is done."
- **OP1·OP0·(ERR + DIV_DONE)** — recognizes "OP is 11 and the
  divider is done *or* the run was refused." ERR high means the
  divide-by-zero shortcut: FIN goes high while the run never
  started, so EXECUTE lasts exactly one tick.

## Build it — six gates, pin to gate

On `control_bench`, with the OP1/OP0, MUL_DONE, DIV_DONE, and ERR
hand pins already there. Add one output pin, **FIN**, so you can
read the field on its own before it lands anywhere.

1. **NOT gate, call it NOT1.** Input: the OP1 pin. Output: a wire
   named `not_OP1`. This wire is the whole first recognizer — it is
   high whenever OP is 00 or 01.
2. **NOT gate, call it NOT2.** Input: the OP0 pin. Output: a wire
   named `not_OP0`. Keep it separate from NOT1 — each NOT makes
   exactly one complement.
3. **AND gate, 3 inputs, call it AND_B.** Inputs, in any order:
   the OP1 pin, the `not_OP0` wire, the MUL_DONE pin. Output: a
   wire named `mul_finished`. High only when OP is 10 *and* the
   multiplier raised DONE.
4. **OR gate, 2 inputs, call it OR_C.** Inputs: the ERR pin and
   the DIV_DONE pin. Output: a wire named `div_finished`. High
   when the divider finished *or* the run was refused.
5. **AND gate, 3 inputs, call it AND_C.** Inputs: the OP1 pin,
   the OP0 pin, the `div_finished` wire. Output: a wire named
   `div_term`. High only when OP is 11 *and* the divider is done
   or refused.
6. **OR gate, 3 inputs, call it OR_FIN.** Inputs: `not_OP1`,
   `mul_finished`, `div_term`. Output: the **FIN** pin.

Six gates: 2 NOTs, 2 ANDs (3-input), 2 ORs (one 2-input, one
3-input). No flip-flops, no clock — the field is combinational,
it answers the instant its inputs change.

## Where FIN lands

FIN goes into **one term of the D0 cluster only** — the AND that
recognizes "in EXECUTE and finished": **S1·¬S0·FIN**, feeding the
bottom OR that drives the S0 flip-flop's D input.

FIN does **not** enter the D1 equation at all. The D1 equation
(¬S1·S0 + S1·¬S0) has no FIN in it, because FIN only decides
*whether EXECUTE stays or leaves* — and leaving EXECUTE is a
change to S0, not S1. If you find yourself wiring FIN into the
top cluster, stop: that wire belongs to the bottom one.

## Proof — FIN on its own, before it touches the D0 cluster

Set OP and the hand pins, read the FIN pin. Do not tick the clock
for these — the field has no memory, it answers immediately.

| # | OP1 | OP0 | MUL_DONE | DIV_DONE | ERR | FIN should read |
|---|-----|-----|----------|----------|-----|-----------------|
| 1 | 0   | 0   | 0        | 0        | 0   | **1** — ADD is done at once |
| 2 | 0   | 1   | 0        | 0        | 0   | **1** — SUB is done at once |
| 3 | 1   | 0   | 0        | 0        | 0   | **0** — MUL still running |
| 4 | 1   | 0   | 1        | 0        | 0   | **1** — MUL_DONE raised |
| 5 | 1   | 1   | 0        | 0        | 0   | **0** — DIV still running |
| 6 | 1   | 1   | 0        | 1        | 0   | **1** — DIV_DONE raised |
| 7 | 1   | 1   | 0        | 0        | 1   | **1** — refused, no run, still finished |

Row 7 is the divide-by-zero shortcut: FIN high with DIV_DONE low
and no run ever started. If row 7 reads 0, the ERR pin is not
reaching OR_C — check that OR first.

If you want to watch FIN move before you wire it, the M7
simulator Space (m7-see-the-conductor) has this exact table live
in its FIN selector — poke the opcode and the hand pins there,
then build what you just watched.

## Traps

1. **¬OP0 is its own NOT gate — not a Qi pin.** The flip-flops'
   Qi outputs are ¬S1 and ¬S0: complements of the *state* bits.
   OP complements need their own NOT gates (NOT1, NOT2 above).
   Same shape, different wires — the exact snag from last night's
   two-tables talk. If a NOT's input is a flip-flop pin, it is the
   wrong NOT.
2. **ERR and DIV_DONE join in the OR *before* the AND.** Do not
   AND ERR with OP1·OP0 in one gate and DIV_DONE with OP1·OP0 in
   another and forget one of them — both roads out of EXECUTE for
   DIV must feed the single `div_finished` wire.
3. **FIN knows nothing about state.** It does not check whether
   the machine is in EXECUTE, and it must not — the "are we in
   EXECUTE" part is S1·¬S0's job, in the D0 term FIN lands in.
   A FIN that also reads S bits is a FIN doing two jobs badly.
4. **On main, reuse the is-div wire.** The ERR field already has
   an OP1·OP0 gate on main (it is the is-div recognizer). When the
   control unit lands as a box, FIN's AND_C can take that wire
   instead of rebuilding OP1·OP0. On the bench, build it
   standalone — the bench has no ERR field to borrow from.

## After this step

FIN lands in the D0 cluster (S1·¬S0·FIN), and the bench exams in
the M7 sheet — ADD, MUL, DIV, ERR, back-to-back — become runnable:
EXECUTE will wait exactly as long as the picked work takes, and
not one tick longer.
