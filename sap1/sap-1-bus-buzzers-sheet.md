# SAP-1 Bus Buzzers — first experiment sheet

**Status:** prepared 2026-12-04, after the first program ran. Tuning settled by John: **pentatonic blues, A**. The buzzers are a **listener only** — they hang off the bus and change nothing in the machine. No control lines move, no module changes.

**What you are building:** eight buzzers, one per bus bit, each tuned to a note of the A blues scale. Every byte the bus carries becomes a chord (the bits that are up are the notes that sound), and every beat is a new chord. The six-beat fetch-execute cycle is the meter — the control unit is the sequencer. A program that loops climbs or falls by the math it does.

## §0 — The component, verified

The **Buzzer** lives in the I/O library (Input/Output-Extra) of Logisim Evolution 5.0.0 — verified against the library reference shipped in the jar, not guessed. It sounds a continuous tone **while its Enable pin is 1**, and is silent otherwise. Audible range is 20 Hz to 20,000 Hz; a frequency outside that range makes no sound, and an unknown frequency falls back to 440 Hz.

Its pins:

- **Frequency** — a 14-bit *input pin*, not an attribute. You drive it with a Constant (width 14) set to the note's frequency in Hz. (The Frequency *attribute* only chooses the unit: Hz or dHz, tenths of a hertz.)
- **Enable** — 1 bit. Sound only while this is 1. This is where the bus bit goes.
- **Volume** — its width is set by the **Volume Bit Width** attribute. Drive it with a Constant.
- **Duty Cycle** — 8 bits, and it only matters for the square waveform (0–255, 128 is half). Ignore it for sine.

Its attributes: **Waveform** (sine, square, triangle, sawtooth, noise), **Channel** (both, left, right), **Frequency** (Hz or dHz), **Volume Bit Width**, Facing, Smooth Level, Smooth Window Width, Label.

Two facts that make the whole experiment work:

1. When the bus floats (no talker up, UUUU UUUU), every Enable is *not* 1, so every buzzer is silent. The machine's natural gaps between beats become **rests**.
2. A buzzer sounds for exactly as long as its bit stays up — which is one beat. So at a 1 Hz clock, each chord lasts one second.

## §1 — The tuning (A blues, bit 7 low, bit 0 high)

| Bit | Note | Hz (integer) | dHz (exact) |
|-----|------|-----|-----|
| 7 | A2 | 110 | 1100 |
| 6 | C3 | 131 | 1308 |
| 5 | D3 | 147 | 1468 |
| 4 | E♭3 — the blue note | 156 | 1556 |
| 3 | E3 | 165 | 1648 |
| 2 | G3 | 196 | 1960 |
| 1 | A3 | 220 | 2200 |
| 0 | C4 (middle C) | 262 | 2616 |

The Hz column rounds the true pitches to whole hertz (130.81 → 131, and so on). The rounding is under half a hertz per note — inaudible. If you want exact pitches, set the Frequency attribute to **dHz** and use the dHz column instead.

Bit 7 is the bass (it changes slowest), bit 0 is the sparkle (it flickers nearly every beat). The blue note, E♭, sits on bit 4, mid-traffic, where it passes through as spice. E♭ and E are only 9 Hz apart — when bits 4 and 3 are up together they beat against each other, a slow wobble. In the blues that is the sound of a bent note deciding where it lives.

## §2 — Build (in main, in free space near the bus lane)

1. **One Splitter on the bus lane.** Fanout 8. Its wide side takes the 8-bit bus; its eight 1-bit ends face the buzzers. The ends carry the bus bits in order (same splitter convention as the register boxes). Do not let the splitter feed anything back into the bus — it only taps it.
2. **Eight Buzzers in a row**, one per splitter end. Wire each splitter end to its buzzer's **Enable** pin.
3. **One Constant per buzzer, width 14**, set to that buzzer's Hz value from the table. Wire it to the buzzer's **Frequency** pin. Set each buzzer's Frequency attribute to **Hz** (or dHz with the exact column).
4. **Volume:** set the **Volume Bit Width** attribute to **8** on every buzzer. Place one Constant, width 8, set to **128** (half volume), and wire it to every buzzer's Volume pin. Eight notes at full volume will clip and annoy; half is the starting point — raise it later if it is too quiet. If you want a mix (bass louder than sparkle), give the low-bit buzzers their own Constants instead.
5. **Waveform:** **sine** for clean chords; **square** (Duty Cycle 128) for retro beep-boop. Channel: both.
6. **Nothing else changes.** No control line, no module, no clock wire moves. If a wire ever has to carry a signal *into* the bus from this corner, something has gone wrong — the buzzers listen only.

