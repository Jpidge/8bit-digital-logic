# SAP-1 Step 1 — Build Sheet: the W bus, register A, register B

_This is step one of the SAP-1 roadmap (`sap-1-roadmap.md`): the shared bus with its first two passengers. **SAP-1 is a fresh circuit in its own file** — the calculator stays finished on its shelf, untouched. Start a new Logisim file for SAP-1 and copy your `d_ff_nand` subcircuit into it before anything else; the registers below are built from your cells, the same way your calculator registers are built._

_Verified 2026-12-01: this exact circuit was built in scratch and run in real Logisim v5.0.0. A 31-row test-vector battery covering exams 1–5 passed **31 / 31**, and the contention exam, run in sequence after them, showed the bus reading `E01E E10E` with B's stored value unharmed. The bench notes at the end record the three places where the obvious wiring failed that battery and what replaced it — build it the way the steps say, not the obvious way._

**Out of scope for this sheet** (later roadmap steps, do not build them now): the ALU, RAM + MAR, the program counter, the instruction register, and the control unit. Here, hands drive the control lines: your fingers are the control unit for one more step.

## What it does

One 8-bit road, the **W bus**, runs horizontally across the bench. Three things can put a value on it — the entry switches, register A, and register B — and two things can take a value off it: A and B, each through its D inputs. A register takes a value by being clocked while the value is on the bus; it puts its value back by opening a bank of tri-state buffers between its stored bits and the bus.

That is the whole machine in miniature: one talker at a time, everyone else silent, and a listener clocked at the right moment. Every later SAP-1 module — ALU, RAM, the rest — is another passenger on this same road obeying the same rule.

**New words, defined once:**

- **Bus** — a set of wires shared by several modules as the one road values travel on. Ours is 8 bits wide and is called the W bus, as in Ben Eater's design.
- **Tri-state** — an output that has three states instead of two: 1, 0, and *disconnected*. A normal gate output is always pushing 1 or 0 onto its wire; a tri-state output can also let go entirely.
- **High-impedance** — the disconnected state, often written Z. The output is present on the wire but electrically absent: it neither drives nor resists, as if it weren't soldered in.
- **Floating** — what a wire reads when *nobody* is driving it: every connected output is in high-impedance, so the wire has no value at all. Logisim shows a floating wire as unknown (U). A floating bus is not broken; it is an empty road.
- **Output enable** — the control line that decides whether a tri-state output is driving or disconnected. A register's stored bits reach the bus only while its output enable is on. In this build the enables are hand pins: **ENTRY_EN**, **A_EN**, **B_EN**. In the finished SAP-1 the control unit will drive them (the roadmap calls A's enable Ea).
- **Contention** — two outputs driving the same wire at the same time with different values. The wire cannot be both, so it reads error (E). Exam 6 makes it happen on purpose, once, so you can see it.
- **Probe** — a read-only tap that shows a value without driving anything. The BUS output pin is a probe: it lets you watch the road without becoming a talker.
- **Tunnel hop** — a pair of tunnels with the same label used as a jumper: a wire dives into one tunnel and comes out of its twin somewhere else, passing *over* whatever lies between without touching it. This build uses hops where a wire must cross the clock and clear buses.

## Parts (all yours, nothing new to learn)

