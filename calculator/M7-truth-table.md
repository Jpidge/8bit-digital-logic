# M7 — the truth table (companion to the control unit sheet)

The whole conductor is this one table. Each state asks **one**
question; the answer picks the next state. Everything else is
gates spelling out these rows.

## The state table

| Now (S1 S0) | State   | Question | If no → | If yes → |
|-------------|---------|----------|---------|----------|
| 0 0         | IDLE    | GO?      | 00 IDLE (stay) | 01 LOAD |
| 0 1         | LOAD    | — (always) | —     | 10 EXECUTE |
| 1 0         | EXECUTE | FIN?     | 10 EXECUTE (stay) | 11 DONE |
| 1 1         | DONE    | — (always) | —     | 00 IDLE |

## FIN — five lines squeezed into one bit

FIN means "the picked work is finished." It is built by its own
little AND-OR field from OP0, OP1, ERR, MUL_DONE, DIV_DONE:

| OP1 OP0 | Op  | FIN is…          |
|---------|-----|------------------|
| 0 0     | ADD | always 1 (the adder just *is* done) |
| 0 1     | SUB | always 1         |
| 1 0     | MUL | MUL_DONE         |
| 1 1     | DIV | ERR **or** DIV_DONE |

FIN = ¬OP1 + OP1·¬OP0·MUL_DONE + OP1·OP0·(ERR + DIV_DONE)

## The same table as next-state bits (what the ANDs spell)

- **Next S1** = (in LOAD) + (in EXECUTE)
  = ¬S1·S0 + S1·¬S0
- **Next S0** = (in IDLE · GO) + (in EXECUTE · FIN)
  = ¬S1·¬S0·GO + S1·¬S0·FIN

Each AND gate is one product term above; each OR collects the
terms for one flip-flop's D input. "In EXECUTE · FIN" is the one
term that feeds **both** ORs — arriving in DONE sets both bits.
