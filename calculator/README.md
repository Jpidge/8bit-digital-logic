# The 8-Bit Calculator — the machine that taught the SAP-1

A gate-level 8-bit calculator built in Logisim Evolution, November–
December 2026: the predecessor project to the [SAP-1 computer](../sap1/),
and the bench where every technique the SAP-1 later used — chooser
registers, net audits, exhaustive test-vector exams — was learned the
hard way.

**Status: complete**, including the automatic sequencer that runs the
panel hands-free.

## What it does

Two 8-bit operands A and B, a 2-bit operation select, and four
operations:

| OP | Operation | Result |
|---|---|---|
| 00 | ADD | A + B |
| 01 | SUB | A − B |
| 10 | MUL | A × B (16-bit product) |
| 11 | DIV | A ÷ B — quotient and remainder; divide by zero raises ERR |

Results up to 16 bits are converted from binary to BCD and shown on
five 7-segment displays (largest product: 255 × 255 = 65025), with
status flags alongside.

## The blueprint

**`SPEC.md`** is the canonical design spec — the source every module
was built from and checked against. Values in it are pinned: op codes,
module list, display format, exam expectations. If a sheet and the
SPEC ever disagreed, the SPEC won. **`blueprint.html`** is the
blueprint page itself — the rendered, drawing-style presentation of
that spec. And **`see-the-conductor.html`** is the companion page for
M7: the sequencer's states and signals, drawn so the conductor's whole
cycle can be seen at a glance.

## Modules

| Module | What it is |
|---|---|
| M0 | Clock and entry — the front panel's heartbeat |
| M1/M2 | The adder/subtractor core, grown from a single full-adder cell (a March 2020 pencil drawing of that cell is the project's founding artifact) |
| M3 | Multiplier — shift-and-add over the adder |
| M4 | Divider — shift-and-subtract, with quotient/remainder registers and the divide-by-zero ERR flag |
| M5 | Result select + flags — routes the right unit's output to the display path and remembers the status bits |
| M6 | Display — binary-to-BCD converter (decode exactly 9 per digit) feeding the 7-segment sequencer |
| M7 | The conductor — a Gray-code sequencer (IDLE → LOAD → EXECUTE → DONE) that runs a full calculation from one GO pulse, including the display sequencer and back-to-back runs |
| Telnet front-end | An experiment: digits arriving over a socket on port 8000, keyed into the machine (see the AVQ retiming sheet for its final fix) |

## Files

- `calculator_circruit-283786a4.circ` — the finished calculator (final
  audited file, December 3, 2026)
- `SPEC.md` — the canonical design spec; `blueprint.html` — the
  blueprint page rendered from it; `see-the-conductor.html` — the M7
  sequencer, drawn
- `M3-…`, `M4-…`, `M5-…`, `M7-…` sheets — the pin-to-gate build sheet
  for each module, with its run exams
- `AUDIT-…` files — the net-audit record: every fault found by auditing
  the `.circ` files net by net (oscillations, coincident connections,
  display faults), and how each was settled
- `JP-8-Bit-*.circ` — the earliest adder builds the project grew from
- `telnet-bench.circ.bak-pre-avq` — the Telnet bench before its
  retiming fix

## Lessons that carried into the SAP-1

- Audit the file, not the screenshot — wire colors in an un-run
  circuit are power-on state, not evidence.
- A pin placed exactly on another component's port conducts with no
  wire at all; net audits have to check coordinates, not just wires.
- Every generated or hand-built module earns its place with an
  exhaustive exam battery, or it doesn't join the machine.
