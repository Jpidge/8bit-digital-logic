# Audit #18 — control_unit integration on main (2026-11-27)

File: `calculator_circruit-c1c635e1.circ`, circuit `main`.
Verdict: **14 of 16 ports landed exactly right; two float.**

Landed correctly: SYS_CLK (the clock bus), CLEAR, OP1, OP0
(both also reach result_register, as before), ERR (rebuilt on
main as a two-AND cascade: is_div = OP1·OP0, second AND with
the 8-input NOR's output — same OP1·OP0·NOR(E) as Audit #11),
MUL_DONE (multiplier.DONE), DIV_DONE (divider.DONE), CTR_CLR
(all three consumers: multiplier, divider, display converter),
LOAD_ENTRY, LOAD_MUL, LOAD_DIV, RUN_MUL, RUN_DIV, LOAD_RES.

Floating:
1. **GO — connected to nothing.** No GO pin exists on main.
   The conductor can never leave IDLE. Fix: a GO hand pin on
   main wired to the GO port (poke for one tick to start).
2. **DISPLAY_RUN — connected to nothing.** The display
   converter still runs off the RUN_CONV hand pin. Fix: land
   DISPLAY_RUN on the converter's RUN_CONV net — either
   replacing the hand pin, or OR the two together if manual
   display peeking (LOAD_CONV + RUN_CONV by hand) is to stay
   available; two drivers straight onto one net would fight.

LOAD_ACC remains a hand pin — the conductor's eight lines
never claimed it; chaining semantics are a SPEC-pass question,
not a wiring fault.
