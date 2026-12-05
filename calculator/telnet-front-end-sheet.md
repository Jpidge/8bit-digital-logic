# Telnet Front-End — Design Sheet

_Specced 2026-11-29 ~04:47 CT, at John's "lets do that!" The goal: type `13*11=` into a telnet client, the calculator answers `143`._

## The door

- Component: **Telnet**, in the Input/Output library (already loaded in this project — it sits in the palette now). Verified present in the Logisim Evolution build (Telnet + TelnetServer in the std/io library).
- It opens a TCP server on a port you set in its attributes. Any telnet client that can reach the machine can connect while the simulation is running.
- Ports:
  - `OUT` — 8 bits: the byte most recently received.
  - `AVAIL` — 1 when a received byte is waiting.
  - `RD` + `CLK` — pulse RD on a clock edge to pop the waiting byte.
  - `IN` — 8 bits: a byte for the circuit to send.
  - `WR` + `CLK` — pulse WR on a clock edge to send the byte on IN.
- One connection at a time; effectively one Telnet component per project. Home LAN only — do not port-forward it.

## Protocol v1 (kept tiny)

- **Digits `0`–`9`**: accumulate into a telnet entry register: entry ← entry × 10 + digit.
  The ×10 is one combinational block: (x<<3) + (x<<1) through the adder pattern, then + digit. Overflow past 255 wraps — accepted for v1.
- **First operator key `+ - * /`**: the front-end performs the A-load by itself — the throwaway-ADD dance from the run procedure (OP = ADD, GO pulse straddling one tick, LOAD_ACC across one EXECUTE rising edge) — records the chosen OP, clears the telnet entry for number B.
- **`=` key**: pulses GO with the recorded OP, waits for the run's DONE and the display sequence to finish.
- **The reply**: the result's BCD digits already exist (bin2dec makes hundreds, tens, ones). Send each digit + 0x30 as ASCII: hundreds only if nonzero, tens only if a higher digit was sent, ones always. Then CR, LF.
- **`c` key**: pulses CLEAR. Cheap, include it.
- **Divide by zero**: if ERR is up at reply time, send `Err` instead of digits.
- Remainder on division: v2, not now.

## Phases

- **Phase 0 — prerequisite (~10 min, already owed)**: extend disp_seq's CONV_DONE wire the last 10px onto the hold AND's negated input, re-run, prove hands-off 143. The front-end trusts DONE and display timing; build it on proven ground.
- **Phase 1 — bench the Telnet component alone** (new bench circuit, nothing on main): Telnet OUT into a register, register back to IN, RD/WR pulsed by hand with AVAIL on an LED. Success = type a character in the client, see it echo back. This teaches the handshake with zero risk.
  - Client note: Windows' built-in telnet client sends a line at a time. PuTTY in raw mode, or a phone telnet app, sends per keystroke — use one of those.
- **Phase 2 — digit accumulator bench**: Telnet bytes in, a comparator bank spots 0x30–0x39, the ×10+digit block, an 8-bit register, hex displays. Success = type `143`, watch 143 accumulate.
- **Phase 3 — the front-end sequencer**: a third little conductor, same species as M7 and disp_seq. States: IDLE, A-LOAD, WAIT-B, RUN, REPLY. It drives GO, LOAD_ACC, and the OP select from the recorded key — which also retires the SUBTRACT hand pin for telnet runs, and absorbs the planned GO-automation latch (this is that latch, grown up).
- **Phase 4 — integration on main + exam battery over telnet**: `13*11=` → `143`; `42-17=` → `25`; `45/6=` → `7`; `5/0=` → `Err`.

## Main hookup map (added 2026-11-29 ~06:28 CT, after the exam battery passed)

The front-end is one subcircuit, `telnet_front`, placed on main. It follows the disp_seq doorstep pattern: OR gates where a pulse is shared, muxes where data is shared. The hand controls keep working whenever a telnet session isn't active.

**Inside telnet_front:** the Telnet component (port 8000), the byte receiver, the digit accumulator (NUM), the byte classifier, the OP latch, the front-end sequencer, the reply serializer.

**Drives (telnet_front → main):**
- **Entry** — NUM's 8 outputs feed an 8-wide 2:1 mux bank into the entry path (the display-selector pattern). Select = front-end ACTIVE. During a session E = NUM the whole time: A accumulates, the throwaway run consumes it, NUM clears, B accumulates.
- **GO** — doorstep OR: hand GO pin OR front.GO.
- **LOAD_ACC** — doorstep OR at the accumulator's load: hand pin OR front.LOAD_ACC (pulsed once, in IDLE, after the throwaway run — the revised run order).
- **OP0/OP1** — 2-wide mux: hand pins normally, the OP latch during a session. The A-load phase forces ADD (00) regardless of the latch.
- **SUBTRACT** — doorstep OR: hand pin OR (¬OP1·OP0 of the latched OP), so telnet SUB runs set the adder's C0in themselves.
- **CLEAR** — doorstep OR for the `c` key.

**Reads (main → telnet_front):**
- Control DONE (tunnel "DONE 10"), control IDLE, CONV_DONE tunnel, ERR net — the sequencer's wait conditions.
- The reply digits: tap the BCD hundreds/tens/ones lines that already feed the displays. The serializer adds 0x30 to each and WRs them out in order, skipping leading zeros, then CR LF. If ERR is up, it sends `Err` instead.

**Clocking:** every flip-flop inside telnet_front clocks on the FALLING edge (a NOT on SYS_CLK at the door — the machine's law, learned three times). The Telnet component's own CLK port takes SYS_CLK directly; RD is held high while AVAIL is high and the front-end is ready, so a byte pops per clock cycle and the front-end latches it on the falling edge.

**Session flow (the sequencer's states):** IDLE → digits accumulate A → operator key: latch OP, run the throwaway (GO with ADD forced), wait IDLE, pulse LOAD_ACC one tick, clear NUM → digits accumulate B → `=`: drive OP from the latch, pulse GO, wait DONE plus the display sequence (~12 ticks) → REPLY: serialize the digits, back to IDLE.

## Standing rules that apply

- Bench first, main last — every phase proves itself on a bench before it touches main.
- Build-it-to-learn-it: Rowan specs and audits; John builds.
- The value exams (SUB, DIV, divide-by-zero, back-to-back) still come first in the queue — the front-end drives GO itself, so the machine it drives gets proven by hand before it's driven by wire.
