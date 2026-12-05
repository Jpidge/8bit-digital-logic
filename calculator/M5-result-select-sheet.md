# M5 — Result Select + Flags

**Status:** register built and **audited clean** (Audit #8,
2026-11-26, file `calculator_circruit-35fe7e13.circ`) — all sixteen
bits net-by-net: selector `¬OP1·S + OP1·(¬OP0·P + OP0·DIV)`,
sources bit-true (bits 8–15: S seat = const 0, divider seat =
R0–R7), cell mux correct, `pre` = coincident bare Constant
(default 1) on all 16, CLOCK/CLEAR buses reach all, SR numbering
agrees end to end. M4 verified in main 2026-11-23. Flags are the
last piece of M5 (separate sheet: `M5-flags-sheet.md`). Placement
on main is settled — see below. M7 is next after that, and it
needs somewhere to put answers: this sheet is that somewhere.
Same format as the M3/M4 sheets — mechanism, hints, exams. You
build it; the sheet keeps the map.

## The mechanism, in one breath

Four machines produce answers, one register holds the answer. Between
them sits a **selector** — a 4-to-1 multiplexer, 16 bits wide — that
picks which machine's output reaches the register, chosen by the two
**OP** pins (00 ADD, 01 SUB, 10 MUL, 11 DIV). The register is a plain
16-bit load/hold buffer — two of your 8-bit registers side by side,
same per-cell shape you already know (D = load·data + ¬load·Q). When
the control unit reaches DONE it pulses the register's load, and the
answer is frozen in place for the display to read. Three flags ride
alongside: **Z** (the answer is zero), **C** (the adder's carry), and
**ERR** (divide by zero).

## The pieces

### The selector — one per bit, sixteen of them

"16 bits wide" means sixteen identical selectors, one per bit, not one
big gate. Bit *i* of the result picks bit *i* of whichever source the
OP pins point at.

Everything here is built from one shape you already own: the **choice**
from your register cell — an AND pair feeding an OR, with a select
line. Select line at 1 passes the first input; at 0, the second. Per
bit, the selector is two of those choices:

- **Choice 1** (select = OP0): P on the OP0=0 input, DIV on the
  OP0=1 input. (DIV means this bit's divider bit — Q for bits 0–7,
  R for bits 8–15.)
- **Choice 2** (select = OP1): S on the OP1=0 input, choice 1's
  output on the OP1=1 input. Choice 2's output is the selector's
  output — it feeds the register cell's DATA_IN.

Walk the four OP codes through it. OP=00 (ADD): OP1=0, so choice 2
passes S. OP=01 (SUB): OP1 still 0 — S again, because ADD and SUB
are the same pipe; the subtracting happened inside the adder, before
S ever got here. OP=10 (MUL): OP1=1, so choice 2 passes choice 1,
and OP0=0 makes choice 1 pass P. OP=11 (DIV): OP1=1 passes choice
1, and OP0=1 makes choice 1 pass DIV. Four codes, three senders.

Why only two choices: S serves two codes (00 and 01), and OP1 alone
routes it — whenever OP1 is 0 the answer is S, and OP0 never needs
a say in it. A third choice taking S on both inputs (the form this
sheet described before 2026-11-25) is valid but wasteful: it spends
a mux on every bit to make a choice that can't change anything.
This two-choice form is the leaner one, and it's what's built on
result_bench.

Per bit: two choices — four ANDs and two ORs. Sixteen bits: the
same two choices, sixteen times, plus one ¬OP0 and one ¬OP1 line
shared across the whole register. That's why one bit wired wrong
is the trap (see below).

### The four sources, per the SPEC (§8, pinned)

| OP | Source | What reaches the register |
|----|--------|---------------------------|
| 00 ADD | the adder's S | S in the low byte, **high byte tied to ground (0)** |
| 01 SUB | the adder's S | same pipe as ADD — the OP code's low bit does its work inside the adder (SUB line), not in the selector |
| 10 MUL | the multiplier's P | m15..m0 as-is, all sixteen bits |
| 11 DIV | the divider | **quotient in the low byte, remainder in the high byte** |

Two things worth noticing. First, ADD and SUB drink from the same
pipe — the selector has four positions but only three distinct
sources. Second, "zero-extended" means the high byte of an ADD/SUB
result is eight wires tied to ground. Ground is a driver, not an
absence — a floating high byte reads unknown, not zero.

### The result register

Sixteen cells, load/hold, same as the accumulator's cells. One load
pin: call it **LOAD_RES**. For the bench exams you drive it by hand;
in main, M7's DONE tick drives it. Holding LOAD_RES high re-latches
every clock — it wants one tick, like every other load in this machine.

### The flags

- **Z (zero)** = 8-input NOR of the result register's **low byte**
  (bits 0–7 all zero). An 8-input NOR is a NOT on an 8-input **OR**
  — the same decode-gate shape as decode 8, fed by the register's
  outputs, not by the selector's. It taps the flip-flops'
  stored-bit outputs — the same wires that feed SR0–SR7, a third
  branch off each one — so it reads the frozen answer. It lives
  inside `result_register` and comes out on a Z pin. (A multiply
  landing on a multiple of 256 — low byte zero, high byte nonzero —
  also raises Z; that is the low-byte choice, noted 2026-11-26.)
- **C (carry)** = the adder's C8, **latched**. It is one more register
  cell — a 17th flip-flop, Constant on pre, shared CLOCK and CLEAR,
  same load/hold choice on LOAD_RES — with its DATA_IN wired
  straight to a new C8 input pin, because the carry has only one
  sender and needs no selector. It latches the carry at the same
  moment the sixteen bits latch, so the flag can't drift later when
  the entry changes while the answer stands. Its stored bit drives
  a C output pin. It means something only for ADD/SUB (for MUL/DIV
  it sits at whatever the adder last did — it isn't gated off, it
  just isn't read).
- **ERR (divide by zero)** = (OP = 11) AND (B = 0). OP = 11 is
  OP1·OP0 through one AND; B = 0 is an 8-input NOR of the divisor
  pins B7..B0. This is the SPEC's divide-by-zero decision (§6,
  pinned): the flag goes up and the run never starts. **ERR lives
  on main, not in the register** — its inputs (OP and the entry
  register's E bus, the divisor) both live there, and its only
  customer is M7, which reads it *before* running anything to skip
  the DIV branch. It is live by design: it must be readable before
  a load, not after one.

## Placement on main (settled 2026-11-26)

The register instance sits at the machine row's height, **between
the accumulator and the display selector**, west of the display
cluster. Rejected: below everything — every bus would have had to
cross the control-pin row twice, down for inputs and back up for
outputs. Where it sits, the sixteen SR wires make a short hop east
into the display side, S and C8 drop down out of the adder, and the
long Q/R run from the divider is the same from any spot, so it
doesn't drive the decision.

**Appearance** (drawn 2026-11-26, about 200 wide × 660 tall,
pins 20 apart, one spare grid slot at each corner):

- **North:** S0–S7 and C8 (drop from the adder above).
- **West:** P0–P15, then Q0–Q7, then R0–R7 — three unbroken
  groups, numbers in order, no interleaving.
- **East:** SR0–SR15, plus Z and C (all outputs, toward the
  display). Z and C are drawn now, before the flags are built,
  so the box is only drawn once. ERR gets no pin here — it
  lives on main.
- **South:** OP0, OP1, LOAD_RES, CLOCK, CLEAR (up from the
  control row).

**Wiring order:** control lines first (CLOCK, CLEAR, LOAD_RES,
OP0, OP1), then S and C8 from the adder, then P, then the long
Q and R run from the divider, SR0–15 last.

## Bench build

Build it on a fresh circuit, **result_bench**. Feed each source with a
set of input pins (S pins, P pins, Q pins, R pins), plus OP1/OP0 pins
and a LOAD_RES pin. Output pins on the register's sixteen bits, and
flag pins Z and C. ERR is built on main, not on the bench — it reads
OP and the entry bus, which live there. The C flag needs the adder's
C8 — feed it with a pin on the bench for now; in main it wires to the
real C8.

## Proof — by hand, before it touches main

Set the source pins, set OP, pulse LOAD_RES once, read the register.

- **ADD 25 + 17:** OP = 00, S = 00101010 (42) → register 0x002A = 42,
  Z = 0, C = 0.
- **SUB 42 − 17:** OP = 01, S = 00011001 (25), C8 = 1 (no borrow) →
  register 0x0019 = 25, C = 1.
- **MUL 13 × 11:** OP = 10, P = 0000000010001111 (143) → register
  0x008F = 143.
- **DIV 45 ÷ 6:** OP = 11, Q = 00000111, R = 00000011 → register
  **0x0307** = 775. That number is the byte-order check: quotient
  low, remainder high. If you read 0x0703, the bytes are swapped.
- **Zero:** 5 − 5 → register 0x0000, Z = 1.
- **ERR:** OP = 11, B = 00000000 → ERR = 1. The register is
  untouched — nothing was run, nothing was latched.

## Traps

1. **One bit wired wrong** — sixteen selectors, ninety-six ANDs.
   Wire one bit's source row to the wrong pipe and exactly one bit
   of every answer is wrong, in a way that looks like the unit
   miscomputed. Check each bit's four source taps against the table
   above before you trust an exam. (Today's S-feed off-by-one, same
   species, one cell over.)
2. **DIV byte order** — quotient low, remainder high. Swapped, 45÷6
   latches 0x0703 and everything downstream reads nonsense.
3. **Floating high byte on ADD/SUB** — tie it to ground. An unconnected
   wire is unknown, and unknown in the high byte poisons the display
   later.
4. **Z and C tap the register, not the selector** — they must read
   the frozen answer. Tapping the selector's output makes the flags
   flicker while the sources settle. ERR is the exception: it is
   live by design, read before anything runs, and lives on main.
5. **LOAD_RES is one tick** — a held-high load re-latches every clock,
   and the next answer overwrites the one you're reading.

## After this step

The result path is done. M7's DONE tick takes over LOAD_RES, and the
display widening (M6: the 16-bit double-dabble, five digits) reads the
register from here. M7 is the conductor — this sheet built its stage.

**Later, after the calculator is finished and verified:** rework
main's layout to mirror a physical breadboard calculator, as a
template for a hardware build. The verified logic lives inside the
subcircuits, so that rework is re-drawing appearances and re-routing
wires, not re-designing anything. Not a task now.
