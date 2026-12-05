# SAP-1 — Build Sheet: the register box (`reg8`)

_This is the next step after the step-one bus sheet (`sap-1-step1-bus-sheet.md`): the register, packaged as a box. The step-one bench built A and B flat in the main circuit; from here on, every register in the SAP-1 is one of these boxes, and the step-one circuit's job — proving the bus works — is done. Build this box in your SAP-1 file, then build the bench below it in the same file to prove the box before you use it._

_Verified 2026-12-03: this exact circuit was built in scratch and run in real Logisim v5.0.0. A 23-row test-vector battery covering exams 1–5 passed **22 / 23**, and the contention exam showed the bus reading `E01E E10E` with the stored value unharmed — the one "failure" is the runner's, not the circuit's: it cannot express E as an expected value, so that row scores as a failure while the pattern it printed is exactly the right one. The box circuit on its own, driven directly, passed **10 / 10**. The bench notes at the end record the two places where the obvious wiring failed that battery and what replaced it — build it the way the steps say, not the obvious way._

**Out of scope for this sheet** (later roadmap steps, do not build them now): the ALU, RAM + MAR, the program counter, the instruction register, and the control unit. Here, hands drive the control lines: your fingers are the control unit for one more step.

## What it does

One 8-bit register, in a box, with three faces that matter:

- **BUS_IN** (8 bits in) — the register listens here. Whatever is on the bus when it is clocked, it keeps.
- **BUS_OUT** (8 bits out, tri-state) — the register talks here, but only while its **EN** is raised. EN down, the box is silent on the bus.
- **VAL** (8 bits out, always on) — the stored value, straight out of the register, no enable in the way. This is the bench's readout now: it proves the box without touching the bus. Later it becomes the ALU's feed — the register's value reaching the adder without ever going near the bus.

Inside the box, everything is the step-one A register, moved indoors: the same eight `d_ff_nand` cells, the same D splitter, the same combiner and Controlled Buffer, the same clock gate and the same drawn CLEAR bus. The only new wire inside is the VAL tap, one wire off the combiner trunk. Nothing about the cells changes; the box is packaging, not a new machine.

**The naming rule, settled before this sheet was written:** the pins on the box are plain roles, identical in every register — BUS_IN, BUS_OUT, VAL, LOAD, EN, SYS_CLK, CLEAR. The register's identity lives in the control-line names *outside* the box: LOAD_A and A_EN for A, LOAD_B and B_EN for B. A pin inside a subcircuit is a pin on the box's face forever, so the eight one-bit test pins from the step-one discussion are dropped — testing lives in the bench circuit below, not inside the production box.

**New words, defined once:**

- **Subcircuit** — a circuit used as a part inside another circuit. You build `reg8` once, and then you place it in the bench the way you would place a gate: it shows up as a box with pins on its faces.
- **Box face** — the side of a subcircuit's box where a pin lands. Logisim draws the box from the pins: inputs on the west face, outputs on the east face, in the order of their positions in the circuit. The pin coordinates in step 1 below decide the face layout, so place them where the sheet says.
- **VAL** — the always-on output face of the box: the stored value, readable at any time, whether the box is talking on the bus or not. In the step-one bench this job was done by B's eight readout pins; the box folds them into one 8-bit face.
- **Control route** — one signal's private path from a hand pin to a box port. Four control lines run from the west edge to the box in the bench, and each gets its own route — bench note 1 says why they must never share one.

## Parts (all yours, nothing new to learn)

- The **d_ff_nand** subcircuit, already in your SAP-1 file from step one.
- 8 × **d_ff_nand** instances — the cells.
- 8 × **Constant** (default value 1) — one parked on each cell's `pre` pin.
- 1 × AND gate, narrow (size 30), 2 inputs — the clock gate.
- 1 × NOT gate, narrow (size 30) — the shared clock inverter.
- 2 × **Splitter** (fanout 8, incoming 8, spacing 1, appear: left) — one facing east (the D feed), one facing west (the output combiner).
- 1 × **Controlled Buffer** (width 8, size 20), facing south — the tri-state bank between the stored bits and BUS_OUT. The Controlled Buffer is in the Gates library. Its control pin is the output enable: control 1 = driving, control 0 = high-impedance.
- **Tunnels** — 12 in total, always in same-label pairs: NSYSCLK, LOAD, EN (one pair each) and QA0–QA7 (one pair per bit, the Q hops).
- 6 input pins — SYS_CLK, CLEAR, LOAD, EN (1 bit each) and BUS_IN (width 8).
- 2 output pins — BUS_OUT and VAL (width 8 each).