## §3 — Clock speed

Start at **1 Hz** — one beat per second, one chord per second, slow enough to hear every fetch and every execute step as its own moment. **2 Hz** is a walking pace. Around **4–8 Hz** the notes blur into an arpeggio. Past about 20 Hz they smear into texture, and at audio rates the repeating byte stops being a chord and becomes a timbre — the bus byte as a waveform recipe. That is the far end of this project, not the first listen.

## §4 — First listen: your LDA/ADD program, beat by beat

Run the program you already have, clock at 1 Hz, and listen for this. (Values are the bus byte each beat; "—" means the bus floats and everything is silent.)

**LDA 14** (RAM[0] = 0x1E): T1 0x00 — silence. T2 — silence. T3 0x1E, bits 1·2·3·4 — **A3 G3 E3 E♭3**, a crunchy cluster, the blue note ringing. T4 0x0E, bits 1·2·3 — A3 G3 E3. T5 0x20, bit 5 — **D3 alone**. T6 — silence.

**ADD 15** (RAM[1] = 0x2F): T1 0x01, bit 0 — **C4 alone**. T2 — silence. T3 0x2F, bits 0·1·2·3·5 — C4 A3 G3 E3 D3, a five-note wash. T4 — silence. T5 0x22, bits 1·5 — A3 D3. T6, the answer: 0x42 with the cells as you ran them, bits 1·6 — **A3 C3**; 0x2A with the corrected cells (14/16), bits 1·3·5 — **A3 E3 D3**.

**OUT** (RAM[2] = 0xE0): T1 0x02, bit 1 — A3. T3 0xE0, bits 5·6·7 — **D3 C3 A2**, a low growl. T4, the answer chord again, held while A drives the bus.

**HLT** (RAM[3] = 0xF0): T1 0x03, bits 0·1 — C4 A3. T3 0xF0, bits 4·5·6·7 — **E♭3 D3 C3 A2**, the lowest, darkest chord of the run. T4 the halt latch sets, the clock gate closes, and the machine ends on that chord and goes quiet. A proper ending.

## §5 — Exams (do these before you trust your ears)

1. **Poke test, one bit at a time.** Stop the clock. Drive the bus from the entry pins with entry_en up: bus = 0000 0001 should sound **only C4**; 0000 0010 only A3; work up the bits. If two buzzers sound swapped, their frequency Constants are swapped — swap the Constants, do not rewire the splitter.
2. **Silence test.** Entry_en down, clock stopped, no talker up: the bus floats and **nothing** sounds. If anything hums, an Enable is being driven by something other than its bus bit.
3. **The program run.** At 1 Hz, the last chord before the silence is the answer chord (A3 C3 as you ran it, A3 E3 D3 corrected). If the machine halts on a different chord, the program is not the one you think it is — check the RAM cells, hex again.

## §6 — Where this goes next

- **Programmed chords and progressions.** A byte *is* a chord, so a program that walks through RAM cells is a chord progression. STA a sequence of bytes into a run of cells, loop over them with a counter and jumps, and the machine plays a song it wrote for itself.
- **The sound of a computation.** A Collatz program: a loop that walks A through the 3n+1 steps and OUTs each value. Multiplication by repeated addition is a rising arpeggio by construction; a countdown loop walks down the scale to zero. Division sounds like falling down stairs.
- **Tempo as an instrument.** The clock rate is the tempo. The same program at 1 Hz is a ballad and at 8 Hz is a riff.

## §7 — What not to do

- Do not feed a buzzer's Enable from anything but its splitter end, and never let a buzzer output touch the bus. They are ears, not mouths.
- Do not set a frequency below 20 Hz or above 20,000 Hz — the buzzer goes silent and you will chase a wiring fault that does not exist.
- Do not leave Volume Bit Width at its default and then wonder why a Volume Constant of 128 sounds like nothing or everything. Set the width (8) and the value (128) together, as one step.
