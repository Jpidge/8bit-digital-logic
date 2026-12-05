# SAP-1, the TTL version — module → chip map

**Status:** prepared 2026-12-04 evening, after you said you might rebuild the machine with the chips Eater used. This is the map, not the build — which chips replace which of your boxes, what Logisim's TTL library actually has, and the one mindset shift that matters.

All chip names below were checked against the TTL library shipped in your Logisim Evolution 5.0.0 jar. Every chip in Eater's build is there **except the RAM**.

## The map

| Your module | Eater's chip | In Logisim's TTL library? | What changes |
|---|---|---|---|
| A, B, MAR, IR, `out` registers (your reg_a recipe) | **74LS173** — 4-bit D register, tri-state outputs | Yes — `Ttl74173` | One 173 holds 4 bits, so each 8-bit register is two chips. The 173 has the same shape as your box: load (clock enable), clear, and a tri-state output enable — but the enables are **active-low** (see below). |
| ALU adder | **74LS283** — 4-bit adder, two of them chained | Yes — `Ttl74283` | Replaces your whole FullAdder chain. The XOR flip bank on B is **74LS86** (`Ttl7486`), exactly the same move, one chip instead of eight gates. |
| Program counter | **74LS161** — 4-bit synchronous counter | Yes — `Ttl74161` | One 161 holds 4 bits, so two chips. It has parallel load built in, which is how the jump works — no chooser to build, the chip *is* the chooser. |
| Bus driver | **74LS245** — octal bus transceiver | Yes — `Ttl74245` | This is the bidirectional pin you discovered tonight, in chip form: one set of pins, direction set by the DIR pin, output enable by /OE. One '245 per 8-bit talker. |
| Control decode | **74LS138** — 3-to-8 decoder | Yes — `Ttl74138` | Eater decodes the opcode with 138s instead of your one-hot ring + AND/OR matrix. Same idea, different shape: three opcode bits in, one of eight lines out. |
| Control store | **28C16 EEPROM** ×3 (microcode) | **No** — use Logisim's **ROM** (Memory library) | The 28C16 is a memory chip with address pins in and data pins out, exactly what a ROM is. One ROM, 11-bit address (4 opcode bits + step bits + flags), 16 control lines out, replaces the whole ring and decode matrix. |
| RAM | **74LS189** — 64×1 RAM, separate in/out, inverted outputs | **No 74LS189 in the library** | This is the one gap. Two honest stand-ins: keep the Memory-library RAM you already have (it works, it's just not a chip), or build RAM from **74LS670** register files (`Ttl74670` is in the library) the way some builders do. The 189's separate in/out pins are also the answer to your question tonight about why your RAM has separate DIN and DOUT lines — that chip really does have two doors. |
| Glue gates | 74LS00 / 74LS04 / 74LS08 / 74LS32 | Yes — all of them | Same gates you already know, now in 14-pin packages with four to six gates each. |

## The one mindset shift

**Almost every enable on these chips is active-low.** On your machine, a control line at 1 means "go" — load_mar up means load the MAR. On the TTL chips, the line has to go to 0 to mean "go": the 173's output enable is /G, the 245's is /OE, the 138's outputs are low when selected. Eater's whole machine is drawn upside-down from yours in that sense, and the 555 clock module inverts too.

Practical consequence for the rebuild: your control sheet's line names stay the same, but each one gets a NOT gate (74LS04) between the control logic and the chip, or the ROM is programmed with the bits inverted. That's the whole translation, and it's the main thing the build teaches.

## Suggested order

1. **Registers first** — one 173 pair as the new reg_a, proven with the same transfer exam (A to bus to B). The 173's tri-state output is the bus discipline you already know.
2. **Counter (PC)** — the 161's built-in load replaces your chooser; the counting exam is the same.
3. **ALU** — 283s + 86, same exams as step 2 (overflow, borrow).
4. **Control last** — the ROM replaces the ring. Program it with the same T1–T6 table from the step-6 sheet.

The TTL build is also the rehearsal for Tuesday: the chips you wire here are the chips you'll plug into the breadboard, same pinouts, same active-low habits. When the kit lands, the only new skill is the meter.
