# Telnet AVQ retiming — build sheet for YOUR calculator file

**Where:** inside `telnet_front`, in your `calculator_circruit` file (the copy you pasted from the bench — the whole circuit sits at +50 across, +60 down from the bench's coordinates, so every address in the bench sheet moves by that much).
**What it fixes:** the phase rule you found — a byte that arrives while SYS_CLK is up fails on the next down.
**What it changes:** two wire segments come out, one flip-flop goes in. SEEN, RD, WR, LOAD, GCLK, the classifier, and the NUM bank are not touched.

---

## Why it works (read this first)

AVAIL used to run straight into SEEN's D input. SEEN samples that input on the falling edge (it is clocked by NCLK, the inverted clock). A byte arriving while the clock is up first raises AVAIL *at* the falling-edge step — the input changes in the same instant SEEN is reading it. SEEN and RD chatter inside that instant, the chatter drags the classifier and the NUM inputs along, and the simulator stops on "Oscillation apparent." A byte arriving while the clock is down raises AVAIL at a rising step instead, so the value sits still for a full half-cycle before SEEN reads it. That is the whole difference between your two phases.

The fix puts one flip-flop, **AVQ**, between AVAIL and SEEN. AVQ is clocked on the plain SYS_CLK, so its output (SQ) can only change just after a *rising* edge. SEEN reads SQ on *falling* edges. By construction, the value SEEN reads has always been sitting still for half a cycle, whichever phase the byte arrived in. AVQ is a translator between the network's timing and SEEN's timing; it holds the "a byte is waiting" flag up until SEEN has taken it.

---

## Parts

| Part | Count | Notes |
|---|---|---|
| d_ff_nand | 1 | the new stage, labeled AVQ |
| Constant | 1 | parks AVQ's preset (default value 1 — leave it as it drops) |
| Tunnel | 7 | labels: AV ×2, SQ ×2, SYSCLK ×2, CLEAR ×1 |

None of the AV, SQ, or SYSCLK tunnel labels are used anywhere in your copy yet, so there are no collisions. The spot for AVQ is clear — checked against your file.

---

## Steps

### 1. Take out the old AVAIL wire
Your copy's AVAIL run is two segments, not one (the paste re-split it at the midpoint): delete **both** wires — (460,380)->(500,380) **and** (500,380)->(550,380). That is the only thing removed in this whole change.

### 2. AVAIL stub (Telnet end)
- Draw a short wire from (460,380) to (470,380) — one grid step east off the AVAIL port.
- Place a Tunnel at (470,380), facing east, label **AV**.

### 3. SEEN's new input stub
- Draw a short wire from (540,380) to (550,380), ending on SEEN's D port point.
- Place a Tunnel at (540,380), facing east, label **SQ**.

SEEN's D now reads the SQ net. Nothing is connected to it yet — that comes from AVQ's output in step 7.

### 4. Place AVQ
- Place a d_ff_nand at **(810,160)** and label it **AVQ**.
- Its port points (same map as every d_ff_nand in this build): preset (810,180), D (810,200), clock (810,220), clear (810,240), flip-flop output (900,180), Qi (900,200). Qi stays unconnected.
- The spot is clear in your file (one Text label at (850,270) sits well below it). Every connection below is a tunnel or a short stub, so if the spot bothers you, AVQ can live anywhere clear. What matters is the port-point relationships in steps 5–7, not the address.

### 5. Park the preset
Place a Constant at **(810,180)**, sitting exactly on AVQ's preset port point. Leave its value at the default 1 — preset is active-low, so 1 parks it, same as every other flip-flop in this build.

### 6. AVQ's D input (from AVAIL)
- Draw a short wire from (800,200) to (810,200), ending on AVQ's D port point.
- Place a Tunnel at (800,200), facing east, label **AV**.

### 7. AVQ's output (to SEEN)
- Draw a short wire from (900,180) to (910,180), starting on AVQ's flip-flop output point.
- Place a Tunnel at (910,180), facing east, label **SQ**.

### 8. AVQ's clock
- Place a Tunnel at **(810,220)**, sitting exactly on AVQ's clock port point, label **SYSCLK**.
- Place its partner Tunnel at **(190,300)**, label **SYSCLK**. That point sits right on the vertical SYS_CLK distribution wire in your copy (the run from (190,260) down to (190,380), the translated version of the bench's split junction) — the tunnel taps the wire where it sits; no junction or extra wire is needed. AVQ is now clocked on the plain clock, *not* on NCLK. That is the point of the whole change: do not be tempted to tidy it onto NCLK to match SEEN.

### 9. AVQ's clear
Place a Tunnel at **(810,240)**, sitting exactly on AVQ's clear port point, label **CLEAR**. It joins the existing CLEAR net, so your CLEAR pulse resets AVQ along with everything else.

---

## Exams

Run these on your file's telnet_front with PuTTY connected, clock running.

1. **Low phase still works.** Pulse CLEAR. Type `1` whenever. NUM reads 1, and `1` echoes back.
2. **The money test.** Watch the clock and deliberately type a digit *while SYS_CLK is up*. It should land over the next couple of cycles — no "Oscillation apparent" banner, simulator stays alive, digit echoes, NUM updates. Before this change, this is the case that wedged the bench.
3. **Mixed phases.** Type `1`, then `4` (try to catch the clock up), then `3`, giving each digit a few cycles to finish its handshake. NUM ends at **143** (LEDs 10001111), echoes `1`, `4`, `3` in order.

## Standing notes

- **Give each digit breathing room.** The handshake takes about three cycles to drain (AVQ raises SQ at a rising edge, SEEN takes it at the falling edge, the pop happens at the next rising edge). Bytes typed inside that window are a throughput limit this fix does not address.
- **The stray echo byte is old and harmless.** After each digit you may see one junk byte echoed (the sender firing once on an empty buffer). It predates this change and does not touch NUM.
- **If exam 2 still wedges:** check step 8 first — a SYSCLK tunnel that landed a grid step off the clock wire, or AVQ accidentally clocked from NCLK, are the two ways this build goes wrong. Everything else is tunnels; a wrong label is the other classic.

*How this sheet was made: the bench sheet's steps translated by +50 across, +60 down (your paste offset), then checked against your uploaded calculator file — the AVAIL run's two segments, the free AVQ spot, the unused AV/SQ/SYSCLK labels, and the clock branch at (190,300) were all verified in the file before writing. The same change was built and run end-to-end in the bench's own file in Logisim v5.0.0 — low-phase byte, high-phase byte, and a mixed-phase 1-4-3 all pass, NUM = 143, no oscillation.*
