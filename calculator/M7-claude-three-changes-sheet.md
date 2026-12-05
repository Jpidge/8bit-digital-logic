# M7 — Claude's three changes, verified against your file

Source: Claude's diagnosis (Audit #36) — the state bits pass through DONE on the
LOAD→EXECUTE step, the converter eats a runt clock pulse, and the entry register
loads one edge too late. Every coordinate and wire below was traced from
`calculator_circruit-8b0a4d77.circ` (Audit #37) before this sheet was written.
One step in Part 1 is NOT in Claude's printed table — his PDF mangled a row.
It's flagged where it belongs.

All work is inside **control_unit**. Landmarks, so the coordinates mean something:

- Top flip-flop (610,280) = D1, holds S1. Bottom flip-flop (610,510) = D0, holds S0.
- AND (410,260): the LOAD AND — inputs D1 Qi (top), D0 Q (bottom); output is in_LOAD
  (CTR_CLR, and for now LOAD_ENTRY).
- AND (410,340): the EXECUTE AND — inputs D1 Q (top), D0 Qi (bottom); output is in_EXEC.
- AND (410,530): the IDLE·GO AND — inputs D1 Qi, D0 Qi, GO.
- AND (410,610): the FIN AND — inputs D1 Q (top), D0 Qi (middle), FIN (bottom).
- OR (550,320): D1's OR (upper). OR (550,550): D0's OR (lower). Don't mix them up.
- and_DONE (900,430): inputs D1 Q (top), D0 Q (bottom); output drives LOAD_RES and DISPLAY_RUN.

**Step 0 — save your backup first** (your call: work in the main project, revert
from backup if Logisim disagrees with Claude's simulator).

---

## Part 1 — Gray encoding: one state bit changes per step

New codes: IDLE 00 → LOAD 01 → EXECUTE 11 → DONE 10.
**Do all four edits as a set before testing anything.** Half-done, the machine
is worse than broken — it's wrong in ways that look like other bugs.

1. **AND (410,340)** — move its bottom input wire from D0's **Qi** output to D0's
   **Q** output. Top input stays on D1's Q.
   This gate now reads S1·S0 — it is both D1's second term and the EXECUTE decode,
   and EXECUTE is 11 now, so one move fixes both.
2. **and_DONE (900,430)** — move its bottom input wire from D0's **Q** output to
   D0's **Qi** output. Top input stays on D1's Q.
   This gate now reads S1·¬S0 = DONE under the new codes.
   ⚠️ **This step is the one Claude's printed table lost** (the row collapsed into
   the (410,340) row — that's why his table seems to describe two opposite swaps
   on one gate). Without it, LOAD_RES and DISPLAY_RUN fire during EXECUTE instead
   of DONE. The file proves the gate needs it: it currently reads S1·S0, which
   stops meaning DONE the moment the codes change.
3. **AND (410,610)** — move its middle input wire from D0's **Qi** output to D0's
   **Q** output. Then select the gate and turn ON the negation for its **third
   input** — the bottom one, the FIN wire — so a bubble appears on that input.
   This gate now reads S1·S0·¬FIN.
4. **OR (550,550)** — D0's OR, the lower one. Set its Number of Inputs to **3**.
   Wire the new middle input from the output of AND (410,260), the LOAD AND.
   Check the two old wires (from (410,530) above and (410,610) below) are still landed.

After Part 1, the wiring computes:
Next S1 = S0, and Next S0 = ¬S1·¬S0·GO + ¬S1·S0 + S1·S0·¬FIN.
Walk it once: IDLE waits for GO, LOAD always advances, EXECUTE waits for FIN,
DONE always comes home — and no step ever flips both bits.

## Part 2 — clock the state machine on the falling edge

Inside control_unit, the SYS_CLK pin (220,420) feeds exactly two things: the
clock ports of D1 (610,280) and D0 (610,510). Nothing else in the box uses it.

1. Break the wire where it leaves the SYS_CLK pin, before it splits to the two
   clock ports.
2. Put a NOT gate in the gap: SYS_CLK pin → NOT input; NOT output → the wire
   that runs on to both clock ports.
3. CLEAR's wire is untouched. Everything outside control_unit still runs on the
   rising edge — that's the point: the state settles while SYS_CLK is low, and
   the rest of the machine samples it on the rise.

Bonus this buys: CTR_CLR now rises and falls on falling edges, while the
converter's clock gate (SYS_CLK · …) is shut. The Audit #35 collision —
clear releasing into a high clock — can't be set up anymore.

## Part 3 — load the entry one edge earlier

The LOAD_ENTRY pin (1490,190) currently sits on the in_LOAD wire, shared with
the CTR_CLR pin and the in_LOAD tunnel. The IDLE·GO AND (410,530) currently
feeds only D0's OR.

1. Lift **only** the LOAD_ENTRY pin's wire off the in_LOAD net. CTR_CLR and the
   in_LOAD tunnel stay exactly where they are, on AND (410,260)'s output.
2. Run a new wire from AND (410,530)'s output to the LOAD_ENTRY pin.

LOAD_ENTRY now pulses while the machine sits in IDLE with GO up. The entry
register loads on the next rising edge, the state enters LOAD on the falling
edge, and the multiplier and divider sample the *fresh* entry during LOAD.
This is the fix for 13×11 coming out 169.

## Part 4 — OPTIONAL, separate fault: the IDLE light

Not one of Claude's three changes — his other flag, verified in the file: the
IDLE_STATE pin (240,550) is wired straight to the GO pin, so the IDLE LED on
main follows GO. True IDLE is both state bits at 0. Fix whenever you like:
disconnect IDLE_STATE from GO, add a 2-input AND fed by D1's Qi and D0's Qi,
and run its output to the IDLE_STATE pin.

---

## Retest — new run procedure (the clock moved, so the dance changed)

For every run:

1. Reset, then pulse CLEAR.
2. Set the entry value and OP.
3. Raise GO.
4. SYS_CLK **up** — the entry register loads on this edge.
5. SYS_CLK **down** — the machine enters LOAD on this edge.
6. Lower GO.
7. Keep ticking full up-down cycles until the state LEDs return to IDLE.
   MUL and DIV sit in EXECUTE for about 8 cycles. That's normal.

Exams, in this order:

- **ADD:** 3 + 5 = **8**
- **SUB:** 42 − 17 = **25** — SUBTRACT hand pin UP (automatic SUB is not part of this fix)
- **MUL:** 13 × 11 = **143** — if you get **169**, the entry is still stale; Part 3 is the suspect
- **DIV:** 45 ÷ 6 = **7 remainder 3**
- **Divide by zero:** divisor 0, OP = DIV → ERR lights, machine returns to IDLE, no hang
- **Back-to-back:** two runs in a row, no reset between

If ADD oscillates, stop — the Gray set is incomplete. Recheck Part 1's four
edits as a set before touching anything else.

*Verified against the file, Audit #37 (2026-11-28). Claude's results came from
his own simulator; Logisim has the final say.*
