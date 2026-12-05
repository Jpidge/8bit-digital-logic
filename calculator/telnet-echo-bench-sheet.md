# Telnet Echo Bench — Phase 1 Sheet

_Phase 1 of the Telnet front-end (telnet-front-end-sheet.md). Prove the Telnet component's handshake on a bench before anything touches main._

## The bench

New bench circuit in the same project file (the I/O library is already loaded, so the Telnet component is in the palette). Nothing on main. All wires are 8-bit unless marked 1-bit.

Parts:
- 1 × **Telnet** (Input/Output library). Click it, set its port in the attributes panel to **8023**.
- 1 × **Clock** (Wiring library), 1 Hz — slow enough to watch. This drives the Telnet's CLK and the register's clock.
- 1 × **Register** (Memory library), 8 bits. Its enable comes from AVAIL, its clear from a hand Button.
- 2 × **Button** (Input/Output library): one labeled POP, one labeled SEND.
- 1 × **LED** on AVAIL. 1 × **Hex Display** (Input/Output library) on the register's Q — the byte you're holding, in hex.

## Wiring

- Telnet CLK ← the Clock. Register clk ← the Clock.
- Telnet OUT → Register D.
- Telnet AVAIL → Register enable, and to the AVAIL LED.
- POP button → Telnet RD.
- Register Q → Telnet IN, and to the Hex Display.
- SEND button → Telnet WR.
- CLEAR button → Register clr.

No other connections. The Telnet component's data moves only on clock edges, and only when its enable (RD or WR) is up — that is the whole handshake, and this bench makes each step a thing you press.

## How a character travels

1. In a normal command window (not admin), run: `telnet localhost 8023` — or PuTTY in raw mode to localhost port 8023.
2. Type one character. The Telnet component receives it; AVAIL lights.
3. On the next clock tick the register captures the byte on OUT. The Hex Display shows it: `A` is 0x41, `7` is 0x37.
4. Press POP once. The byte leaves the Telnet's buffer; AVAIL falls. The register keeps holding the byte.
5. Press SEND once. On the next clock edge the byte goes back out, and the character appears in your client.
6. Type another character and repeat.

## Exam (pass/fail)

- Type `A` → Hex Display shows 41, SEND → `A` appears in the client. PASS.
- Type `7` → Hex Display shows 37, SEND → `7` appears. PASS.
- Close the client, reconnect, type again → it answers. PASS. (One connection at a time; a second client waits.)

## Notes

- The simulation must be running with ticks enabled, or the server never answers.
- Windows' built-in telnet client sends a whole line when you press Enter; that is fine here — the byte arrives, AVAIL lights, the bench handles it the same. PuTTY in raw mode sends per keystroke if you want the live feel.
- If a character never echoes: check the sim is ticking, the port matches (8023 on both ends), and no other program is holding the port.
- When this bench passes, Phase 2 is the digit accumulator (telnet-front-end-sheet.md). The bench stays as the Telnet component's test rig.
