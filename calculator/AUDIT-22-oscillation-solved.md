# Audit #22 — oscillation solved to the part level (2026-11-28)

Solved on the bench by John; Rowan confirmed and recorded.

## The exoneration: the display selector is innocent

- John opened the display selector, poked its own clear,
  and the DS7/DS6 reds went green: stale state in its
  flip-flops, not a wiring fault. The selector's eight cells
  audit identical and clean.
- The freeze test (entry pins at 0, so the capture at tick 2
  changes nothing) still oscillated on the second tick, with
  no red inside the selector. DS is out.

## The conviction: a d_ff inside counter4b

Logisim's oscillation highlighting chains: display
converter → counter4b → one d_ff inside the counter.
That flip-flop sits in an illegal state, from the pin
badges: Q = 0 while Qn = E. Complements that don't
complement — the latch is poisoned.

Structural observation from John's screenshot of the d_ff
internals: the clear line (POR and ff_clr through an OR
and a NOT) reaches gates H, C, and K, but NEVER B. The
master latch's B arm has no clear input, so the part
clears unevenly and can wake from a held clear with one
arm unknown.

## The story

Under the conductor, CTR_CLR holds the converter's counter
in clear through the whole LOAD cycle, then releases it on
the tick into EXECUTE. Manual use never held it across a
tick. One E arm wakes up, the count goes E, DONE goes E,
¬DONE goes E, the valve feeds E back as the counter's
enable, and the loop feeds itself. The "DONE loop"
neighborhood was the right instinct; the seed was the
uneven clear.

## Fix options (John's call)

1. Give B the clear line too (a third input on that NAND).
   d_ff lives only inside counter4b, so the fix touches
   nothing else.
2. Stop holding the counter in clear across ticks.
3. Rebuild counter4b on d_ff_nand.
