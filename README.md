# 8-Bit Digital Logic

Two complete machines, designed and built from logic gates in
[Logisim Evolution](https://github.com/logisim-evolution/logisim-evolution) 5.0.0
by **John T. Page** — every register, adder, and control line derived from
flip-flops and gates, then verified with exhaustive simulator test batteries.

| Project | What it is | Status |
|---|---|---|
| [**SAP-1 computer**](sap1/) | A programmable 8-bit computer on a shared bus — registers, ALU, RAM, program counter, instruction register, hardwired control unit | ✅ Complete — first program ran December 4, 2026 |
| [**8-bit calculator**](calculator/) | A gate-level calculator (add, subtract, multiply, divide) with a hand-built control sequencer and BCD display path — the SAP-1's predecessor and training ground | ✅ Complete |

---

## The SAP-1 — [`sap1/`](sap1/)

A stored-program computer in the spirit of Ben Eater's SAP-1, but designed
from the flip-flop up rather than copied: the registers use a per-bit
*chooser* load mechanism, and the control unit is a one-hot ring counter
feeding a hardwired AND/OR decode matrix instead of a control EEPROM.

- **Architecture:** one shared 8-bit bus; A and B registers, ALU (add/subtract),
  16-byte RAM with memory address register, program counter, instruction
  register, output register, carry/zero flags.
- **Instruction set:** 11 instructions (NOP, LDA, ADD, SUB, STA, LDI, JMP, JC,
  JZ, OUT, HLT), each exactly six clock beats — three opcode-blind fetch beats,
  up to three execute beats.
- **Files:** `sap1/sap1.circ` is the finished machine. Open it in Logisim
  Evolution 5.0.0, poke a program into RAM (Logisim does not save RAM
  contents — and the contents editor speaks **hex**), pulse clear, and run
  the clock.
- **Blueprint:** [`sap1/blueprint.html`](sap1/blueprint.html) — a
  blueprint-style page explaining the whole machine.
- **The fun one:** `sap1/sap1-with-buzzers.circ` adds eight buzzers to the
  bus, tuned to an A blues scale, so the machine plays its own computation.
  A verified Collatz program written for it lives in
  [`sap1/docs/sap-1-collatz-program-sheet.md`](sap1/docs/sap-1-collatz-program-sheet.md).

Full writeup, build sheets, and verification record: [`sap1/README.md`](sap1/README.md).

## The calculator — [`calculator/`](calculator/)

The machine that came first: an 8-bit calculator built module by module —
ripple-carry adders grown into a multiplier (M3) and a shift-and-subtract
divider (M4), a result-select and flags unit (M5), a binary-to-BCD display
converter driving five 7-segment displays (M6), and a Gray-code control
sequencer (M7) that runs the whole panel hands-free. A Telnet front-end
experiment hangs off it as well.

Its canonical design spec — the blueprint every module was built and
checked against — is [`calculator/SPEC.md`](calculator/SPEC.md).

Full writeup: [`calculator/README.md`](calculator/README.md).

---

*Built to learn: every module was constructed by hand from pin-to-gate build
sheets, then audited net-by-net and proven against exhaustive test vectors
before it was allowed into the machine. Design and build sheets, audits, and
exam records are included in each project folder.*
