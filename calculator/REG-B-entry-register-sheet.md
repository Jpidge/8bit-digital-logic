# REG B — Entry Register + Display Select

**Status:** M4 verified in main 2026-11-23 — the 45÷6 exam passed
hands-free (quotient 7, remainder 3, DIV_DONE raised). M5's sheet is
written. This sheet is the piece John found himself the same
afternoon: entering the second number was invisible, because the B
pins feed the combinational adder directly — the sum exists the
instant the pins land, and the display path only reads the
accumulator. The entry needs to be a stored state, not pins. Same
format as the M3/M4/M5 sheets — mechanism, hints, exams. You build
it; the sheet keeps the map.

## The mechanism, in one breath

A **register for the entry** — the SPEC's REG B (§10, pinned: "A and
B latched into REG A / REG B"). It is the accumulator's twin: a plain
8-bit load/hold buffer, same per-cell shape (D = load·data + ¬load·Q).
Its data in is the entry pins; one pulse of **LOAD_ENTRY** latches
whatever sits on them, and from then on the number is state — it
survives the pins being changed, it can be displayed, and it feeds
every unit from one stable source. Beside it sits an 8-bit **display
selector**: while you're typing it feeds the converter the entry
register; after an operation it feeds the converter the accumulator.
A **SHOW** pin flips between the two by hand for now; M7 drives it
later, because the sequencer is the one who knows which moment you're
in.

## The pieces

### The entry register — the accumulator's twin

Eight cells, load/hold, built on your d_ff_nand exactly like the
accumulator. Data in: the entry pins. Load pin: call it
**LOAD_ENTRY**. Clear: the shared CLEAR. Outputs: call them
**E7..E0** — not B7..B0, and not B7s..B0s. Three things in this
machine already wear B names (the adder's B inputs, the
accumulator's stored outputs), and reusing the name is how a wire
lands on the wrong net. E for entry.

Its outputs feed, in main:

- the adder's B bank (B7..B0) — replacing the direct pin feeds.
- the multiplier's ma7..ma0.
- the divider's D7..D0.
- the display selector's entry side.

One stable operand source for all three units, instead of three
separate pin feeds that all have to agree.

### The display selector — one per bit, eight of them

"8 bits wide" means eight identical 2-to-1 selectors, one per bit,
same choice shape as a cell's load/hold: `SHOW·E_i + ¬SHOW·ACC_i`.
Bit *i* picks bit *i* of the entry register when SHOW = 1, the
accumulator's bit *i* when SHOW = 0. Sixteen ANDs and eight ORs, plus
one NOT on SHOW.

It sits **in front of the converter's input** — the accumulator
bundle that runs along the top of main, into the shift register. It
does not sit after the shift register: once the converter has eaten
a value, the displays are already committed.

SHOW is a pin you set by hand for now: 1 while typing the second
number, 0 after an operation. M7 takes it over in the finished
machine — entering → show entry; DONE → show result.

## Bench build

Build it on a fresh circuit, **entry_bench**. Input pins for the
entry value, a LOAD_ENTRY pin, a SHOW pin, and a second set of input
pins standing in for the accumulator. Output pins on E7..E0 and on
the selector's eight outputs. (The C flag needs nothing here; the
register is pure storage.)

## Proof — by hand, before it touches main

- **Load and hold:** pins = 00000101, pulse LOAD_ENTRY once → E
  reads 00000101. Now set the pins to 00001010 and do *not* load →
  E still reads 00000101. The number is state now; the pins are just
  a keyboard.
- **Display select:** SHOW = 1 → selector outputs read the entry
  register (00000101). SHOW = 0 → selector outputs read the
  pretend-accumulator pins. Flip it back and forth; the selector
  must follow cleanly, no flicker, no unknown.
- **The 5 + 10 walk, the moment this sheet exists for:** entry 5,
  LOAD_ENTRY, SHOW = 1 → you see 5. Set pins to 10, LOAD_ENTRY,
  SHOW = 1 → you see **10** — the number that was invisible before.
  Then the add runs, the accumulator takes 15, SHOW = 0 → you see
  15. Three displays in one operation, each one the right number at
  the right moment.

## Traps

1. **One driver per net** — when the register's outputs take over
   the adder's B bank, the multiplier's ma, and the divider's D, the
   old direct pin wires come off. A pin and a register output on the
   same net fight, and the fight shows up as E exactly when the two
   disagree — the same species as the S0 weld into Q6's net, and the
   same species as the bad weld in main today.
2. **SHOW must be a clean 0 or 1** — a floating select makes the
   selector answer garbage on all eight bits. It gets a pin you set
   by hand now; it is never left unconnected.
3. **LOAD_ENTRY is one tick** — a held-high load re-latches every
   clock, and the next entry overwrites the one you're reading.
4. **The selector goes in front of the converter, not after it** —
   intercept the accumulator bundle on its way into the shift
   register. Downstream of the converter there is nothing left to
   select.
5. **Names** — E7..E0 for the register's outputs. If you call them
   B anything, the file will eventually convince you the adder's B
   inputs and the register's outputs are the same net. They are not.

## After this step

The entry is state, and the display can show it. M5's result
register still wants building — when it lands, the selector's
accumulator side becomes the result register, and M7's DONE tick
takes over both LOAD_ENTRY's successor and the SHOW pin. The
finished machine types a number, shows the number, presses GO, and
shows the answer — and this sheet is the first half of that promise.
