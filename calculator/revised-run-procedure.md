# Run Procedure — Revised (2026-11-29)

_Supersedes the 18-step action list from 2026-11-29 03:33. The change is the A-load: the throwaway run now completes BEFORE the accumulator loads, so the display shows the first number instead of its double. Source: Claude's disp_seq/DIV PDF, verified against the file by Rowan (Audit #51)._

## Why the order changed

LOAD_ACC takes the adder's output. In the old order the accumulator captured the first number mid-EXECUTE, the adder immediately recomputed first + first, and LOAD_RES saved the double at DONE (13 showed as 26). In this order the throwaway finishes with the accumulator still at 0, LOAD_RES saves the first number itself, and LOAD_ACC afterwards loads the same first number from the adder output still standing there. The value is right either way; the display is only right in this order.

## The procedure

1. Reset, then take CLEAR up and down.
2. Set Entry to the first number and OP to ADD. Keep SUBTRACT down.
3. Raise GO.
4. Take SYS_CLK up, then down.
5. Lower GO.
6. Take SYS_CLK up, then down (EXECUTE).
7. Tick until IDLE, then about 12 more so the display finishes.
8. Raise LOAD_ACC.
9. Take SYS_CLK up, then down.
10. Lower LOAD_ACC.
11. Set Entry to the second number and set OP. Raise SUBTRACT for SUB.
12. Raise GO.
13. Take SYS_CLK up, then down.
14. Lower GO.
15. Tick until IDLE.
16. Hands off, then tick about 12 more.

## Rules that do not change

- GO straddles exactly one full up-down cycle at the start of each run: up, tick, down.
- Steps 8–10 work because in IDLE the adder still shows accumulator (0) + Entry (the first number) — the value is standing there, waiting to be captured.
- MUL and DIV stay in EXECUTE about 8 cycles; ADD and SUB take about 1.
- CLEAR is clockless: it zeroes immediately, no tick needed.

## Standing note

Steps 7 and 16 assume the display sequencer's falling-edge fix is built — it is: one NOT gate after disp_seq's SYS_CLK pin, all five flip-flop clocks on the inverted clock (Fix 1 in the Claude PDF), verified live at 8 Hz auto-tick and in the file (Audits #52/#53). The display now completes hands-off.