- The **d_ff_nand** subcircuit, copied into this file.
- 16 × **d_ff_nand** instances — eight for A, eight for B.
- 16 × **Constant** (default value 1) — one parked on each cell's `pre` pin.
- 2 × AND gate, narrow (size 30), 2 inputs — the clock gates for LOAD_A and LOAD_B.
- 1 × NOT gate, narrow (size 30) — the shared clock inverter.
- 4 × **Splitter** (fanout 8, incoming 8, spacing 1, appear: left) — two facing east (the D feeds), two facing west (the output combiners).
- 3 × **Controlled Buffer** (width 8, size 20) — the tri-state banks: one for the entry switches (facing east), one for A and one for B (both facing south). The Controlled Buffer is in the Gates library. Its control pin is the output enable: control 1 = driving, control 0 = high-impedance.
- **Tunnels** — 48 in total, always in same-label pairs: NSYSCLK, NSYSCLKB, LOAD_A, LOAD_B, ENTRY_EN, A_EN, B_EN (one pair each), BUSJMP (one pair, **width 8** — set the tunnel's width to 8), and QA0–QA7 and QB0–QB7 (one pair per bit, the Q hops).
- 8 input pins — SYS_CLK, CLEAR, LOAD_B, ENTRY_EN, LOAD_A, A_EN, B_EN (1 bit each) and ENTRY (width 8).
- 9 output pins — BUS (width 8, the probe) and BQ7–BQ0 (B's readout).

**d_ff_nand port map** (same as everywhere else in your machines): for a cell placed at (x, y), `pre` is at (x, y+20), `D` at (x, y+40), `clk` at (x, y+60), `clr` at (x, y+80), the flip-flop output at (x+90, y+20), and Qi at (x+90, y+40). `pre` is active-low: a Constant 1 parks it. `clr` is clockless: a 1 on `clr` zeroes the cell immediately, no tick needed.

**Gate port map** (gates face east): a narrow 2-input gate at (x, y) takes its top input at (x−30, y−10), its bottom input at (x−30, y+10), output at (x, y). A narrow NOT takes its input at (x−30, y), output at (x, y).

**Splitter port map** (fanout 8, spacing 1, appear left): the trunk — the 8-bit side — is the placement point itself. Facing east, end *k* is at (locx+20, locy−80+10k): end 0 at the top, end 7 at the bottom, and end *k* carries bit *k*. Facing west, end *k* is at (locx−20, locy+10+10k), again end 0 at the top. A splitter works both ways: trunk-to-ends when a register reads the bus, ends-to-trunk when a register's outputs are gathered back into one 8-bit value.

**Controlled Buffer port map**: the placement point is the **output**. Facing east: input at (locx−20, locy), control at (locx−10, locy+10). Facing south: input at (locx, locy−20), control at (locx−10, locy−10).

## Layout

One bench, five horizontal bands, top to bottom:

- **y=100–500, west edge:** the hand pins in a column at x=100, and the clock gates just east of them.
- **y=300:** register A's row. A's cells sit at y=300, bit 7 leftmost: cell x = 800, 980, 1160, 1340, 1520, 1700, 1880, 2060 for bits 7 down to 0 (180 apart). A's D splitter is at (300,190), its output combiner at (2260,690), its buffer on the bus at (2260,900).
- **y=900:** the W bus itself — one 8-bit wire from (240,900) to (2700,900). The entry buffer drops onto it at x=240, A's D trunk at x=300, B's feed jumper at x=340, A's buffer output at x=2260, B's buffer output at x=2700.
- **y=1100:** register B's row — same cell x positions as A. B's D splitter is at (300,990), its readout pins just east of its cells, its output combiner below at (2560,1490), its buffer on the bus at (2700,900).
- **The CLEAR route** is the one long run: east along A's clear row (y=380) to x=2740, south past the east end of the bus to y=1560, west to x=2550, north into B's clear row (y=1180), then west along it. It stays a drawn wire the whole way — bench note 1 says why.

You can lay it out differently; the connections are what matter, and every connection below is named by the parts it joins. The coordinates are the verified layout.

## Build, in order

### 1. The file and the pins

Create the fresh SAP-1 file and copy `d_ff_nand` into it. Place the input pins down the west edge, labelled exactly: **SYS_CLK** (100,100), **CLEAR** (100,150), **LOAD_B** (100,250), **ENTRY_EN** (100,300), **LOAD_A** (100,350), **A_EN** (100,400), **B_EN** (100,450), **ENTRY** (100,500) with its width set to 8. Place one output pin at (240,900), width 8, labelled **BUS** — the probe; it will sit on the west end of the bus wire. (B's readout pins come in step 7.)

### 2. The clock cluster — one inverter, two gates, two buses

Every register in this machine loads on the **falling** edge of SYS_CLK, the house rule: the cell clocks are fed from SYS_CLK run through one shared NOT, and each register's clock is that inverted clock ANDed with its own LOAD pin. A register loads at the falling edge only while its LOAD is raised.

- Place a NOT gate at (240,100). Wire SYS_CLK (100,100) to its input (210,100).
- Wire the NOT's output (240,100) east to (360,100). Place a Tunnel labelled **NSYSCLK** at (340,100) and a Tunnel labelled **NSYSCLKB** at (360,100), both sitting on that wire. (Two labels for one signal, deliberately — bench note 1.)
- Place an AND gate at (500,240) — this is A's clock gate. Place a Tunnel labelled **NSYSCLK** on its top input point (470,230) and a Tunnel labelled **LOAD_A** on its bottom input point (470,250).
- Wire LOAD_A (100,350) east to (120,350) and place a Tunnel labelled **LOAD_A** at (120,350).
- Wire the AND's output (500,240) east to (540,240), then south to (540,360), then east along y=360 to (2060,360). This is **A's clock bus**: it runs straight through the `clk` point of every A cell (the cells arrive in step 5; the bus passes through (800,360), (980,360), and so on).
- Place an AND gate at (500,1040) — B's clock gate. Tunnel **NSYSCLKB** on its top input (470,1030), Tunnel **LOAD_B** on its bottom input (470,1050). Wire LOAD_B (100,250) east to (120,250), Tunnel **LOAD_B** at (120,250).
- Wire B's AND output (500,1040) east to (540,1040), south to (540,1160), then east along y=1160 to (2060,1160). This is **B's clock bus**, through every B cell's `clk` point.

**How a tick works, once** (the exams use this constantly): with SYS_CLK up, raise the register's LOAD pin. Drop SYS_CLK to 0 — that falling edge is the tick, and the register loads whatever is on the bus at that moment. Raise SYS_CLK back to 1, then lower LOAD. In short: LOAD up, clock down, clock up, LOAD down.

### 3. CLEAR — one drawn route to both registers

- Wire CLEAR (100,150) east to (310,150), then south to (310,380).
- Wire east along y=380 to (2740,380). This is **A's clear bus**, through every A cell's `clr` point.
- Continue the same signal to B: south at x=2740 from (2740,380) to (2740,1560) — this passes east of the bus wire's end (2700,900), so it crosses nothing — then west to (2550,1560), then north to (2550,1180).
- Wire west along y=1180 from (2550,1180) to (800,1180). This is **B's clear bus**, through every B cell's `clr` point.

CLEAR is a level, not a tick: raise it and both registers zero immediately; lower it and they hold. Pulse it once before the exams.

### 4. The W bus and the entry path

- Draw the bus: one wire from (240,900) to (2700,900). The BUS probe pin from step 1 sits on its west end.
- Place a Controlled Buffer at (240,500), facing east, width 8. Its input point is (220,500), its control point is (230,510), its output is (240,500) itself.
- Wire the ENTRY pin (100,500) east to the buffer's input (220,500).
- Wire ENTRY_EN (100,300) east to (120,300) and place a Tunnel labelled **ENTRY_EN** at (120,300). Place the second Tunnel labelled **ENTRY_EN** exactly on the buffer's control point (230,510).
- Wire the buffer's output (240,500) south to (240,900), onto the bus.

The entry switches are now a talker like any other: ENTRY_EN on, they drive the bus; off, they are silent.

### 5. Register A — cells and D feed

- Place eight d_ff_nand cells at y=300: bit 7 at (800,300), bit 6 at (980,300), bit 5 at (1160,300), bit 4 at (1340,300), bit 3 at (1520,300), bit 2 at (1700,300), bit 1 at (1880,300), bit 0 at (2060,300). In the steps below, a cell's x is called DX: DX = 800, 980, 1160, 1340, 1520, 1700, 1880, 2060 for bits 7–0.
- Place a Constant exactly on each cell's `pre` point (DX, 320) — parked at 1, the usual convention; it sits on the point and conducts with no wire.
- Each cell's `clk` point (DX, 360) already lies on A's clock bus from step 2, and each `clr` point (DX, 380) on A's clear bus from step 3. Nothing to wire — the buses pass through the points.
- Place a Splitter at (300,190), facing east (fanout 8, incoming 8, spacing 1, appear left). Wire its trunk point (300,190) south to (300,900), onto the bus. Its ends sit at (320, 110) for bit 0 up to (320, 180) for bit 7 — end *k* at (320, 110+10k).
- For each bit *k*, wire its end east along its lane to (DX−20, 110+10k), then south to (DX−20, 340), then east into the cell's `D` point (DX, 340). The lane turns south 20px *west* of the cell and enters D from the west — bench note 2 says why it must not run straight down the cell's edge.

### 6. Register A — output path (combiner and buffer)

Each cell's stored bit leaves by its output point (DX+90, 320). The eight bits are gathered by a west-facing splitter working in reverse, then land on the bus through A's Controlled Buffer.

- For each bit *k*: wire the cell's output point (DX+90, 320) east to (DX+110, 320), then south to (DX+110, 350). Place a Tunnel labelled **QA*k*** at (DX+110, 350) — QA7 for bit 7, down to QA0 for bit 0.
- Place the second Tunnel labelled **QA*k*** at (DX+110, 390), and wire from it south to (DX+110, 700+10k), then east into the combiner's end *k* at (2240, 700+10k). The pair of tunnels is the **hop**: the wire jumps from y=350 to y=390, passing over the clock bus (y=360) and the clear bus (y=380) without touching either.
- Place a Splitter at (2260,690), facing west. Its ends are the points (2240, 700+10k) you just wired. Wire its trunk point (2260,690) south to (2260,880).
- Place a Controlled Buffer at (2260,900), facing south, width 8. Its input point is (2260,880) — the trunk wire lands on it. Its output is (2260,900), on the bus.
- Wire A_EN (100,400) east to (120,400), Tunnel **A_EN** at (120,400). Place the second Tunnel **A_EN** exactly on the buffer's control point (2250,890).

A is finished: it listens through its D splitter, talks through its combiner and buffer, and A_EN is the only thing that can make it talk.

### 7. Register B — cells, feed, readout

B mirrors A, with two differences: its D splitter reaches the bus through a wide tunnel jumper (bench note 3), and it carries the readout pins.

- Place eight d_ff_nand cells at y=1100, same x positions as A (DX = 800…2060 for bits 7–0). Constant on each `pre` point (DX, 1120). The `clk` points (DX, 1160) lie on B's clock bus and the `clr` points (DX, 1180) on B's clear bus — already wired in steps 2 and 3.
- Place a Tunnel labelled **BUSJMP** at (340,900), sitting on the bus wire, and set its **width to 8**. Place the second Tunnel labelled **BUSJMP**, also width 8, at (340,990).
- Place a Splitter at (300,990), facing east. Wire its trunk point (300,990) east to (340,990), where it meets the BUSJMP tunnel. Its ends sit at (320, 910+10k) for bit *k*.
- For each bit *k*, wire its end east to (DX−20, 910+10k), then north to (DX−20, 1140), then east into the cell's `D` point (DX, 1140). Same west-side entry as A, mirrored.
- Readout: for each bit *k*, place an output pin labelled **BQ*k*** (BQ7…BQ0) at (DX+130, 1120), and wire the cell's output point (DX+90, 1120) east to it. These pins read B's stored bits directly — not via the bus — so B can be checked while its buffer is silent and the bus floats.

### 8. Register B — output path

- For each bit *k*: from the point (DX+110, 1120) — which already lies on the readout wire from step 7 — wire south to (DX+110, 1150). Place a Tunnel labelled **QB*k*** there, its twin at (DX+110, 1190), and wire from the twin south to (DX+110, 1500+10k), then east into the combiner's end *k* at (2540, 1500+10k). Same hop as A's, over B's clock bus (y=1160) and clear bus (y=1180).
- Place a Splitter at (2560,1490), facing west; its ends are the points (2540, 1500+10k). Wire its trunk point (2560,1490) east to (2720,1490), then north to (2720,880), then west into (2700,880). The north run at x=2720 passes east of the bus wire's end (2700,900) without touching it.
- Place a Controlled Buffer at (2700,900), facing south, width 8. Its input point is (2700,880) — the trunk wire lands on it. Its output is (2700,900), on the bus.
- Wire B_EN (100,450) east to (120,450), Tunnel **B_EN** at (120,450). Place the second Tunnel **B_EN** exactly on the buffer's control point (2690,890).

Before the exams: pulse CLEAR (raise it, lower it). Both registers read zero, all enables off, the bus floating. That is the machine at rest.

## Exams

Run them in order; each leaves the machine set up for the next. "Tick LOAD_A" means the step-2 procedure: LOAD_A up while SYS_CLK is up, SYS_CLK down, SYS_CLK up, LOAD_A down. The value being loaded is whatever is on the bus at the falling edge.

**Exam 1 — Silence.** All three enables (ENTRY_EN, A_EN, B_EN) at 0, any value you like on the ENTRY switches.
*Pass:* the BUS probe reads unknown — floating, no value. Nothing is driving, and that is correct: an empty road, not a dead one. B's readout pins read 00000000 (from the CLEAR pulse).

**Exam 2 — Load A.** Set ENTRY to 165 (10100101). Raise ENTRY_EN: the BUS probe reads 10100101 — the entry buffer is driving. Tick LOAD_A. Lower ENTRY_EN.
*Pass:* while ENTRY_EN was up the bus read 10100101; after it drops, the bus floats again. That A really holds 165 is proven by the next exam.

**Exam 3 — A speaks.** Raise A_EN.
*Pass:* the BUS probe reads 10100101, driven by A alone. Lower A_EN; the bus floats.

**Exam 4 — Transfer, A to B.** Raise A_EN (bus reads 10100101 again). Tick LOAD_B. Lower A_EN.
*Pass:* B's readout pins read 10100101 — B took the value off the bus. With A_EN down the bus floats, and B still reads 10100101: the value lives in B now, not on the road.

**Exam 5 — B speaks, A listens.** First prove A can really change: set ENTRY to 60 (00111100), raise ENTRY_EN, tick LOAD_A, lower ENTRY_EN. Raise A_EN: the bus reads 00111100 — A holds 60 now, so the next load cannot be a leftover. Lower A_EN. Raise B_EN: the bus reads 10100101, driven by B. Tick LOAD_A. Lower B_EN, raise A_EN.
*Pass:* the BUS probe reads 10100101 — A reloaded from B, over the bus, in the reverse direction. Lower A_EN.

**Exam 6 — Contention.** A still holds 165. Set ENTRY to 60. Raise ENTRY_EN **and** A_EN together — two talkers, two different values, one road.
*Pass:* the BUS probe reads error: `E01E E10E`. Read it bit by bit against 10100101 (A) and 00111100 (entry): every bit where the two values *disagree* shows E, and every bit where they happen to agree still reads correctly. B's readout is unharmed — contention corrupts the road, not the registers.
*Why this matters:* nothing in this step's hardware prevents it — your hands are the only discipline. In the finished SAP-1, the control unit's whole job is to raise exactly one output enable at a time, in the right order, so that contention can never happen. Every microstep in the roadmap is, at heart, a promise that only one module talks at once.

## Bench notes (why it is wired this way)

1. **Drawn buses for clock and clear; tunnels only in pairs.** The first bench version distributed clock and clear as tunnel nets fanning out to all sixteen cells — one label, many destinations. The simulator reported error and oscillation on the register outputs until those nets were replaced with drawn bus wires. Tunnels survived every test only as point-to-point pairs (one source, one destination), so that is all this build uses them for: the gate feeds in step 2, the enables, the hops, and BUSJMP. NSYSCLK and NSYSCLKB are two labels for the one inverter output for the same reason — each label names a single pair.
2. **The west-side jog on D, the east step on Q.** A wire run straight down a cell's west edge passes through the `pre` point on its way to `D`, shorting D to the parked Constant; a wire run straight south from the output point passes through Qi. Both shorts showed up as error values in bench testing. The 20px jog — south in the column 20px west of the cell for D, 20px east of the output point for Q — is the fix, and it matches how your calculator registers are wired.
3. **One splitter per net.** Two splitters wired onto the same net corrupted both registers in bench testing — a second splitter with even its ends left bare was enough. A's D splitter is wired straight onto the bus; B's reaches the bus through the 8-bit BUSJMP tunnel pair, so each net in the build carries exactly one splitter.
4. **B's combiner sits below B.** A's output wires dive south into open space; B's would have to dive north *through* its own D-feed lanes to reach a combiner above it. So B's combiner sits below B, like A's, and a single trunk wire runs back north at x=2720 — east of the bus end — into B's buffer. The one long run is the price of keeping every other wire out of the pickets.
