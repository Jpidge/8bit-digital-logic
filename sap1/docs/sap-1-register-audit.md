# SAP-1 — audit of the register boxes (`reg_a` / `reg_b`, `ff_d`)

_Audited 2026-12-03 from your `sap1.circ` (the 19:54 CT version) by reading the nets straight out of the file — the same method as the 56/56 auto_seq audit and the 31/31 step-one battery. The box circuits are what this audit covers. The file predates the entry pins you added in your live session afterwards, so main's current state is not described here; nothing below depends on it._

## Verdict 1 — `ff_d` IS `d_ff_nand`. The question is closed.

Same six pins (the names differ only in case: D/d, clk/clock, clr/clear), same gates (four 3-input NANDs, two 3-input ORs with all inputs negated, one NOT), same 68 wires, same 28 nets — an exact match, gate for gate and wire for wire, against the `d_ff_nand` in your calculator file. Only the layout and the gate labels (n1–n6 vs dfn1–dfn6) differ.

What that carries over, no separate test needed: `pre` is active-low (a Constant 1 parks it), `clear` is clockless (a 1 zeroes the cell immediately, no tick), and the cell is level-sensitive the way the calculator's is. The clear path is part of the identical network, so there is no separate clear test to run — if the calculator's cell clears, this one clears.

## Verdict 2 — splitter bit order: consistent, and it agrees with your live run

Both splitters in each box are set the same way: end 0 carries bit 7, end 7 carries bit 0. Bit 7 lands in the leftmost cell, bit 0 in the rightmost, on the way in and on the way out — so a value round-trips unchanged. That is the wiring behind what you saw live: 11000000 came back 11000000, not flipped. The lopsided exam in the exams note is the live confirmation of the same fact.

## Verdict 3 — the twins are exact, and the chooser is wired right in all 16 cells

`reg_a` and `reg_b` match net for net (64 nets each, identical structure). In every cell of both boxes, D is (LOAD AND bus bit) OR ((NOT LOAD) AND own output): LOAD feeds one AND per cell and the shared NOT, the NOT feeds the second AND per cell, and the cell's own output feeds that second AND. The clock runs clean to all eight cells, CLEAR reaches all eight cells, and one parked Constant sits on each cell's `pre`. The buffer sits where it should: combiner trunk into the buffer, buffer out to BUS_OUT, EN onto the buffer's control point — verified in both boxes. Qi is unconnected on all sixteen cells; it is spare, not a fault.

## The one gap — VAL is in neither box

The settled convention had a VAL pin (always-on stored value: the bench readout now, the ALU feed later). Your boxes do not have one, and the exams note works around it by reading through EN and the bus, which is fine for now. If you want it, it is one pin and one wire per box, tapped off the combiner trunk before the buffer — both runs checked clear, nothing crosses them:

- **reg_a:** VAL pin at (470,800), width 8, output; wire (410,800) to (470,800).
- **reg_b:** VAL pin at (450,810), width 8, output; wire (390,810) to (450,810).

Optional. It only becomes necessary when the ALU arrives, or when you want to read a box without touching the bus.

## On the transfer blockage, for the redo

Your live finding stands: the entry pins join the same bus spine (x=610) that already carries both boxes' in and out stubs, so an entry value and a speaking register fight on it — that is the EE00 0000 you saw. The fix is yours (entry buffer plus entry_en, one enable up at a time). One thing worth knowing before the redo: B's error bits vanish on the next clean load. A load overwrites all eight bits, so no clear is needed first — though pulsing CLEAR first is still the tidy way to prove B is empty before you load it.