**d_ff_nand port map** (same as everywhere else in your machines): for a cell placed at (x, y), `pre` is at (x, y+20), `D` at (x, y+40), `clk` at (x, y+60), `clr` at (x, y+80), the flip-flop output at (x+90, y+20), and Qi at (x+90, y+40). `pre` is active-low: a Constant 1 parks it. `clr` is clockless: a 1 on `clr` zeroes the cell immediately, no tick needed.

**Gate port map** (gates face east): a narrow 2-input gate at (x, y) takes its top input at (x−30, y−10), its bottom input at (x−30, y+10), output at (x, y). A narrow NOT takes its input at (x−30, y), output at (x, y).

**Splitter port map** (fanout 8, spacing 1, appear left): the trunk — the 8-bit side — is the placement point itself. Facing east, end *k* is at (locx+20, locy−80+10k): end 0 at the top, end 7 at the bottom, and end *k* carries bit *k*. Facing west, end *k* is at (locx−20, locy+10+10k), again end 0 at the top. A splitter works both ways: trunk-to-ends when a register reads the bus, ends-to-trunk when a register's outputs are gathered back into one 8-bit value.

**Controlled Buffer port map**: the placement point is the **output**. Facing south: input at (locx, locy−20), control at (locx−10, locy−10).

## Layout

The box circuit, top to bottom:

- **y=100–500, west edge:** the pins in a column at x=100 — SYS_CLK (100,100), CLEAR (100,150), LOAD (100,250), EN (100,300), BUS_IN (100,500). The clock gates sit just east of the top pins.
- **y=300:** the cells' row. Eight cells at y=300, bit 7 leftmost: cell x = 800, 980, 1160, 1340, 1520, 1700, 1880, 2060 for bits 7 down to 0 (180 apart).
- **y=190:** the D splitter at (300,190), its trunk diving south to the BUS_IN pin.
- **y=690:** the output combiner at (2260,690), its trunk running south into the buffer at (2260,900).
- **East edge:** VAL leaves at (2400,880); BUS_OUT leaves at (2260,1050).

The bench circuit, in the same file, below the box in spirit but placed wherever is open: the reg8 instance at (1000,400), the entry buffer at (240,500), the bus running at y=420 *below* the box's west ports, wrapping up the east side at x=1100 into BUS_OUT.

## Build the box, in order

### 1. The circuit and the pins

Create a new circuit in your SAP-1 file and name it **reg8**. Place the pins labelled exactly, at these coordinates — their positions decide the box's faces:

- Inputs, west edge at x=100: **SYS_CLK** (100,100), **CLEAR** (100,150), **LOAD** (100,250), **EN** (100,300), **BUS_IN** (100,500) with its width set to 8.
- Outputs, east edge: **BUS_OUT** (2260,1050), width 8; **VAL** (2400,880), width 8.

When the box is placed in another circuit, its west face reads top to bottom SYS_CLK, CLEAR, LOAD, EN, BUS_IN, and its east face reads BUS_OUT, VAL. That is the face every register in the SAP-1 will show.

### 2. The clock cluster — one inverter, one gate, one bus

The box loads on the **falling** edge of SYS_CLK, the house rule: the cell clocks are fed from SYS_CLK run through one shared NOT, ANDed with LOAD. The box loads at the falling edge only while LOAD is raised.

- Place a NOT gate at (240,100). Wire SYS_CLK (100,100) to its input (210,100).
- Wire the NOT's output (240,100) east to (360,100). Place a Tunnel labelled **NSYSCLK** at (340,100), sitting on that wire.
- Place an AND gate at (500,240) — the clock gate. Place a Tunnel labelled **NSYSCLK** on its top input point (470,230) and a Tunnel labelled **LOAD** on its bottom input point (470,250).
- Wire LOAD (100,250) east to (120,250) and place a Tunnel labelled **LOAD** at (120,250).
- Wire the AND's output (500,240) east to (540,240), then south to (540,360), then east along y=360 to (2060,360). This is the **clock bus**: it runs straight through the `clk` point of every cell (the cells arrive in step 4; the bus passes through (800,360), (980,360), and so on).

