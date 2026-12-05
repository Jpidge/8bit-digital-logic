# SAP-1 — bus note + exams for the twins (reg_a / reg_b)

_Your boxes are already built, and the chooser load is the one to keep — this note is not a rebuild sheet. It is the two things that come next: the one trap waiting while you draw the bus, and the exam list for when the bus is drawn. Verified 2026-12-03 in scratch, real Logisim v5.0.0, on a register box with your exact face (bus in, bus out, load, enable, clock, clear)._

## The trap: one route per control line, never a shared column

The first bench I ran wired SYS_CLK, CLEAR, LOAD and EN all down a single vertical column, with a branch at each port row. A continuous column is **one net**, so the four lines were shorted together. Every vector drove that net with conflicting values — CLEAR 1 against LOAD 0 — the whole net read E, the cells never cleared, and the battery failed **0 / 23** with every output error from the very first row. The box itself was fine the whole time; driven directly it passed 10 / 10.

**The fix:** each control signal gets its own route from its hand pin to its box port — east to its own x, straight down to its port row, east into the port — and each horizontal stops short of the next route's column, so no drop crosses a wire that is not its own. (In the scratch bench the columns were SYS_CLK x=700, CLEAR x=650, LOAD x=600, EN x=550; use whatever spacing fits your file, the principle is what matters.)

**Diagnostic to remember:** if every output reads E from the first row, before any tick, suspect a shorted control net, not the register. A register that has never been cleared reads unknown, not error; error from power-on means a driver is fighting.

## The bus, in two sentences

One talker at a time, everyone else silent — that is the whole discipline, and the control unit's eventual job is just to enforce it. Run the bus below the boxes' west ports and drop up into BUS_IN from below, so no bus wire passes through a control port point; keep any probe wire short of wherever the bus wraps up the east side into BUS_OUT.

## Exams — run them in order

"Tick LOAD" means: LOAD up while SYS_CLK is up, SYS_CLK down (that falling edge is the tick), SYS_CLK up, LOAD down. The value loaded is whatever is on the bus at the falling edge. Before the exams, pulse CLEAR once; both boxes read zero, all enables off, the bus floating.

**Exam 1 — Silence.** All enables at 0, any value on the ENTRY switches.
*Pass:* the bus reads unknown — floating, no value. An empty road, not a dead one.

**Exam 2 — Load A with 165.** ENTRY = 10100101, ENTRY_EN up (bus reads 10100101), tick LOAD_A, ENTRY_EN down.
*Pass:* bus floats again; A holds 165, proven by the next exam.

**Exam 3 — A speaks.** A_EN up.
*Pass:* bus reads 10100101, driven by A alone. A_EN down; bus floats.

**Exam 4 — Clear.** CLEAR up, then down.
*Pass:* A reads 00000000 immediately on the raise — CLEAR is a level, no tick needed.

**Exam 5 — The lopsided pattern (the bit-order proof).** ENTRY = 11000000, ENTRY_EN up, tick LOAD_A, ENTRY_EN down, A_EN up.
*Pass:* bus reads 11000000 — not 00000011. If the splitters' bit order were reversed, the pattern comes back flipped; a lopsided pattern is the only thing that can tell you. This also proves ff_d loads and holds a real value: if its preset were wired backwards, the load would not land at all.

**Exam 6 — Transfer, A to B.** A still holds 11000000. A_EN up (bus reads 11000000), tick LOAD_B, A_EN down.
*Pass:* B holds 11000000 — read it by raising B_EN and watching the bus. Then transfer it back the same way (B_EN up, tick LOAD_A, B_EN down, A_EN up) and confirm A reads 11000000 again. The road works in both directions.

**Exam 7 — Contention, on purpose, once.** A holds 11000000. Set ENTRY to 00111100. Raise ENTRY_EN **and** A_EN together — two talkers, two different values, one road.
*Pass:* the bus reads error, bit by bit: every bit where the two values disagree shows E, every bit where they agree still reads correctly. The registers are unharmed — contention corrupts the road, not the boxes. Lower both enables; the bus floats.
