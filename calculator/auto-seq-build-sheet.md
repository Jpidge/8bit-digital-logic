# auto_seq — Build Sheet: the two-press run automator

_Audited 2026-12-01 from the delivered files (`calculator-widened-automated.circ` and `calculator-new-subcircuits.circ` — the two copies of auto_seq in them are identical, component for component and wire for wire). This sheet is for building your own auto_seq from your own parts. The prebuilt one stays in its box; nothing here asks you to copy it onto your main._

_Update, 2026-12-01: step 3 now builds the **pushbutton front end** — a tap-catcher latch (CATCH) in front of ARM, the variant chosen after the base sheet was written. START is now a true pushbutton: a tap however brief is remembered until the ring collects it; the press no longer has to straddle a tick. The ring (steps 4–6) is unchanged from the audited prebuilt, wire for wire — a net-by-net audit of the pushbutton build against the delivered auto_seq shows differences only in the front-end nets. The front end itself was verified in real Logisim v5.0.0 with a 222-row test-vector battery (the original two-press procedure, a tap with the ticks stopped, a tap at READY, taps at random clock phase, mid-run taps, a long hold, and the CLEAR cases): **Passed 222, Failed 0**._

## What it does

auto_seq presses the buttons for you, in the right order, at clock speed. It replaces the hand procedure — raise GO, tick, lower GO, wait out the run, tick LOAD_ACC, then do it all again for the real calculation — with two presses of one button:

1. Set the first number on the entry switches. **Press START.**
2. The machine runs a throwaway ADD by itself, loads the accumulator from the result (the A-load), and lights **READY**.
3. Set the second number and the OP switches. **Press START again.**
4. The machine runs the real calculation and stops at the answer. READY stays dark; the machine is back where it started, ready for the next pair of numbers.

Inside, auto_seq is a ring of nine stages with a token that walks around it, the same species as the display sequencer's ring. The first press walks the token through the A-load half of the ring (stages S0–S5); the second press walks it through the run half (S5–S8 and home to S0). Three stages do the visible work: S1 and S6 fire GO, S4 fires LOAD_ACC, S5 lights READY.

**New words, defined once:**

- **Stage / token** — the ring is nine d_ff_nand flip-flops, S0 through S8. Exactly one of them holds a 1 at a time; that 1 is the token, and whichever stage holds it decides what the machine is doing right now. A stage whose flip-flop output is 1 is "lit."
- **LAUNCH** — a pulse, one clock period long at most, made inside auto_seq each time START is freshly pressed. A tap counts: step 3's catcher latch remembers the press, so LAUNCH goes live the moment you tap and stays live until the next falling tick collects it. Holding START down does not stretch it and does not make another one. LAUNCH is what knocks the token out of a waiting stage.
- **SEQ_RUN** — an input that comes from the display sequencer (disp_seq). It is 1 while a display sequence is running. auto_seq uses it as a waiting signal: two of its stages exist just to sit still until the display has started, and two more sit still until the display has finished.
- **AGO** — auto_seq's GO output. On main it is OR'd with your hand GO pin, and the OR's output is what feeds the control unit. Either source can say GO.
- **ALACC** — auto_seq's LOAD_ACC output, OR'd with your hand LOAD_ACC pin the same way.
- **FORCEADD** — while the token is in the first half of the ring (S1–S4), FORCEADD is 1 and main forces the OP switches to read ADD (00), no matter where they are set. That is what makes the A-load run a throwaway ADD. When the token reaches S5, FORCEADD drops and your OP switches reach the control unit again, in time for the second press.

## Parts (all yours, nothing new to learn)

- 11 × **d_ff_nand** — nine for the ring (S0–S8), one for ARM, one for CATCH (the tap-catcher latch, step 3).
- 13 × AND gate, narrow (size 30), 2 inputs.
- 8 × OR gate, narrow (size 30), 2 inputs.
- 1 × OR gate, medium (size 50), **4 inputs** — the FORCEADD collector.
- 7 × NOT gate, narrow (size 30).
- 9 × Constant (default value 1) — one parked on the `pre` pin of ARM and of S1–S8. (CATCH gets no Constant: its `pre` is the set input, driven by a gate — step 3.)
- 3 × Ground — one on S0's `clr` pin (stage S0 is the one exception to the clear pattern; step 2 explains), two on CATCH (its `D` and `clk` pins, so it can never be clocked).
- 5 input pins, 4 output pins.
- On main, for the hookup (step 8): 2 × OR gate (size 30), 2 × AND gate (size 30) with the bottom input negated (bubbled), 1 × LED, 1 × input pin for START.