**How a tick works, once** (the exams use this constantly): with SYS_CLK up, raise LOAD. Drop SYS_CLK to 0 — that falling edge is the tick, and the box loads whatever is on BUS_IN at that moment. Raise SYS_CLK back to 1, then lower LOAD. In short: LOAD up, clock down, clock up, LOAD down.

### 3. CLEAR — one drawn bus

- Wire CLEAR (100,150) east to (310,150), then south to (310,380).
- Wire east along y=380 to (2060,380). This is the **clear bus**, through every cell's `clr` point.

CLEAR is a level, not a tick: raise it and the box zeroes immediately; lower it and it holds. Pulse it once before the exams.

### 4. The cells and the D feed

- Place eight d_ff_nand cells at y=300: bit 7 at (800,300), bit 6 at (980,300), bit 5 at (1160,300), bit 4 at (1340,300), bit 3 at (1520,300), bit 2 at (1700,300), bit 1 at (1880,300), bit 0 at (2060,300). Below, a cell's x is called DX: DX = 800, 980, 1160, 1340, 1520, 1700, 1880, 2060 for bits 7–0.
- Place a Constant exactly on each cell's `pre` point (DX, 320) — parked at 1, the usual convention; it sits on the point and conducts with no wire.
- Each cell's `clk` point (DX, 360) already lies on the clock bus from step 2, and each `clr` point (DX, 380) on the clear bus from step 3. Nothing to wire — the buses pass through the points.
- Place a Splitter at (300,190), facing east (fanout 8, incoming 8, spacing 1, appear left). Wire its trunk point (300,190) south to (300,500), then west to the BUS_IN pin (100,500). Its ends sit at (320, 110) for bit 0 up to (320, 180) for bit 7 — end *k* at (320, 110+10k).
- For each bit *k*, wire its end east along its lane to (DX−20, 110+10k), then south to (DX−20, 340), then east into the cell's `D` point (DX, 340). The lane turns south 20px *west* of the cell and enters D from the west — the step-one sheet's bench note 2 says why it must not run straight down the cell's edge.

### 5. The output path — combiner, buffer, VAL tap

Each cell's stored bit leaves by its output point (DX+90, 320). The eight bits are gathered by a west-facing splitter working in reverse, then land on BUS_OUT through the Controlled Buffer. VAL is one wire off the trunk, before the buffer.

- For each bit *k*: wire the cell's output point (DX+90, 320) east to (DX+110, 320), then south to (DX+110, 350). Place a Tunnel labelled **QA*k*** at (DX+110, 350) — QA7 for bit 7, down to QA0 for bit 0.
- Place the second Tunnel labelled **QA*k*** at (DX+110, 390), and wire from it south to (DX+110, 700+10k), then east into the combiner's end *k* at (2240, 700+10k). The pair of tunnels is the **hop**: the wire jumps from y=350 to y=390, passing over the clock bus (y=360) and the clear bus (y=380) without touching either.
- Place a Splitter at (2260,690), facing west. Its ends are the points (2240, 700+10k) you just wired. Wire its trunk point (2260,690) south to (2260,880). This trunk is the stored value itself: everything downstream reads from it.
- Place a Controlled Buffer at (2260,900), facing south, width 8. Its input point is (2260,880) — the trunk wire lands on it. Its output is (2260,900).
- Wire EN (100,300) east to (120,300), Tunnel **EN** at (120,300). Place the second Tunnel **EN** exactly on the buffer's control point (2250,890).
- **VAL:** wire from the trunk point (2260,880) east to the VAL pin (2400,880). One wire, no buffer, no enable — VAL reads the stored bits whenever they exist.
- **BUS_OUT:** wire the buffer's output (2260,900) south to the BUS_OUT pin (2260,1050).

The box is finished. It listens through its D splitter, talks through its combiner and buffer, shows its stored value on VAL at all times, and EN is the only thing that can make it talk.

## Build the bench, in order

