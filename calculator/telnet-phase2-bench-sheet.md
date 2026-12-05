# Telnet Front-End — Phase 2 Bench Sheet

_Prepared 2026-11-29 ~06:35 CT, after the exam battery passed and Phase 1 proved the handshake. Corrected 2026-11-29 ~07:35 CT to describe the bench as built and delivered in `telnet-bench.circ` (Audit #54) — the first draft below the line described a hand-button bench; the bench that exists is automatic. Phase 1 taught the Telnet component to talk; this phase teaches the bench to count._

## What it proves

Type `143` in PuTTY and watch the bench's own register accumulate 1, then 14, then 143 — the digit accumulator that will become the front-end's entry. Success is three numbers on the LEDs: **1, 14, 143** (binary 00000001, 00001110, 10001111, bit 0 at the top).

## Bench circuit

`telnet-bench.circ`. Two circuits: `main` (the bench: a Clock, a CLEAR pin, one `telnet_front` instance, eight LEDs on NUM0–NUM7) and `telnet_front` (the front-end, with your adder, fulladder_1bit, and d_ff_nand copied in verbatim). Port 8000.

**New words, defined once:**
- **NUM** — the telnet entry register, 8 bits, built from eight d_ff_nand cells. This is the number being typed.
- **IS_DIGIT** — the classifier's yes or no: 1 when the byte on OUT is an ASCII digit, 0 otherwise.
- **DVAL** — the digit's value, 0 to 9. The byte `0x31` (the character `1`) becomes the number 1.
- **SEEN** — one d_ff_nand that remembers a byte is waiting: D = AVAIL, clocked on the falling edge. Its Q drives RD and WR, so one byte pops per clock cycle.
- **LOAD** — SEEN.Q AND IS_DIGIT. Up means "the next falling edge loads NUM", down means "hold".
- **NCLK** — SYS_CLK through one NOT gate at telnet_front's door. Every flip-flop inside clocks on the falling edge; the Telnet component's own CLK takes SYS_CLK directly.
- **GCLK** — the NUM register's clock: NCLK AND LOAD (the valve pattern, same as the converter's). A digit loads on the falling edge of its own cycle; anything else holds.

## Parts

