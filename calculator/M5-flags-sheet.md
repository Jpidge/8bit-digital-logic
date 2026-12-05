# M5 — flags sheet (Z, C, ERR)

## What the flags are

The result register holds the answer. The flags are three single
outputs that say something *about* that answer (or about the
operation that made it). M7 reads them later to decide what to do
next.

- **Z (zero):** 1 when the answer's low byte is all zeros. Nothing
  else.
- **C (carry):** the adder's carry-out, C8, frozen at the same
  moment the answer is. 1 when the add or subtract that produced
  this answer carried out of bit 7.
- **ERR (error):** 1 when somebody asked for a division by zero.
  That is the only error this machine knows.

## Where they live

Each flag lives where the things it reads live.

- **Z and C live inside `result_register`.** Z reads the
  register's own stored bits. C is a register cell itself — it
  belongs in the row with its sixteen siblings. The register
  grows two output pins, Z and C, and one new input pin, C8.
- **ERR lives on main.** Its ingredients are the OP pins and the
  entry register's bits, which both already live on main, and its
  only customer is M7, which also lives on main. Feeding OP and
  all eight entry bits into the register just to compute one AND
  gate would buy nothing. On main it is three gates sitting next
  to the sequencer that uses it.

So the register takes **no B pins at all**. The B bank belongs to
main, for ERR and for the divisor input to the divider.

## Z — the 8-input NOR

One gate does almost all of it.

1. Place an **OR gate** and set its number of inputs to **8**
   (its properties — the same "inputs" setting you've used on the
   2-input gates).
2. Wire **SR0 through SR7** into its eight inputs, one bit per
   input, in order. Tap the same wires that feed the SR pins —
   each one is a flip-flop's stored-bit output, and Z takes a
   third branch off it (the other two branches go to the SR pin
   and back into the cell's hold AND).
3. Place a **NOT gate** on the OR gate's output. The NOT's output
   is the **Z** pin.

Why it works, in one line: the OR is 1 whenever any low bit is 1,
so the NOT after it is 1 only when all eight are 0.

One thing to know, not to build: Z watches the low byte only.
That is where add/sub answers and the quotient live, and it is
how the sheet specced it. The consequence: a multiply like
16 × 16 = 256 (low byte 0, high byte 1) still raises Z. If that
ever bothers you, Z can watch all sixteen bits instead — say so
and the build changes by one gate's inputs.

## C — a 17th cell, not a wire

C8 on its own is a live wire: it changes whenever the entry
changes, even after the result is frozen. If C were just the
C8 wire brought to a pin, the flag could flip while SR stayed
put — the flag and the answer would stop agreeing. So C is
latched, in a 17th register cell, exactly like the other sixteen
except there is no selector in front of it (the carry has only
one sender).

1. Add an input pin called **C8**.
2. Build one more cell: a `d_ff_nand` with a bare Constant on
   `pre`, sharing the register's CLOCK, CLEAR and LOAD_RES buses.
3. The cell's load/hold choice is the same shape as the other
   bits — LOAD_RES picks the new value, ¬LOAD_RES keeps the
   stored bit — but its DATA_IN wires **straight to the C8 pin**,
   with no selector between them.
4. The cell's stored-bit output drives an output pin called **C**.

When LOAD_RES fires, the carry freezes into that cell at the
same moment the sixteen answer bits freeze into theirs. C only
*means* something after an add or a subtract (OP1 = 0); after a
multiply or a divide, whatever it latched is leftover — M7 will
only look at C when the operation was ADD or SUB.

## ERR — "divide AND divisor is zero" (on main)

Two pieces, joined by one AND. ERR stays **live** on purpose:
M7 reads it *before* running anything, to decide whether to run
the divider at all.

1. **The divisor is zero:** an **8-input OR gate** with the entry
   register's output bits **E0–E7** as its inputs, followed by a
   **NOT gate**. (Those E wires are the divisor: they're the same
   wires that run on to the divider's D0–D7 inputs. The entry
   register has no B bits — B0–B7 is the *adder's* name for its
   own input pins, which happen to carry the same E wires.) Its
   output is 1 exactly when all eight divisor bits are 0 — the
   same shape as Z, reading the entry instead of the result.
   Call this line `divisor-zero`.
2. **The operation is divide:** OP1 and OP0 are both 1 for DIV.
   One **AND gate** with OP1 and OP0 as its inputs. Call this
   line `is-div`.
3. **ERR** is one **AND gate** with `divisor-zero` and `is-div`
   as its inputs. Its output is the **ERR** pin.

So: ERR = 1 only when both halves are true — the operation is a
divide *and* the divisor is zero. A zero divisor on an ADD does
nothing; a division by 5 does nothing.

## What NOT to do

- Do not tap Z off the selector outputs or the D inputs. Those
  are live values — what the machines happen to be showing right
  now. Z must describe the frozen answer, so it taps the stored
  bits.
- Do not reuse Z's OR gate for the divisor-zero check. They look
  identical but read different buses — one reads SR, the other
  reads the entry. Two separate gates.
- Do not leave C as a bare wire. It must freeze with the result
  (see above).

## Exams (on the bench, before main)

Feed the pins by hand, the way you fed the selector:

- **Z:** load a result with SR0–SR7 all 0 → Z = 1. Load one
  with SR3 raised → Z = 0.
- **C:** C8 = 1, LOAD_RES up, pulse CLOCK → C = 1. Now drop C8
  to 0 (no clock) → C stays 1 — it is latched. LOAD_RES up,
  pulse CLOCK with C8 = 0 → C = 0.
- **ERR (on main):** OP = 11, entry all 0 (E0–E7 all 0) →
  ERR = 1. Keep OP = 11, raise E0 → ERR = 0. Keep the entry
  all 0, drop OP to 10 → ERR = 0.

Then the whole-register value exams from the M5 sheet, watching
the flags ride along:

- ADD 0x002A → SR = 0x002A, Z = 0, C = 0.
- ADD 0 + 0 → SR = 0x0000, Z = 1.
- SUB 0x0019 (37 − 12) → SR = 0x0019, Z = 0, C = 1.
- MUL 0x008F (13 × 11) → SR = 0x008F, Z = 0.
- DIV 45 ÷ 6 → SR = 0x0307, Z = 0, ERR = 0.
- DIV by zero (OP = 11, B = 0) → ERR = 1.

After this, M5 is done: register + flags. Next is M7, the
sequencer — the sheet for it is already in the project files.