The bench is a second circuit in the same file, named **main** (or any scratch name). It holds one reg8 instance, an entry buffer that plays the entry switches, and two probe pins. No arithmetic anywhere — the bench only proves the box.

### 6. The bench pins and the instance

- Place the input pins down the west edge, labelled exactly: **SYS_CLK** (100,100), **CLEAR** (100,150), **LOAD** (100,250), **EN** (100,300), **ENTRY_EN** (100,350), **ENTRY** (100,500) with its width set to 8.
- Place two output pins, the probes: **BUS** (200,420), width 8; **VAL** (1060,380), width 8.
- Place a **reg8** instance at (1000,400). Its west ports land at (800,320) for SYS_CLK, (800,340) for CLEAR, (800,360) for LOAD, (800,380) for EN, and (800,400) for BUS_IN. Its east ports land at (1000,340) for BUS_OUT and (1000,380) for VAL. Every wire below is named by the port it ends on.

### 7. The control routes — four separate runs, never a shared column

Each control signal gets its own route from its hand pin to its box port: east to its own x, straight down to its port row, east into the port. The horizontals stop short of the next route's column, so no drop crosses a wire that is not its own.

- **SYS_CLK:** wire (100,100) east to (700,100), south to (700,320), east into the port (800,320).
- **CLEAR:** wire (100,150) east to (650,150), south to (650,340), east into the port (800,340).
- **LOAD:** wire (100,250) east to (600,250), south to (600,360), east into the port (800,360).
- **EN:** wire (100,300) east to (550,300), south to (550,380), east into the port (800,380).

Bench note 1 says what happens if these four share one column instead. Do not "tidy" them into a single spine.

### 8. The bench bus and the entry path

The bus runs at y=420 — *below* the box's west ports, so the BUS_IN drop never passes through a control port — and wraps up the east side at x=1100 into BUS_OUT. VAL's probe wire is kept short so the wrap never crosses it.

- Place a Controlled Buffer at (240,500), facing east, width 8. Its input point is (220,500), its control point is (230,510), its output is (240,500) itself.
- Wire the ENTRY pin (100,500) east to the buffer's input (220,500).
- Wire ENTRY_EN (100,350) east to (120,350) and place a Tunnel labelled **ENTRY_EN** at (120,350). Place the second Tunnel labelled **ENTRY_EN** exactly on the buffer's control point (230,510).
- Wire the buffer's output (240,500) north to (240,420), onto the bus.
- Draw the bus: one wire from (200,420) to (240,420), one from (240,420) to (800,420), one from (800,420) to (1100,420). The BUS probe pin from step 6 sits on its west end. Split the run at (240,420) and (800,420) — every junction is a shared endpoint.
- Wire the BUS_IN drop: (800,420) north to the BUS_IN port (800,400).
- Wire the east wrap: (1100,420) north to (1100,340), then west into the BUS_OUT port (1000,340).
- Wire VAL: the VAL port (1000,380) east to the VAL probe pin (1060,380). The probe wire ends at x=1060 on purpose — the east wrap at x=1100 never crosses it.

Before the exams: pulse CLEAR (raise it, lower it). The box reads zero on VAL, both enables off, the bus floating. That is the box at rest.

## Exams

Run them in order; each leaves the machine set up for the next. "Tick LOAD" means the step-2 procedure: LOAD up while SYS_CLK is up, SYS_CLK down, SYS_CLK up, LOAD down. The value being loaded is whatever is on the bus at the falling edge.

**Exam 1 — Silence.** ENTRY_EN and EN at 0, any value you like on the ENTRY switches.
*Pass:* the BUS probe reads unknown — floating, no value. Nothing is driving, and that is correct: an empty road, not a dead one. VAL reads 00000000 (from the CLEAR pulse).

**Exam 2 — Load 165.** Set ENTRY to 165 (10100101). Raise ENTRY_EN: the BUS probe reads 10100101 — the entry buffer is driving. Tick LOAD. Lower ENTRY_EN.
*Pass:* while ENTRY_EN was up the bus read 10100101; after it drops, the bus floats again. VAL reads 10100101 — the box holds 165. That VAL proves it without touching the bus.

**Exam 3 — The box speaks.** Raise EN.
*Pass:* the BUS probe reads 10100101, driven by the box alone, and VAL still reads 10100101. Lower EN; the bus floats, VAL unchanged.