- Telnet component, port 8000
- 1 Clock (the bench clock — run it at 64 Hz, because typing is faster than the calculator's 8 Hz), 1 hand Pin (CLEAR)
- 2 Subtractors (Arithmetic library, width 8), 1 Splitter (fanout 8, incoming 8, bit0–bit7 set — without the bit attrs every end reads U)
- 2 fa8b (your 8-bit adder), 1 NOT gate (NCLK), 3 AND gates (IS_DIGIT, LOAD, GCLK)
- 9 d_ff_nand (SEEN plus NUM's eight cells)
- 8 LEDs (NUM0–NUM7, bit 0 at the top)
- Constants: 0x30, 0x3A, Ground (0), Constant 1 (for the nine pre pins)

## How it works, left to right

### 1. The receiver (top-left)

- SYS_CLK goes to the Telnet CLK port and, through the NOT gate, becomes NCLK.
- AVAIL goes to SEEN.D. SEEN.Q goes to RD, to WR, and to the LOAD AND. A byte arrives, AVAIL rises, SEEN samples it on the next falling edge, RD pops it on the next rising edge, and SEEN holds the byte on OUT until the next pop — one byte per full clock cycle, no loss even if several are buffered, because AVAIL staying high keeps SEEN high and the pops continue one per cycle.
- The echo: in the bench, OUT is wired back to IN, so every typed byte echoes in PuTTY. That wire comes off in Phase 3, when IN becomes the reply serializer's output.

### 2. The classifier (middle)

- **Sub1:** A = OUT, B = Constant 0x30. Its DIFF is the byte minus 0x30 — the digit's value, 0 to 9 when the byte is a digit. Its BOUT is 1 when the byte is below 0x30.
- **Sub2:** A = OUT, B = Constant 0x3A. Its BOUT is 1 when the byte is at most 0x39. Its DIFF is unused.
- **IS_DIGIT** = (NOT Sub1.BOUT) AND Sub2.BOUT. 1 only for bytes 0x30 through 0x39.
- **DVAL** is Sub1's DIFF through the Splitter, bits 0–3 only. Bits 4–7 are 0 for a digit, and LOAD is off for anything else, so they are left bare.

### 3. The times-ten block (bottom)

Two fa8b instances. Both C0in pins to Ground, both C8out pins left bare.

- **SHIFT3** is wiring, not a part: NUM shifted left 3. NUM0 goes to bit 3, NUM1 to bit 4, NUM2 to bit 5, NUM3 to bit 6, NUM4 to bit 7, bits 0, 1, 2 to Ground. NUM5, NUM6, NUM7 fall off the top — that is the wrap, and it is correct for v1.
- **SHIFT1** is wiring: NUM shifted left 1. NUM0 goes to bit 1, NUM1 to bit 2, NUM2 to bit 3, NUM3 to bit 4, NUM4 to bit 5, NUM5 to bit 6, NUM6 to bit 7, bit 0 to Ground. NUM7 falls off.
- **First fa8b (x10):** A = SHIFT3, B = SHIFT1. Output is 10 times NUM, mod 256.
- **Second fa8b (+dv):** A = x10's output, B = DVAL (bits 4–7 on Ground). Output is 10 times NUM plus the digit, mod 256. This is the new NUM value.

### 4. NUM, the register (right)

- Eight d_ff_nand cells. Cell n holds NUMn. Every cell's **pre** goes to a bare Constant 1 (parked, as always). Every cell's **clr** goes to CLEAR. Every cell's **clk** goes to GCLK. Every cell's **D** takes its bit of the +dv output, straight, no mux — the gated clock is the load control, so there is nothing to select between.
- Q goes to the NUM output pin and to an LED, and back by tunnel into the shift wiring.

## Run procedure

1. Open the file, run, **auto-tick 64 Hz**. Poke **CLEAR** once. LEDs read 00000000.
2. In PuTTY (Raw, localhost, port 8000), type `1`. The digit echoes, and the LEDs read 00000001.
3. Type `4`. The LEDs read 00001110 (14).
4. Type `3`. The LEDs read 10001111 (143).

## Exams

- **Wrap:** clear, type `1435`. NUM is 155 (0x9B), because 1435 mod 256 is 155. Accepted for v1 — the front-end will never be asked to type a number bigger than 255.
- **Refusal:** clear, type `143`, then type `a`. It echoes (the bench echoes everything), but the LEDs stay at 10001111. The classifier refused a non-digit, and the gated clock held.
- **Leading zeros:** clear, type `007`. NUM is 7. Harmless, and the reply serializer will skip the zeros later.
- **Fast typing:** type `12345678` quickly. Every byte pops one per cycle at 64 Hz; NUM ends at the last three digits' worth of accumulation, mod 256 — no byte is lost, because AVAIL staying high keeps the pops coming.

## Why automatic, not buttons

The first draft of this sheet had hand buttons for POP and TICK. The bench as built does it the way the real front-end will: SEEN pops a byte per cycle on its own, and the gated falling-edge clock loads NUM on its own. There is no race to dodge, because the byte sits stable on OUT while SEEN.Q is high, and the load edge is the falling edge of the same cycle. The falling-edge law applies to every flip-flop in here, and this bench has no exception to it. That is the point of the bench: the receiver and the loader you prove here are the ones Phase 3 keeps, unchanged.

## What Phase 3 takes from this bench

The receiver, the classifier, the times-ten block, and NUM, unchanged. What changes: the echo wire and WR = SEEN.Q come off, IN and WR go to the reply serializer; a key classifier (six Comparators, `+ - * / = c`) and an OP latch join the classifier; BUSY and a ten-stage ring drive GO, LOAD_ACC, and the reply; the NUM cells' clr gains an OR for the sequencer's NUM-clear pulse. See `telnet-phase3-sheet.md`.
