# SAP-1 Roadmap — the road from the calculator to a real computer

**Status:** map only, not a build sheet. Decided 2026-12-01: auto_seq graduates
the calculator first; SAP-1 starts after, as a fresh successor circuit in its
own file. The calculator stays finished on its shelf — this is the next
mountain, not a remodel. auto_seq graduated 2026-12-03 (built by John, 56/56,
live-verified), and the step-one build sheet is delivered:
`sap-1-step1-bus-sheet.md`, verified 31/31 in real Logisim v5.0.0.
Step two (ALU) sheet delivered 2026-12-03 and COMPLETE — all six exams passed
live in John's file 2026-12-04. Step three (RAM + MAR) sheet delivered
2026-12-04: `sap-1-step3-ram-mar-sheet.md`, verified 86/86 in scratch
(RAM 23/23, MAR 24/24, system rig 39/39) — and COMPLETE 2026-12-04: MAR
verified 24/24 against John's own circuit, RAM hookup net-audited clean, and
all step-three exams passed live in John's run. Step four (program counter)
sheet delivered 2026-12-04: `sap-1-step4-pc-sheet.md`, verified 128/128 in
scratch against John's own ff_d and MAR, with the bus floating clean on every
silent row — and COMPLETE 2026-12-04: John's build passed a 73/73 battery
against his own circuit (after one carry-chain fix), and all in-main exams
passed in his run, fetch and jump rehearsals included. Step five (instruction
register) sheet delivered 2026-12-04: `sap-1-step5-ir-sheet.md`, verified in
scratch (standalone 30/30, probe-net check 11/11, system rig 22/22 on John's
real MAR + RAM), with the bus floating clean on every silent row — and
COMPLETE 2026-12-04: John's build passed all five exams in his run, operand
rehearsal included. Step six (control unit) sheet delivered 2026-12-04:
`sap-1-step6-control-sheet.md`, verified in a full-machine rig assembled from
John's own modules — control-unit battery 216/216, flags battery 15/15, and
the exam programs run end to end (LDA/ADD/OUT/HLT halts itself with OUT = 42;
restart after HLT passes; zero bus contention anywhere). Building it is
John's move; when it lands in main, the SAP-1 runs programs on its own.

A visual version of this map lives next to this file: `sap-1-roadmap.png`.

## What SAP-1 is

Ben Eater's Simple-As-Possible computer: an 8-bit stored-program machine.
Programs live in RAM as bytes; the control unit fetches an instruction, decodes
it, and runs it in six microsteps (T1–T6). Every value travels over one shared
8-bit road, the W bus — only one module talks at a time, the rest stay silent.

## The modules and their control signals

| Module | Job | Signals |
|---|---|---|
| PC | program counter — which instruction is next | Cp (count), Ep (enable onto bus) |
| MAR | memory address register — holds the address RAM reads/writes | Lm (load) |
| RAM 16×8 | 16 bytes of program + data | CE (chip enable) |
| IR | instruction register — holds the fetched instruction | Li (load), Ei (enable operand onto bus) |
| A | accumulator | La (load), Ea (enable onto bus) |
| ALU | add/sub — your fa8b, fitted to the bus | Su (subtract), Eu (enable onto bus) |
| B | second operand register | Lb (load) |
| OUT | output register — feeds the display | Lo (load) |
| Control unit | T1–T6 ring + control matrix — the conductor | every signal above |

## Build order

1. **Bus + A + B registers** — tri-state enables; the A→B exam.
2. **ALU** — fa8b add/sub onto the bus; Su / Eu.
3. **RAM + MAR** — 16 bytes, address register; CE / Lm.
4. **Program counter** — counts, jumps; Cp / Ep.
5. **Instruction register** — fetch, decode; Li / Ei.
6. **Control unit** — T1–T6 ring + matrix; the conductor, again.

## Step one — bus + A + B

Build the road with its first two passengers, not as empty plumbing. The one
new part this build needs: a **tri-state output enable** on every register
output. Your d_ff_nand registers drive their outputs all the time, so they
cannot share a line as they are — each needs a bank of controlled buffers
(Logisim's Controlled Buffer) between its stored bits and the bus, opened by
one enable line (Ea for A, and so on). When the enable is off, the register is
electrically silent on the bus.

**Day-one exam:** A holds a number → drive it onto the bus → latch it into B,
while every other output stays silent. One talker, one listener. That tiny
test is the whole architecture.

## What carries over, what is new, what stays behind

- **Carries over:** fa8b add/sub → the ALU; d_ff_nand registers; ring
  sequencers (M7, disp_seq, auto_seq) → the T1–T6 ring; display converter →
  the OUT display.
- **New:** tri-state output enables; RAM 16×8 + MAR; instruction register;
  control matrix / decode.
- **Stays behind:** multiplier (M3) and divider (M4) — SAP-1's ALU is add/sub
  only; they would be later extensions. auto_seq and the Telnet front end
  belong to the calculator.

## Instruction set (classic SAP-1, for orientation)

LDA (load A from RAM), ADD, SUB, STA (store A), LDI (load immediate), JMP,
JC (jump if carry), JZ (jump if zero), OUT, HLT. Ten instructions, each a
six-step fetch-execute dance on the ring.