**Exam 4 — Clear.** Raise CLEAR, then lower it.
*Pass:* VAL reads 00000000 immediately on the raise — CLEAR is a level, no tick needed — and stays 00000000 after the lower. The box holds nothing now.

**Exam 5 — Load 60, speak it.** Set ENTRY to 60 (00111100). Raise ENTRY_EN: the bus reads 00111100. Tick LOAD. Lower ENTRY_EN. Raise EN.
*Pass:* the BUS probe reads 00111100 and VAL reads 00111100. Lower EN; the bus floats, VAL still 00111100.

**Exam 6 — Contention.** The box still holds 60. Set ENTRY to 165. Raise ENTRY_EN **and** EN together — two talkers, two different values, one road.
*Pass:* the BUS probe reads error: `E01E E10E`. Read it bit by bit against 10100101 (entry) and 00111100 (the box): every bit where the two values *disagree* shows E, and every bit where they happen to agree still reads correctly. VAL is unharmed — it still reads 00111100. Contention corrupts the road, not the registers. Lower both enables; the bus floats, VAL still 00111100.
*Why this matters:* nothing in this step's hardware prevents it — your hands are the only discipline. In the finished SAP-1, the control unit's whole job is to raise exactly one output enable at a time, in the right order, so that contention can never happen. Every microstep in the roadmap is, at heart, a promise that only one module talks at once.

## Using the box

Two instances make the step-one pair: place a second reg8, wire its LOAD to a hand pin (or control line) called **LOAD_A** and its EN to **A_EN**, and the first box's to **LOAD_B** and **B_EN** — or the other way round, the names are yours; the point is the identity lives outside the box. Both BUS_IN faces join the W bus, both BUS_OUT faces join the W bus, and the step-one transfer exam (A to B, then B to A) runs unchanged, with VAL on each box doing the job B's readout pins did. When the ALU arrives, each box's VAL face feeds it directly — no bus traffic, no enable needed.

## Bench notes (why it is wired this way)

1. **Four control lines, four routes — never one shared column.** The first bench version ran SYS_CLK, CLEAR, LOAD and EN all down a single vertical column at x=600, with a branch at each port row. A continuous column is one net, so the four lines were shorted together: every vector drove that net with conflicting values (CLEAR 1 against LOAD 0), the whole net read E, the cells never cleared, and the battery failed 0 / 23 with VAL and BUS all error from the very first row. The box itself was fine the whole time — driven directly, it passed 10 / 10. The fix is the four separate drops in step 7, each stopping short of the next drop's column. *Diagnostic to remember:* if every output reads E from the first row, before any tick, suspect a shorted control net, not the register — a register that has never been cleared reads unknown, not error; error from power-on means a driver is fighting.
2. **The bus wraps under the box, not through its ports.** The bus runs at y=420, below the west ports, and the BUS_IN drop climbs into its port from below — so no bus wire passes through a control port point. The first layout ran the bus at the CLEAR port's height and the port jog rode the bus wire; the wrap at x=1100 and the short VAL probe (ending x=1060) are the same idea on the east side: the wrap never crosses the VAL wire.
3. **One splitter per net, tunnels only in pairs.** Carried over from the step-one sheet: two splitters wired onto the same net corrupted both registers in bench testing, and tunnels survived only as point-to-point pairs. This box carries exactly one splitter on the D net and one on the Q net, and every tunnel here names a single pair — NSYSCLK, LOAD, EN, and the QA hops. VAL taps the combiner trunk directly; it is not a second splitter.
4. **The west-side jog on D, the east step on Q.** Also carried over: a wire run straight down a cell's west edge passes through the `pre` point on its way to `D`, shorting D to the parked Constant; a wire run straight south from the output point passes through Qi. The 20px jog — south in the column 20px west of the cell for D, 20px east of the output point for Q — is the fix, and it matches how your calculator registers are wired.
5. **The runner cannot spell E.** The test-vector runner rejects the letter E in an expected value, so the contention row is written with don't-care in the battery file and judged by the pattern the runner prints instead. That is how the step-one battery was scored too, and it is why the headline says 22 / 23 rather than 23 / 23: the circuit passed everything; the tool cannot express the one row that is supposed to read error.