**d_ff_nand port map** (same as everywhere else in your machine): for a d_ff_nand placed at (x, y), `pre` is at (x, y+20), `D` at (x, y+40), `clk` at (x, y+60), `clr` at (x, y+80), the flip-flop output at (x+90, y+20), and Qi at (x+90, y+40). `pre` is active-low: a Constant 1 parks it, a 0 would pin the output at 1. `clr` is clockless: a 1 on `clr` zeroes the flip-flop immediately, no tick needed. In this sheet, "S3's output" means the flip-flop output of stage S3.

**Gate port map** (all gates face east): a narrow 2-input gate placed at (x, y) takes its top input at (x−30, y−10), its bottom input at (x−30, y+10), and its output is the point (x, y). A narrow NOT takes its input at (x−30, y). The one medium 4-input OR at (x, y) takes its inputs, top to bottom, at (x−50, y−20), (x−50, y−10), (x−50, y+10), (x−50, y+20).

## Layout

Build it as a bench circuit first, exactly like the other sequencers. The coordinates below are the delivered layout — signal flows left to right, the ring flip-flops sit in one row at y=700, each stage's D-logic sits in the column above its flip-flop, clock and clear run as horizontal buses. You can lay it out differently; the connections are what matter, and every connection below is named by the parts it joins, not by coordinates.

- Input pins down the left edge: SYS_CLK (150,150), CLEAR (150,200), START (150,250), IDLE (150,300), SEQ_RUN (150,350).
- NOT gates: clock inverter (300,150), START-set inverter (300,230), ARM-D inverter (300,290), SEQ_RUN inverter (300,350), CLEAR inverter (300,620), ARM inverter for the catcher clear (560,470).
- ARM d_ff_nand at (400,480). CATCH d_ff_nand at (860,560), with a Ground sitting on its `D` point (860,600) and a Ground on its `clk` point (860,620). CATCH's clear OR gate at (1040,630). LAUNCH AND at (760,320). LAUNCH inverter (a NOT) at (1100,340).
- Ring flip-flops S0–S8 at (500,700), (800,700), (1100,700), (1400,700), (1700,700), (2000,700), (2300,700), (2600,700), (2900,700) — 300 apart.
- Output pins on the right: AGO (3300,200), ALACC (3360,250), FORCEADD (3520,300), READY (3480,350). Output OR gates at (3150,300) and (3150,420).

## Build, in order

### 1. The pins

