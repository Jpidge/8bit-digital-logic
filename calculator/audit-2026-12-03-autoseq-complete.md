# Audit — 2026-12-03, John's file `calculator_circruit-283786a4.circ`

Scope: auto_seq (finished by John today) audited net-by-net against
`auto-seq-build-sheet.md`, plus the auto_seq instance's wiring on main.
Method: static net audit (script `~/workspace/.scratch/audit9/autoseq_audit.py`),
calibrated against the 2026-12-02 morning file (reproduced its verified
step-2/step-3 state exactly: 39/55 there, with all failures in the parts John
hadn't built yet). Port geometry includes the Logisim negation-bubble rule
(a negated gate input's port sits 10px further out), verified against every
negated gate in the delivered widened file and this one.

## auto_seq circuit — 56/56 checks pass

- Parts: 11 d_ff_nand (ARM, CATCH, S0–S8), 29 gates, 9 Constants, 3 Grounds.
  Ring sits in one clean row, S0 at (390,610) through S8 at (1660,610).
- Step 2: clock bus = NOT(SYS_CLK) reaches clk of ARM + S0–S8; CLEAR reaches
  clr of ARM + S1–S8; S0 exception exact (pre = NOT(CLEAR), clr = Ground, no
  Constant); Constants on pre of ARM + S1–S8; CATCH pre has no Constant.
- Step 3 (the front end, open this morning — now complete): CATCH D and clk
  grounded; CATCH pre = NOT(START); ARM D = NOT(CATCH output); CATCH clr =
  OR(NARM, CLEAR); LAUNCH = ARM output AND CATCH output; NOT-LAUNCH present.
- Step 4: SEQ_RUN inverter present.
- Step 5: all nine stage D equations match the sheet exactly, S0 through S8,
  including both SEQ_RUN wait stages and the S8→S0 return term.
- Step 6: AGO = OR(S1, S6); FORCEADD = the 4-input OR of S1, S2, S3, S4
  (inputs in order, top to bottom); ALACC wired straight to S4; READY
  straight to S5.
- Global: every wire endpoint on the 10px grid; zero double-branch junction
  traps. Appearance order on the box matches the sheet: west SYS_CLK, CLEAR,
  START, IDLE, SEQ_RUN; east AGO, ALACC, FORCEADD, READY.

Verdict: connection-for-connection identical to the design that passed the
222/222 v5 simulation verification. auto_seq is COMPLETE.

## main — the instance is wired, and wired right

Instance at (4600,2040). Inputs (west side, x=4380):

- SYS_CLK ← machine SYS_CLK tunnel net. CLEAR ← CLEAR net.
- START ← his START hand pin via START tunnels.
- IDLE ← IDLE_00 tunnel net (control unit's idle state, LED on the panel).
- SEQ_RUN ← SEQ_RUN tunnel net, which is driven by disp_seq's SEQ_RUN
  output (disp_seq instance at (4590,1860); its SEQ_RUN port joins the
  SEQ_RUN tunnels at (4610,1860) / (4360,2120)). On main there is nothing to
  poke: the display sequencer raises the signal itself. This is the answer
  to John's midnight question — the bench exams assume a hand pin because
  the bench has no disp_seq.

Outputs (east side, x=4600):

- AGO → bottom input of the GO OR gate (top input is the HGO hand tunnel);
  the OR drives the GO tunnel.
- ALACC → top input of the LOAD_ACC OR gate (bottom is HLACC); drives the
  LOAD_ACC tunnel.
- FORCEADD → vertical bus at x=4630 with taps landing exactly on the
  negated (bubble) input ports of the two OP AND gates at (4690,2130) and
  (4690,2170): OP0 = HOP0 · NOT(FORCEADD), OP1 = HOP1 · NOT(FORCEADD) —
  the same mux semantics as the delivered design (whose gates face south,
  so its negated leg sits on the side input instead of the bottom one).
  Auditor's note: these taps first read as a 10px miss; the delivered file
  proved the ports sit at the bubble points. No fault.
- READY → READY tunnel net with an LED at (4200,2150) and a tunnel at
  (4750,2200).

## Rest of the file

- disp_seq: components and wires identical to this morning's file (the byte
  difference is serialization noise only).
- Every other circuit byte-identical to this morning's upload. Only main
  and auto_seq changed — John's own work.

## Remaining proof

Static equivalence is established. The live end-to-end exam is now the
two-press run on the whole machine: tap START, watch the throwaway ADD run,
the display sequence, the A-load and READY lighting; tap again and the real
OP runs. That run, passing, closes auto_seq entirely.

## Resolution — 2026-12-03 ~00:32, live exam result

John ran the exams on main. All pass, including the back-to-back pair, once
"OP = SUB" is translated into his panel's own vocabulary: raise SUBTRACT.

Why the sheet's parenthetical (OP1=0, OP0=1) alone produced 59 (= 42 + 17):
in John's machine the OP bits go to the control unit only — they never
reach the adder. Subtraction is steered by a separate hand line: Pin
SUBTRACT at (3700,2220) → Tunnel[SUBTRACT] → the adder instance's C0in port
at (3120,1260), with nothing else on the net. C0in is the adder's subtract
control (B inversion + carry-in). With SUBTRACT down, OP=01 still adds.

The delivered design automates this (its SUBTRACT pin feeds an HSUB tunnel
pair into the logic); John's panel kept the manual line, which is why his
Nov 29 hand battery always passed — he raised SUBTRACT as part of setting
up a SUB run. Exam procedure on main, going forward: after READY, set the
second entry and raise SUBTRACT, then START.

Verdict: the two-press back-to-back exam PASSES live on main. auto_seq is
complete, integrated, and behaviorally verified. Closed.
