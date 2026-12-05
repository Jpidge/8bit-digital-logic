# Telnet AVQ retiming — build sheet

**Where:** inside `telnet_front`, in `telnet-bench.circ`.
**What it fixes:** the phase rule you found on the bench — a byte that arrives while SYS_CLK is up fails on the next down.
**What it changes:** exactly one wire comes out, one flip-flop goes in. SEEN, RD, WR, LOAD, GCLK, the classifier, and the NUM bank are not touched.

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

---

## Steps

### 1. Take out the old AVAIL wire
Delete the single wire that runs from the Telnet's AVAIL port point (410,320) east to SEEN's D port point (500,320). That is the only thing removed in this whole change.

### 2. AVAIL stub (Telnet end)
- Draw a short wire from (410,320) to (420,320) — one grid step east off the AVAIL port.
- Place a Tunnel at (420,320), facing east, label **AV**.

### 3. SEEN's new input stub
- Draw a short wire from (490,320) to (500,320), ending on SEEN's D port point.
- Place a Tunnel at (490,320), facing east, label **SQ**.

SEEN's D now reads the SQ net. Nothing is connected to it yet — that comes from AVQ's output in step 7.

### 4. Place AVQ
- Place a d_ff_nand at **(760,100)** and label it **AVQ**.
- Its port points (same map as every d_ff_nand in this build): preset (760,120), D (760,140), clock (760,160), clear (760,180), flip-flop output (850,120), Qi (850,140). Qi stays unconnected.
- The spot is up in the bench's top text line. That is cosmetic only — every connection below is a tunnel or a short stub, so if the text bothers you, AVQ can live anywhere clear. What matters is the port-point relationships in steps 5–7, not the address.

### 5. Park the preset
Place a Constant at **(760,120)**, sitting exactly on AVQ's preset port point. Leave its value at the default 1 — preset is active-low, so 1 parks it, same as every other flip-flop in this build.

### 6. AVQ's D input (from AVAIL)
- Draw a short wire from (750,140) to (760,140), ending on AVQ's D port point.
- Place a Tunnel at (750,140), facing east, label **AV**.

### 7. AVQ's output (to SEEN)
- Draw a short wire from (850,120) to (860,120), starting on AVQ's flip-flop output point.
- Place a Tunnel at (860,120), facing east, label **SQ**.

### 8. AVQ's clock
- Place a Tunnel at **(760,160)**, sitting exactly on AVQ's clock port point, label **SYSCLK**.
- Place its partner Tunnel at **(140,240)**, label **SYSCLK**. That point sits right on the vertical SYS_CLK distribution wire (the run that feeds the whole front end) — the tunnel taps the wire where it sits; no junction or extra wire is needed. AVQ is now clocked on the plain clock, *not* on NCLK. That is the point of the whole change: do not be tempted to tidy it onto NCLK to match SEEN.

### 9. AVQ's clear
Place a Tunnel at **(760,180)**, sitting exactly on AVQ's clear port point, label **CLEAR**. It joins the bench's existing CLEAR net, so your CLEAR pulse resets AVQ along with everything else.

---

## Exams

Run these on the bench with PuTTY connected, clock running.

1. **Low phase still works.** Pulse CLEAR. Type `1` whenever. NUM reads 1, and `1` echoes back.
2. **The money test.** Watch the clock and deliberately type a digit *while SYS_CLK is up*. It should land over the next couple of cycles — no "Oscillation apparent" banner, simulator stays alive, digit echoes, NUM updates. Before this change, this is the case that wedged the bench.
3. **Mixed phases.** Type `1`, then `4` (try to catch the clock up), then `3`, giving each digit a few cycles to finish its handshake. NUM ends at **143** (LEDs 10001111), echoes `1`, `4`, `3` in order.

## Standing notes

- **Give each digit breathing room.** The handshake takes about three cycles to drain (AVQ raises SQ at a rising edge, SEEN takes it at the falling edge, the pop happens at the next rising edge). Bytes typed inside that window are a throughput limit this fix does not address.
- **The stray echo byte is old and harmless.** After each digit you may see one junk byte echoed (the sender firing once on an empty buffer). It predates this change and does not touch NUM.
- **If exam 2 still wedges:** check step 8 first — a SYSCLK tunnel that landed a grid step off the clock wire, or AVQ accidentally clocked from NCLK, are the two ways this build goes wrong. Everything else is tunnels; a wrong label is the other classic.

*Verified before delivery: this exact change was built and run in a sandbox copy of the bench in Logisim v5.0.0 — low-phase byte, high-phase byte, and a mixed-phase 1-4-3 all pass, NUM = 143, no oscillation.*