Place the five input pins and label them exactly: **SYS_CLK**, **CLEAR**, **START**, **IDLE**, **SEQ_RUN**. Place the four output pins and label them **AGO**, **ALACC**, **FORCEADD**, **READY** (each pin's type set to output).

About IDLE: in the delivered circuit this pin is a spare — it is wired to nothing inside auto_seq. (On the delivered main it is fed from the control unit's IDLE output, and the signal arrives at a pin that goes nowhere.) Keep the pin if you want your box to match the delivered one's shape; leave it off entirely if you don't. Nothing in the steps below ever mentions it again, because nothing connects to it.

### 2. Clock, clear, and the one deliberate exception

- Place a NOT gate at (300,150). Wire SYS_CLK to its input. Its output is the clock bus for the whole circuit: wire it to the `clk` pin of ARM and of all nine ring flip-flops, S0–S8. Because the flip-flops are clocked on this inverted clock, every stage changes on the **falling** edge of SYS_CLK — the house rule for every sequencer in this machine.
- Wire the CLEAR pin straight to the `clr` pin of ARM and of S1–S8 (eight flip-flops — note that S0 is not in this list).
- Place a NOT gate at (300,620). Wire CLEAR to its input. Wire its output to S0's `pre` pin.
- Place a Ground and wire it to S0's `clr` pin.
- Place a Constant exactly on the `pre` pin point of ARM, and one exactly on the `pre` pin point of each of S1–S8 (nine Constants; each sits on the port point and conducts with no wire — the coincident-connection convention you already use). S0 gets no Constant; its `pre` is the CLEAR inverter's job, two steps up.
- CATCH (built in step 3) is the second exception: it takes neither the clock bus nor CLEAR directly. Its `clk` is grounded, and its `clr` is fed by an OR of CLEAR and a signal from ARM — so CLEAR still reaches it, one gate removed. Wire it in step 3, not here.

What this buys: a CLEAR pulse zeroes ARM and S1–S8 through their `clr` pins, and at the same moment it presets S0 to 1 through its active-low `pre`. So after CLEAR, the token is sitting in S0 and nowhere else. That is the ring's rest state, and it is why S0 is wired differently from its eight brothers: S0 is the home stage, and CLEAR has to put the token *into* it, not just empty the others.

### 3. CATCH, ARM and LAUNCH — the pushbutton front end

START is a true pushbutton in this build. A catcher flip-flop, CATCH, sits in front of ARM and remembers a press — even a tap that begins and ends between two ticks — until the ring collects it. Five parts do the work: CATCH itself, two new NOT gates, one new OR gate, and the LAUNCH AND that was already there.

**CATCH — the catcher latch.** Place a d_ff_nand at (860,560) and wire it as a pure preset/clear latch — it is never clocked:

- `clk` pin: place a Ground exactly on the `clk` port point (860,620). It sits on the point and conducts with no wire, same convention as the Constants.
- `D` pin: place a Ground exactly on the `D` port point (860,600).
- `pre` pin: this is the set input — do **not** park a Constant on it. It is driven by the NOT gate two bullets down.
- `clr` pin: driven by the OR gate two bullets down.
- Qi: leave bare, like every other flip-flop in this circuit.

**The set line.** Place a NOT gate at (300,230). Wire the START pin to its input. Wire its output to CATCH's `pre` pin. Call this signal **NOT-START**: while START is up, NOT-START is 0, and 0 on `pre` sets CATCH. Because `pre` acts on the latch itself (it is a level input, not a clocked one), CATCH sets the moment you press and *stays* set after you let go — its clock is grounded, so nothing can ever clock the set back out. Only its `clr` pin can empty it.

**ARM — unchanged but for one wire.** ARM is the d_ff_nand at (400,480); its `clk`, `clr`, and `pre` are already wired from step 2. Place a NOT gate at (300,290). Wire **CATCH's flip-flop output** to its input (in the first version of this sheet this inverter read the START pin — that is the one wire that moved). Wire its output to ARM's `D` pin. So ARM's D is always NOT-CATCH: while no press is pending, every falling edge loads ARM with 1 (ARM is "armed"); the tick after a press lands, ARM loads 0.

**The clear line.** Place a NOT gate at (560,470). Wire ARM's flip-flop output to its input. Call its output **NARM** (NOT-ARM). Place an OR gate (size 30) at (1040,630). Top input: NARM. Bottom input: the CLEAR pin. Wire the OR's output to CATCH's `clr` pin. So CATCH is cleared whenever ARM is down (not armed) — and also whenever the machine's CLEAR is up, mirroring how CLEAR already reaches ARM's own `clr` pin in step 2.

**LAUNCH.** Place an AND gate at (760,320). Top input: ARM's flip-flop output (unchanged). Bottom input: **CATCH's flip-flop output** (in the first version this input was the START pin). Its output is **LAUNCH**. Place a NOT gate at (1100,340), wire LAUNCH to its input; its output is **NOT-LAUNCH**, which two stage equations below use.

How it works, once: at rest, ARM is armed (output 1) and CATCH is empty, so LAUNCH is 0. Tap START: NOT-START pulls CATCH's `pre` low, CATCH sets at once — no tick needed — and LAUNCH = ARM AND CATCH goes live immediately and *stays* live after you release the button, because the set persists. At the next falling tick, two things happen together: if a waiting stage (S0 or S5) holds the token, the token moves — LAUNCH did its job — and ARM loads NOT-CATCH = 0, so ARM's output falls, NARM rises, and CATCH is cleared. The press is consumed exactly once. If no stage is waiting (a tap in the middle of a run), the same tick still clears CATCH the same way: the press is forgotten, not saved up. There is no type-ahead.

Two honest warts, both verified in the simulator and both harmless in the two-press procedure:

- **The deaf tick.** For the one tick after each launch, and for one tick after CLEAR, ARM's output is 0 — and while ARM is down, NARM holds CATCH in clear, so CATCH cannot set. A tap that lands entirely inside that one tick is missed. In practice the machine is armed at exactly the moments it is waiting for a press (token sitting in S0 or S5, nothing consumed in the previous tick), so a press aimed at a waiting machine always lands. Just don't try to double-tap faster than the clock.
- **A hold is one press.** Holding START makes exactly one launch — the same guarantee the first version of this sheet made, kept. The mechanism is worth knowing: when a launch consumes the press, NARM clears CATCH *while your finger is still down*, and once cleared under a held `pre`, the latch does not set again until START has been released and pressed fresh. So a held button cannot sneak the second press in when READY lights: READY waits, through the hold and after you let go, until a genuine second tap arrives. (Verified in v5: START held for a whole first cycle — AGO fired once, READY lit and stayed lit, nothing auto-fired; a fresh tap afterwards ran the second press normally.)

### 4. The SEQ_RUN inverter

- Place a NOT gate at (300,350). Wire the SEQ_RUN pin to its input. Its output is **NOT-SEQ_RUN**. Four stage equations use one or the other; keep both wires easy to reach — run SEQ_RUN and NOT-SEQ_RUN as two horizontal buses above the ring.

### 5. The nine stages

Wire the stages left to right. Each stage's `clk`, `clr`, and `pre` are already done from step 2; what remains for each stage is its `D` wire. In every gate below, "top input" and "bottom input" are the gate's two input points from the port map above.

**S0 — home.** Two ANDs and an OR:
- AND at (480,420): top input = S8's output, bottom input = NOT-SEQ_RUN.
- AND at (620,420): top input = S0's own output, bottom input = NOT-LAUNCH.
- OR at (540,540): top input = the (480,420) AND's output, bottom input = the (620,420) AND's output. Wire the OR's output to S0's `D`.
- In words: S0 keeps its token while LAUNCH is quiet, and takes the token back from S8 once the display sequence is over. A press (LAUNCH) is the only thing that evicts it.

**S1 — first GO.** One AND:
- AND at (840,540): top input = S0's output, bottom input = LAUNCH. Output to S1's `D`.
- S1 has no hold term: the token passes through it in exactly one clock period. While S1 is lit, AGO is 1 (step 6), so GO fires for one period and the throwaway run starts.

**S2 — wait for the display.** One AND, one OR:
- AND at (1220,420): top input = S2's own output, bottom input = NOT-SEQ_RUN.
- OR at (1140,540): top input = S1's output, bottom input = the AND's output. Output to S2's `D`.
- In words: S2 grabs the token from S1 at the first tick after S1, then holds it while SEQ_RUN is 0 — however long the control unit needs to finish executing. When SEQ_RUN rises, the hold term dies and the token moves on.

**S3 — wait for the display to finish.** Two ANDs and an OR:
- AND at (1380,420): top input = S2's output, bottom input = SEQ_RUN.
- AND at (1520,420): top input = S3's own output, bottom input = SEQ_RUN.
- OR at (1440,540): top input = the (1380,420) AND's output, bottom input = the (1520,420) AND's output. Output to S3's `D`.
- In words: S3 takes the token from S2 on the first tick that sees SEQ_RUN up, then holds it for as long as SEQ_RUN stays up. When SEQ_RUN falls, S3's D goes to 0 and the token moves on at that tick.

**S4 — the A-load.** One AND:
- AND at (1740,540): top input = S3's output, bottom input = NOT-SEQ_RUN. Output to S4's `D`.
- Like S1, S4 holds the token for exactly one clock period. While S4 is lit, ALACC is 1 (step 6): LOAD_ACC pulses for one period, right after the display sequence has finished, and the accumulator takes the throwaway run's result — the first number is loaded.

**S5 — READY.** One AND, one OR:
- AND at (2120,420): top input = S5's own output, bottom input = NOT-LAUNCH.
- OR at (2040,540): top input = S4's output, bottom input = the AND's output. Output to S5's `D`.
- In words: S5 takes the token from S4 unconditionally and then holds it, like S0 does, until the next press. While S5 is lit, READY is 1 (step 6) and FORCEADD is 0, so the OP switches are live. This is the machine waiting for your second number.

**S6 — second GO.** One AND:
- AND at (2340,540): top input = S5's output, bottom input = LAUNCH. Output to S6's `D`.
- The mirror of S1: one period lit, AGO fires GO again — this time with your OP switches in charge, so the real calculation runs.

**S7 — wait for the display, again.** One AND, one OR:
- AND at (2720,420): top input = S7's own output, bottom input = NOT-SEQ_RUN.
- OR at (2640,540): top input = S6's output, bottom input = the AND's output. Output to S7's `D`.
- Same shape as S2, same job, for the second run.

**S8 — wait for the finish, again.** Two ANDs and an OR:
- AND at (2880,420): top input = S7's output, bottom input = SEQ_RUN.
- AND at (3020,420): top input = S8's own output, bottom input = SEQ_RUN.
- OR at (2940,540): top input = the (2880,420) AND's output, bottom input = the (3020,420) AND's output. Output to S8's `D`.
- Same shape as S3. When SEQ_RUN falls, S8 empties and — through S0's first AND gate, which has been watching S8's output and NOT-SEQ_RUN — the token lands back in S0 at that same tick. The ring is home.

No stage uses its Qi output. Leave all ten Qi pins (ARM's and the ring's) bare.

### 6. The outputs

- **AGO:** place an OR gate at (3150,300). Top input = S6's output, bottom input = S1's output. Wire its output to the AGO pin. (GO fires from exactly two stages: the throwaway stage and the real-run stage.)
- **FORCEADD:** place the medium OR gate (size 50, 4 inputs) at (3150,420). Its four inputs, top to bottom: S1's output, S2's output, S3's output, S4's output. Wire its output to the FORCEADD pin.
- **ALACC:** wire S4's output straight to the ALACC pin. No gate — S4 *is* the LOAD_ACC stage, and it is also one of FORCEADD's four inputs; the same wire feeds both.
- **READY:** wire S5's output straight to the READY pin. No gate.

### 7. The box

Set the subcircuit's appearance so the ports land in this order. West side, top to bottom: SYS_CLK, CLEAR, START, IDLE, SEQ_RUN. East side, top to bottom: AGO, ALACC, FORCEADD, READY. (In the delivered file the instance sits at (4900,1500) on main, with inputs 10, 30, 50, 70, 90 below its top edge and outputs 20, 40, 60, 80 — match that if you want your box to be a drop-in twin; the order is what matters.)

### 8. Hookup on main

auto_seq does not replace your hand controls; it merges with them. Your hand GO and LOAD_ACC pins keep working exactly as before — auto_seq's outputs are OR'd with them, so either the hand or the automator can drive each line. Four small changes in one corner of main (in the delivered file they live in the block labeled "HAND + AUTO MERGE — GO / LOAD_ACC / OP / SUB", built from tunnels so the hand pins stay where they are; drawn wires to the same points do the same job):

- **GO merge:** an OR gate (size 30). One input from your hand GO pin, the other from auto_seq's **AGO**. The OR's output goes where your hand GO pin used to go — the control unit's GO input. (Delivered file: hand pin arrives as tunnel HGO, auto_seq's as AGO, output leaves as tunnel GO.)
- **LOAD_ACC merge:** an OR gate (size 30). One input from your hand LOAD_ACC pin, the other from **ALACC**. Output to wherever LOAD_ACC used to land. (Delivered: tunnels HLACC and ALACC in, LOAD_ACC out.)
- **OP forcing:** two AND gates (size 30), one per OP line, each with its **bottom input negated** (bubbled). OP0 gate: top input = your hand OP0 pin, bottom (bubbled) input = **FORCEADD**; output = the OP0 line to the control unit. OP1 gate: same pattern with OP1. While FORCEADD is 1 (the whole first press), both OP lines read 0 — ADD — whatever the switches say. While FORCEADD is 0, the switches pass through untouched. (Delivered: hand pins arrive as tunnels HOP0 and HOP1; the AND outputs leave as tunnels OP0 and OP1.)
- **START and READY:** a new input pin labeled **START**, wired to auto_seq's START input. A new LED labeled **READY**, wired to auto_seq's READY output. (Delivered main: START pin at (3600,2700), READY LED at (3600,2900), both joined by tunnels.)
- **SYS_CLK and CLEAR** to auto_seq are your machine's existing SYS_CLK and CLEAR lines — the same ones everything else uses.
- **SEQ_RUN** to auto_seq comes from disp_seq: it is disp_seq's SEQ_RUN output pin. (On the delivered main, that same signal also joins DISPLAY_RUN through an OR gate to make RUN_CONV for the display converter; that OR belongs to the display path, not to auto_seq — auto_seq only listens to SEQ_RUN.)
- **IDLE:** the delivered main also wires the control unit's IDLE output into auto_seq's IDLE pin (tunnel "IDLE 00"). Since the pin connects to nothing inside auto_seq, this wire is decoration. Wire it or skip it; the machine cannot tell the difference.

## Exams

### Bench exams (auto_seq alone, before it goes anywhere near main)

Bench setup: auto_seq in a scratch circuit. Input pins for SYS_CLK, CLEAR, START, SEQ_RUN. LEDs on the four outputs: AGO, ALACC, FORCEADD, READY. One "tick" below means SYS_CLK up, then down — the stages move on the way down. A "press" is now just a tap: raise START and lower it again, whenever you like — no tick needs to fall inside it, because CATCH remembers it. (A press that straddles a tick still works too; the token always moves on a falling edge, and the tap simply waits for the next one.)

1. **Rest.** Pulse CLEAR (up, then down). All four LEDs dark. Tick a few times: still all dark. The token is home in S0, and no output stage is lit.
2. **First press, display never runs.** Tap START, then tick once: **AGO is lit** — it lit on that tick. Tick again: AGO goes out, **FORCEADD lights**. Tick five more times: nothing changes — FORCEADD stays lit, ALACC and READY stay dark. The token is parked in S2, waiting for a display sequence that isn't coming. This wait is the design working, not a hang.
3. **The display runs.** Raise SEQ_RUN. Tick twice: FORCEADD still lit (the token has stepped to S3 and is holding there). Lower SEQ_RUN. Tick once: **ALACC lights**. Tick again: ALACC out, **READY lights**, FORCEADD goes out. The A-load happened, after the display finished, and the OP switches are live again.
4. **Second press.** With READY lit, tap START, then tick once: READY out, **AGO lit** — both happened on that tick. Tick again: AGO out, everything dark (the token is parked in S7, the second wait). Raise SEQ_RUN, tick twice; lower SEQ_RUN, tick twice: still all dark, and exam 2 will behave exactly as it did the first time — the token is home.
5. **Held START.** From rest, hold START up and keep it up. Tick until the first cycle completes (run the SEQ_RUN handshake from exams 2–3 with START still held the whole time): AGO lit for exactly one tick in total, and when **READY lights it stays lit** — the held button does not fire the second press, not while held and not when you finally release it. Tick a few more times: READY still lit. Now tap START fresh and tick: READY out, AGO lit — the second press runs normally. One press, one launch, no matter how long the button is held.
6. **CLEAR in the middle.** Run exam 2 up to the parked token (FORCEADD lit). Pulse CLEAR: FORCEADD drops at once — `clr` and `pre` are level inputs, no tick needed. Tick a few times: all dark. The next press behaves as a first press.
7. **The tap test — the whole point of CATCH.** From rest (CLEAR, then tick once so the machine is armed), stop the clock entirely: SYS_CLK stays down. Tap START — up and back down, no tick anywhere near it. Nothing lights; nothing should. Now tick once: **AGO lights**. The press survived being released before any tick happened — CATCH held it. Finish the cycle with the SEQ_RUN handshake to prove the rest is unharmed.
8. **Tap at READY.** Run exams 2–3 to READY. With the clock stopped, tap START (up, down, no tick). READY stays lit. Tick once: READY out, **AGO lights**. The second press works as a dead tap too.
9. **Mid-run tap is forgotten.** Run exam 2 to the parked token (FORCEADD lit, waiting for SEQ_RUN). Tap START. Tick once: nothing changes — FORCEADD still lit, no AGO. Now run the display handshake (exams 3–4) through to READY, and tick once more with no press: **READY stays lit**. The mid-run tap was not saved up; READY still waits for a fresh press. Tap, tick: the second press runs.
10. **CLEAR wipes a pending tap.** From rest, tap START and — before any tick — pulse CLEAR. Tick once: nothing lights. The pending press is gone (CLEAR reaches CATCH's `clr` through its OR gate). Tick once more, tap, tick: AGO lights — the machine is healthy and the next press is a normal first press.

### On main, after the hookup

11. **The two-press calculation.** Pulse CLEAR. Set the entry to 13. Press START; wait for READY. Set the entry to 11 and OP to MUL (OP1=1, OP0=0). Press START. The display settles on **143**.
12. **A second pair, back to back.** Entry 42, START, wait for READY; entry 17, OP = SUB (OP1=0, OP0=1), START. The display settles on **25**. No CLEAR between the two calculations.
13. **The hand controls still work.** With auto_seq idle (READY dark, token home), run one calculation the old way — hand GO, hand LOAD_ACC, OP switches straight through. It behaves exactly as it did before auto_seq existed, because the merges are ORs and auto_seq's outputs are all 0 at rest.

## Margin notes (things that look odd and are not defects)

- **S0's clear wiring is upside-down on purpose.** Every other flip-flop takes CLEAR on `clr`; S0 takes Ground on `clr` and NOT-CLEAR on `pre`. That is how CLEAR loads the token into the home stage instead of just emptying the ring.
- **The IDLE pin does nothing.** Verified in the file: its net inside auto_seq contains the pin and nothing else.
- **FORCEADD's name reads backwards until you see the bubbled AND inputs on main.** FORCEADD is 1 during the first press, and it is wired into *negated* inputs, so "FORCEADD = 1" is what forces the OP lines to 0. The signal means "the forcing is active," and the bubbles do the forcing.
- **AGO and the S1/S6 stages last exactly one clock period each.** GO is therefore high for one full SYS_CLK period per press — up and down — which is the pulse shape the control unit's run procedure has always wanted (GO straddling a tick), delivered by construction instead of by hand.
- **CATCH's `pre` has no Constant on it, on purpose.** Every other flip-flop in the circuit parks its `pre` at 1. CATCH's `pre` is its set input, driven by the NOT-START gate. If you ever see it bare of a Constant and are tempted to "fix" it — don't; the gate wire on the port point is the fix.
- **CATCH's Grounds are on its `D` and `clk` points, not wired to its `pre`/`clr`.** It looks like a flip-flop that can never run, and that is exactly what it is: a latch that can only be set by `pre` and emptied by `clr`.

---

## Step 2b — DONE: the tap-catcher is step 3 now

John's question, 2026-12-01 ~04:57 CT: *does a START press have to straddle a tick?* In the first version of this sheet, yes. John chose the pushbutton variant the same morning, and step 3 above is that variant, fully specced: a catcher flip-flop (CATCH) in front of ARM, set by NOT-START on its `pre` pin, cleared by NOT-ARM OR CLEAR. The ring is unchanged from the audited prebuilt — a net-by-net audit of the pushbutton build against the delivered auto_seq found differences only in the front-end nets (START's distribution, ARM's D source, LAUNCH's second input, and CATCH's own four nets).

It was verified in real Logisim v5.0.0 before this sheet was updated, with a 222-row test-vector battery covering: the original two-press procedure end to end (36 rows); a tap at rest with the ticks stopped, proving the `pre` set persists with the clock grounded (18); the same tap at READY (24); a tap delivered entirely inside the clock's high phase, plus a mid-run tap staying forgotten (30); taps during the display-wait stages (42); a long hold (48); and CLEAR wiping a pending tap, CLEAR mid-run, and a tap after CLEAR (24). **Passed 222, Failed 0.**

The trap this section used to warn about — a held START re-arming the catcher and firing the second press on its own when READY lights — was tested directly and does **not** occur in this gate structure: cleared by NARM while START is still down, CATCH stays down until START is released and pressed fresh. The hold behavior written into step 3 and exam 5 is the observed behavior, not a hope. The one wart that does exist is the deaf tick (step 3): a tap landing entirely in the single tick right after a launch or a CLEAR is missed.
