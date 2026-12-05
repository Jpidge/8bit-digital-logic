# Telnet Front-End — Phase 3 Sheet: the session sequencer

_Specced 2026-11-29 ~07:30 CT, after the Phase 2 bench was built and audited (Audit #54). The bench proved the receiver and the digit accumulator; this phase teaches the front-end to run a whole session: operator, throwaway, equals, reply._

## What it proves

Type `13*11=` in PuTTY and watch the calculator run itself — GO pulses, the throwaway loads the accumulator, the real run multiplies, and `143` comes back as text. Success is the full session with no hand on GO, LOAD_ACC, or the OP pins.

## What Phase 3 starts from

The bench as built in `telnet-bench.circ` (Audit #54), not the Phase 2 sheet's first draft — the bench that exists is the automatic one:

- **Receiver:** SEEN, one d_ff_nand, D = AVAIL, clocked on NCLK (the falling edge). RD = WR = SEEN.Q. One byte pops per clock cycle; SEEN holds the byte on OUT until the next pop.
- **Digit classifier:** two Subtractors. IS_DIGIT = (byte ≥ 0x30) AND (byte ≤ 0x39). The digit's value comes from the first Subtractor's DIFF through a Splitter, bits 0–3.
- **NUM:** eight d_ff_nand cells. D = 10·NUM + digit (your adder, twice). Clock = NCLK AND LOAD, where LOAD = SEEN.Q AND IS_DIGIT. Clear = CLEAR. Pre parked on Constant 1.
- **The echo is gone in this phase.** In the bench, OUT is wired back to IN and WR follows SEEN.Q. Both wires come off: IN becomes the reply serializer's output, WR becomes the serializer's strobe. RD stays SEEN.Q.

**New words, defined once:**
- **ACTIVE** — 1 while a telnet session is live, from the first digit typed until the reply finishes. Drives the entry mux on main (E = NUM while ACTIVE).
- **BUSY** — the flip-flop inside telnet_front that holds ACTIVE. Same species as disp_seq's BUSY.
- **OP latch** — two d_ff_nand cells holding the recorded operator: OP0 and OP1, in the machine's encoding (ADD 00, SUB 01, MUL 10, DIV 11).
- **KEY strobe** — a one-cycle pulse, SEEN.Q AND (one key's match), that says "this byte is that key, act on it now."
- **The ring** — the sequencer's stages, R0 through R9, one d_ff_nand each, on the counter_9ring / disp_seq recipe: clear presets R0 through a NOT onto its active-low pre, the rest clear to dark, each stage's D is the previous stage's Q, with sticky stages that hold until their wait condition is true.

## Parts (new, inside telnet_front)

- 6 Comparator components (Arithmetic library), width 8, one per key: `+` 0x2B, `-` 0x2D, `*` 0x2A, `/` 0x2F, `=` 0x3D, `c` 0x63. A = the OUT bus, B = a Constant with the key's byte. Take only the **=** output — verified by probe 2026-11-29: a Comparator's = output sits at its loc point, A at (−40,−10), B at (−40,+10), and it reads 1 exactly when A equals B.
- 1 BUSY d_ff_nand, 2 OP-latch d_ff_nand, 10 ring d_ff_nand (R0–R9), 5 serializer-ring d_ff_nand (SER0–SER4).
- 3 fa8b (your adder): one each for hundreds, tens, ones + 0x30.
- 1 Multiplexer, 8-bit data, 3 select bits, 8 inputs — the reply byte mux.
- AND/OR gates as the equations below need. House style throughout: negate a gate input (bubble) instead of adding a NOT gate, except where a NOT is named.

## Build, in order

### 1. The key classifier

Six Comparators, all with A on the OUT bus. Their = outputs are six wires: ADDKEY, SUBKEY, MULKEY, DIVKEY, EQKEY, CKEY.

- **ANYOPKEY** = OR of the four operator keys.
- **OPKEY strobe** = SEEN.Q AND ANYOPKEY. **EQ strobe** = SEEN.Q AND EQKEY. **C strobe** = SEEN.Q AND CKEY.
- A byte is exactly one of: a digit (the loader takes it), an operator key, `=`, `c`, or something else, which is consumed silently — the loader and the classifier both watch the same OUT bus and never fight, because IS_DIGIT and the key matches can never be 1 together.
- Operator keys only count in the right phase — the ring gates them (step 3). A second operator key typed after the first is ignored until `=` or `c`; v1 takes the first operator and holds it. An operator typed before any digit is ignored too, because BUSY is only set by a digit — a session starts with a number, not a key. Say so in the sheet's margin, not as a bug to fix later.

### 2. The OP latch

Two cells. Clock = NCLK AND OPKEY strobe (the valve pattern, same as NUM's gated clock). Clear = CLEAR, pre = Constant 1.

- **D0** = OR(SUBKEY, DIVKEY). **D1** = OR(MULKEY, DIVKEY). Check it against the encoding: ADD 00, SUB 01, MUL 10, DIV 11 — D0 is 1 for SUB and DIV, D1 is 1 for MUL and DIV. The latch samples on the falling edge of the key's cycle, while OUT is still holding the byte.
- The latch's outputs do **not** go straight to main. They go through the throwaway gate (step 4): the OP pins out of telnet_front are the latch AND NOT R1.Q, so the throwaway run always sees ADD (00).

### 3. BUSY and the ring

- **BUSY:** D = (LOAD OR BUSY.Q) AND NOT REPLY_DONE. LOAD is the digit loader's strobe (SEEN.Q AND IS_DIGIT) — the first digit sets BUSY, and BUSY stays set until the reply finishes. Clock NCLK, clear CLEAR, pre Constant 1. **ACTIVE = BUSY.Q**, out to main.
- **The ring:** R0–R9, all clocked on NCLK. Clear line SCLR = BUSY.Qi OR CLEAR, so the ring is held cleared whenever idle — R0 preset through a NOT onto its active-low pre (the marker parks in R0), R1–R9 clear to dark, their pre pins on Constant 1. R0's D holds the marker while it waits: R0.D = R0.Q AND NOT OPKEY strobe. Every other stage's D is the previous stage's Q, except the sticky waits, which hold: Rn.D = Rn.Q AND NOT (its wait condition), and the next stage takes Rn.Q AND (its wait condition).
- The ring is the same species as disp_seq's, and the same discipline applies: every stage output is a pulse of known length, waits are sticky stages, and the return to R0 comes from BUSY falling and SCLR re-presetting the ring — there is no wrap wire.

### 4. The stages, what each does

| Stage | Name | Output while marked | Advances when |
|---|---|---|---|
| R0 | wait-operator | — | OPKEY strobe |
| R1 | throwaway GO | GO = 1, OP forced to ADD | after one tick |
| R2 | wait-IDLE | — | conductor IDLE is 1 |
| R3 | LOAD_ACC | LOAD_ACC = 1 | after one tick |
| R4 | clear NUM | NUMCLR = 1 (inside only) | after one tick |
| R5 | wait-equals | — | EQ strobe |
| R6 | run GO | GO = 1, OP = latch | after one tick |
| R7 | wait-SEQ_RUN-high | — | SEQ_RUN is 1 |
| R8 | wait-SEQ_RUN-low | — | SEQ_RUN is 0 |
| R9 | reply | serializer enabled | serializer done |

- **GO out** = OR(R1.Q, R6.Q). One OR gate. The GO pulse is high for exactly one full clock cycle: the stage's output rises just after a falling edge, and the conductor samples it on the next falling edge — the straddle the run procedure already trusts.
- **LOAD_ACC out** = R3.Q. One tick, in IDLE, after the throwaway — the revised run order: the accumulator captures on that tick, and NUM is still holding A during it.
- **NUMCLR** = R4.Q, into an OR on the NUM cells' clr line: clr = CLEAR OR NUMCLR. The clear comes the tick after the capture, never during it. (In the bench the cells' clr is the CLEAR tunnel directly; this OR replaces that tunnel on the cell side. SEEN, BUSY, and the ring keep the plain CLEAR tunnel.)
- **SUBTRACT out** = (NOT OP1_out) AND OP0_out, from the gated OP pins — never from the raw latch. During the throwaway the gated OP is 00, so SUBTRACT is 0 even when the latched OP is SUB; during the real run it is the latch's SUB bit. One AND gate with a negated input.
- **R7 and R8, why two waits:** the display sequence starts a few ticks after the conductor's DONE, so at R7's entry SEQ_RUN is still low. R7 waits for it to rise (the sequence started), R8 waits for it to fall (the sequence finished, the BCD digits are final). If you type `=` very fast — inside a second of the operator key — the throwaway's display may still be running when R7 is entered; the two waits still come out right, because a wait that is already true passes at once and the other still waits for the fall. If the edge watch misbehaves on the bench, the fallback is a 14-tick delay ring in place of R7–R8, counted from the conductor's DONE.
- **REPLY_DONE** = SER4.Q (the serializer's last stage), and it is what clears BUSY — which re-asserts SCLR, re-presets the ring to R0, and drops ACTIVE. The session ends the tick the LF goes out.

### 5. The reply serializer

- **The digits:** tap the BCD hundreds, tens, ones lines that already feed the displays — three 4-bit buses, new input pins on telnet_front. Three adders, one per digit: A = the digit bus zero-extended to 8 bits (bits 4–7 on Ground), B = Constant 0x30, C0in = Ground. Outputs are the ASCII bytes for the three digits.
- **SEND conditions:** SEND_H = OR of the four hundreds bits (1 when hundreds is nonzero). SEND_T = SEND_H OR (OR of the four tens bits). SEND_O = 1, always. A digit whose SEND is 0 still takes its tick, but WR stays low for it — one wasted tick per skipped zero, invisible to the user, and no skip logic in the ring.
- **The byte mux:** 8-bit data, 3 select bits, 8 inputs. Inputs 0, 1, 2 are the three ASCII digits; 3 is Constant 0x0D (CR); 4 is Constant 0x0A (LF); 5, 6, 7 are Constants 0x45 (`E`), 0x72 (`r`), 0x72 (`r`). Select comes from the serializer ring's one-hot outputs. Normal path (ERR = 0): SEL0 = SER1 OR SER3, SEL1 = SER2 OR SER3, SEL2 = SER4 — that counts steps 0 through 4 in binary. When ERR is up at reply time, steps 0–2 must select inputs 5–7 instead (101, 110, 111), while steps 3–4 stay put — the remap is: SEL2 = SER4 OR (ERR AND (SER0 OR SER1 OR SER2)); SEL1 = SER2 OR SER3 OR (ERR AND SER1); SEL0 = SER3 OR (SER1 AND NOT ERR) OR (ERR AND (SER0 OR SER2)). Check each against the step table before you trust it; the table is the spec, the gates follow it.
- **The serializer ring:** SER0–SER4, clocked on NCLK, clear = NOT R9.Q (held cleared unless replying), stage 0 preset through a NOT onto its pre, same recipe as the main ring. SERn.Q marks step n. **WR out** = R9.Q AND SERn.Q AND SEND_n, per step. **IN out** = the byte mux output, always driven; WR is what decides a byte actually goes out. The byte is stable through the rising edge because the ring changes only on falling edges — the same relationship as the receiver, mirrored.
- **Step table (step → byte, normal / ERR up):** 0 → hundreds ASCII / `E`; 1 → tens ASCII / `r`; 2 → ones ASCII / `r`; 3 → CR / CR; 4 → LF / LF. Reply is `143` + CR LF, or `Err` + CR LF. The ones digit is always sent, so a result of 0 replies `0`.

### 6. The `c` key, and the abandoned session

- **CLEAR out** = C strobe (SEEN.Q AND CKEY), straight to the doorstep OR on main's CLEAR. It is a short pulse — it rises with SEEN.Q and falls when SEEN clears itself, because the front-end's own CLEAR pin is fed by main's CLEAR net. That is enough: CLEAR is clockless, and every clr in the machine zeroes the instant the level arrives. Bench check: type `c` mid-session and watch the conductor's S bits fall to IDLE and ACTIVE drop. If the pulse ever proves too short to see, the fallback is a one-tick latch holding CLEAR out for a full cycle.
- If the user walks away mid-session — digits typed, no operator, no `=` — BUSY stays set and ACTIVE stays 1. That is the design, not a leak: `c` is the escape hatch, and the sheet says so where the user can find it.

## New pins on telnet_front (for Phase 4)

- **In:** DONE10 (tunnel "DONE 10"), IDLE (the conductor's IDLE pin), SEQ_RUN (disp_seq's SEQ_RUN pin), ERR (the ERR net), BCD_H[3:0], BCD_T[3:0], BCD_O[3:0].
- **Out:** GO, LOAD_ACC, OP0, OP1, SUBTRACT, ACTIVE, CLEAR. NUM0–NUM7 stay as built.
- **On main (Phase 4, already mapped in the design sheet):** the entry mux bank (8-wide 2:1, select = ACTIVE), the GO and LOAD_ACC doorstep ORs, the OP mux (hand pins normally, OP0/OP1 in session), the SUBTRACT and CLEAR doorstep ORs. The hand controls keep working whenever ACTIVE is 0.

## Bench exams (Phase 3 proves itself on main — there is no separate bench; the hand controls stay live, so every step below is reversible by typing `c`)

1. **Classifier:** type `+` and watch the OP latch LEDs (temporary LEDs on OP0/OP1 while benching) read 00; `-` reads 01; `*` reads 10; `/` reads 11. Type `a`: the latch does not move.
2. **Throwaway:** type `13+` and watch GO pulse once, the conductor walk IDLE → LOAD → EXECUTE → DONE → IDLE, then LOAD_ACC pulse once. The accumulator holds 13 and the display shows 13.
3. **The run:** type `11=` and watch GO pulse once with the latched OP, the conductor run, and the display sequence finish (SEQ_RUN rises, then falls).
4. **The reply:** `143` arrives in PuTTY, then CR LF. No echo of the typed digits — the echo wire is gone, and that is the proof it is gone.
5. **Divide by zero:** `5/0=` replies `Err`.
6. **Leading zeros:** `c`, then `007+1=` replies `8`.
7. **Back to back:** `1+1=2+2=` replies `2`, then `4`, with no `c` between them.
8. **Abandoned session:** type `99`, then `c`. ACTIVE drops, the entry mux gives the hand controls back.

## What this sheet does not decide

- The exact tick the GO pulse lands on relative to the conductor's falling edge is a bench question: step the clock by hand once, watch the S bits, and trust what they do over this sheet.
- The serializer's ERR remap equations are given in step 5, but check them against the step table yourself before you build them — a wrong select bit sends the wrong byte, and the table is the authority.
- Phase 4 (the main hookup and the telnet exam battery) is already mapped in the design sheet; this sheet is only what changes inside telnet_front.
