# The SAP-1 — a programmable 8-bit computer, built from flip-flops

A complete stored-program computer built in Logisim Evolution 5.0.0,
module by module, December 3–4, 2026. Architecturally it is a SAP-1 in
the Ben Eater tradition — shared bus, two registers, a small RAM, a
control unit conducting six beats per instruction — but no part of the
schematic is Eater's. Every module was designed from the flip-flop up,
built by hand from pin-to-gate build sheets, and proven against
exhaustive simulator batteries before it joined the machine.

**Status: complete.** The first program ran live on December 4, 2026
with no errors, and the machine has since grown a buzzer orchestra that
plays its own computations (see below).

## Run it

1. Open `sap1.circ` in Logisim Evolution 5.0.0.
2. Poke a program into the RAM chip's contents. Logisim does **not**
   save RAM contents in the `.circ` file, and the contents editor
   speaks **hex** — every value below is already hex.
3. Pulse `clear`, then run the clock (1 Hz is a good listening speed).

First program — add two numbers and show the answer:

| Cell | Hex | Meaning |
|---|---|---|
| 0 | `1E` | LDA 14 |
| 1 | `2F` | ADD 15 |
| 2 | `E0` | OUT |
| 3 | `F0` | HLT |
| 14 | `14` | 20 (decimal) |
| 15 | `16` | 22 (decimal) |

The output register ends at 42 and the machine halts itself after
22 beats. (Enter the data as decimal instead and you get 0x20 + 0x22 =
66 — the machine's first "bug," which turned out to be the typist.
The machine was right.)

## Architecture

One shared 8-bit bus. Exactly one module may drive it at a time; every
register follows the same box convention — an 8-bit bus input, a
tri-state bus output, and an always-on VAL output for side feeds.

| Module | What it does |
|---|---|
| `reg_a`, `reg_b` | The two working registers (A is the accumulator) |
| `alu` | A + B or A − B (XOR flip bank on B, carry-in = SUB), carry out |
| `mar` + RAM | 4-bit memory address register feeding a 16×8 RAM |
| `pc` | Program counter — counts, or loads a jump target from the bus |
| `ir` | Instruction register — opcode (high nibble) to the control unit, operand (low nibble) to the bus |
| `flags` | Carry and zero, captured from the ALU result on the bus |
| `out` | Output register — displays what the OUT instruction copies from A |
| `control_unit` | The conductor (below) |

### Design decisions worth noting

- **Chooser registers.** A register cell's next value is
  `D = (LOAD · bus bit) OR (NOT LOAD · own output)` — a per-bit
  multiplexer in front of a clean clock, instead of a gated clock.
  The same recipe builds the PC (with an XOR-carry count chain added)
  and the IR.
- **One-hot ring control unit.** Six flip-flops, one per beat, feeding
  a hardwired OR-of-AND decode matrix — no control EEPROM. Fetch is
  opcode-blind: T1 `pc_en, load_mar` · T2 `pc_count` · T3
  `ram_en, load_ir`. Execute happens on T4–T6.
- **Sticky halt.** HLT sets a latch that closes the clock gate, so the
  machine stops with the clock held still, immune to the transient
  opcodes that appear while the IR is being loaded.
- **Flags read the bus.** Zero is the NOR of the byte on the bus at
  capture time — at that edge, A's VAL output still holds the
  pre-add value, so the flags box listens to the bus itself.
- **RAM clear is disabled** (clearpin off). A clear pulse would erase
  the program along with everything else; with the pin gone, reset
  restarts the machine and the program survives.

### Instruction set

| Opcode | Mnemonic | Meaning |
|---|---|---|
| 0000 | NOP | — |
| 0001 | LDA | A ← RAM[operand] |
| 0010 | ADD | A ← A + RAM[operand], capture flags |
| 0011 | SUB | A ← A − RAM[operand], capture flags |
| 0100 | STA | RAM[operand] ← A |
| 0101 | LDI | A ← operand |
| 0110 | JMP | PC ← operand |
| 0111 | JC | PC ← operand if carry set |
| 1000 | JZ | PC ← operand if zero set |
| 1001–1101 | — | unassigned, act as NOP |
| 1110 | OUT | out ← A |
| 1111 | HLT | halt |

## Verification

Nothing joined the machine unproven. Highlights:

- Control unit: **216/216** — every opcode pattern, JC/JZ with flags up
  and down, all six beats, all sixteen control lines checked per step.
- Flags box: **15/15**. MAR: **24/24**. PC: **73/73** (after a real bug —
  each carry-maker wired to its own output — was caught and fixed).
- Full machine, real programs: LDA/ADD/OUT/HLT → 42, self-halted ·
  LDI/STA readback → 7 · jumps taken and not taken · restart after HLT ·
  a multiply-by-loop program → 12. Zero bus errors in every scan.

## The buzzer orchestra

`sap1-with-buzzers.circ` is the same machine with eight buzzers hanging
off the bus — listeners only, wired through a splitter in the space
below the machine. One buzzer per bus bit, tuned to the A blues scale:

| Bit | 7 | 6 | 5 | 4 | 3 | 2 | 1 | 0 |
|---|---|---|---|---|---|---|---|---|
| Note | A2 | C3 | D3 | E♭3 | E3 | G3 | A3 | C4 |
| Hz | 110 | 131 | 147 | 156 | 165 | 196 | 220 | 262 |

Every byte on the bus is a chord; every beat is a new chord. With an
empty RAM the program counter's fetch traffic plays a rising count
riff. `docs/sap-1-collatz-program-sheet.md` holds a verified Collatz
program (seed 5: 5, 16, 8, 4, 2, 1) written to be heard — it fits all
16 RAM cells with none to spare, using a self-modifying pointer.

## Files

- `sap1.circ` — the finished machine
- `sap1-with-buzzers.circ` — the machine plus the buzzer panel
- `sap-1-bus-buzzers-sheet.md` — the buzzer build sheet and listening guide
- `blueprint.html` — the machine explained as a blueprint page
- `docs/` — the roadmap and every build sheet (steps 1–6), the register
  audit, and `sap-1-ttl-version-map.md`: the plan for the next version,
  rebuilt from Eater's 74LS TTL chips as a bridge to the physical
  breadboard build.
