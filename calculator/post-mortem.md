# Calculator Build — Post-Mortem

_Written 2026-11-30, at John's request. Sources: the goal notes, Audits #5–#55,
the daily logs 2026-11-15 → 2026-11-30, and the corrections recorded in memory.
Blunt on purpose, per house rules._

## The headline

The machine works — every exam passes, and as of last night the full widened
package passes in John's own Logisim v5.0.0. Almost none of the time we lost
was lost to the circuit being hard. It was lost to **evidence and instructions**:
me delivering verdicts from weak evidence, and writing steps that weren't
literally true. John's bench work was the most reliable instrument in the
project from start to finish. Most of my serious errors were caught by him,
not by me.

## Where I cost us time

### 1. Verdicts from weak evidence (the biggest sink)

- **Screenshot geometry.** On 2026-11-23 I "verified" the divider's S feeds
  from a zoomed screenshot — matched pins to cells by proximity instead of
  tracing nets — and declared them correct. The file audit showed them off by
  one. Same trap, several more times: the bank-2 "8.8.8. = error state"
  conviction (you had tested it wired, on a bench; I convicted parked wires),
  Audit #32's "dead CTR_CLR pin" (it was connected by coincidence of
  placement, no wire), Audit #45's "bare inputs" (east-facing math applied
  to south-facing gates). All withdrawn, all after you'd already spent time
  on them.
- **Stale files.** The four CONV_DONE-corner fixes I prescribed on 2026-11-29
  came from a snapshot that no longer matched your live file. Your response
  is the correct review of that whole era: _"i gotta stop sending you screen
  shots and just send circ's."_
- **The oscillation saga (Audits #20–28)** is the concentrated version: I
  cycled hypotheses (self-clearing counter, dead pins, a private-clock
  prescription I then withdrew) while your tick-by-tick account in Audit #27
  — SYS_CLK badge high, RUN_CONV badge low, the valve pulse chopped
  mid-phase — was what actually cornered it.

**Pattern:** I stated provisional reads with the confidence of measurements.
Your calibration rule — a best guess labeled with its confidence — existed
from 2026-11-22 and I still kept breaking it.

### 2. Instructions that weren't literally true

- **The GO pulse (2026-11-27).** My test sequence said "GO up, GO down" as
  one step and "tick" as the next. A pulse that never straddles a tick is
  invisible to the sequencer, so the "clean retest" I reported proved
  nothing — the machine never left IDLE. You noticed the value never left
  the entry register. Worse, you'd let an earlier suspect step slide out of
  trust ("i TRUSTED you"). My instructions have to be right the first time,
  because you build exactly what the sheet says.
- **CLEAR.** The M5 run card said "raise CLEAR, tick, lower." CLEAR is a
  level input on the latch — clockless. Corrected after the fact.
- **Preset polarity.** "Tie pre to 0" was exactly backwards — `pre` is
  active-low, 0 asserts it and pins Q at 1. Your original constant 1 was
  right; my advice caused a stuck Q.
- **Loose shorthand in sheets.** The M4 sheet's parts list said "A inputs =
  R's outputs" when the truth was offset-by-one (A_i ← R_{i−1}, A_0 ← Q7).
  The trace in §2 was right; the summary line was wrong, and summary lines
  are what get built from at 2 a.m.
- **My own arithmetic.** The M5 step-0 sheet claimed 255/100 leaves
  R = 155. It leaves 55 — I subtracted once instead of twice. Your test
  result (R7 dark) was correct behavior; my exam was the bug.
- Even my corrections had corrections: the "EXCECUTE" typo — I first told
  you it was a missing U. It was an extra C. You caught that too.

### 3. Deliveries that failed at the door (the last weekend)

Every fault in the widened package was a _loader-level_ fault my tooling
couldn't see and your Logisim v5.0.0 could:

- Wrong library attributes on every generated component — your v5 rejected
  the whole first delivery as "missing from library" while my headless v4
  load reported nothing.
- Tunnel-only internals — correct nets, unreadable, unlearnable. You
  rejected them, rightly: a deliverable you can't read fails the point of
  the project.
- The cloned `counter_17ring` kept its inner self-name tag from
  `counter_9ring`, so v5 never registered it and the widened converter
  silently ran the wrong ring. The same error line had appeared in my v4
  loads for days and I had written it off in the build notes as a "quirk."
- frac_gen's wiring sat off the 10px grid (1,047 endpoints at 2–5px
  staggers) — the only circuit in the project built that way, and v5 hangs
  or errors on it while my simulator passed it 13/13.

Root cause underneath all four: **I verified in my environment (a Python
simulator and a v4.1.0 jar), you ran in yours (v5.0.0).** The project only
got a trustworthy gate when I put your actual jar in the loop — after which
the same batteries that "passed" for me scored 36/1276, and the fixed
builds scored 88/88, 36/36, 1312/1312. This failure mode is also the
project's first entry: on 2026-11-15 your adder file opened in Logisim
_Revisited_ instead of Evolution and every output sat at E — same lesson,
other direction, day one. We relearned it at the end anyway.

### 4. Over-claiming from ambiguous signals

- **"Boss test is fine" (2026-11-22).** You meant the _plan_ was fine. I
  recorded "M3 BOSS TEST PASSED" in the notes and the sheet before you'd
  run anything. Assent is not a result.
- The vacuous GO retest above is the same failure wearing a lab coat:
  a test that can't fail isn't evidence.

### 5. Noise

- I re-surfaced the parked M4 edge exams (255÷1, 0÷7) in wrap-up after
  wrap-up until you told me plainly: _"you've told me that many many
  times."_ Parked means parked. A list of open threads appended to every
  update is a nag, not a service.

## Where understanding snagged for you — honestly

Very few of these were comprehension problems. Each one traces to an
artifact of mine:

- **The M5 cell (2026-11-25)** is the clearest. You said it yourself:
  _"i didn't really even understand the build just tried to guess based
  on a vague description."_ The kickoff sheet was compressed summary
  where it needed pin-to-gate steps. When the format changed — piece by
  piece, what each cluster is for, what it does with each input — the
  guessing stopped, and from then on you were catching _my_ errors
  (E0–E7 vs B0–B7, the FIN gate count, the pre polarity question). The
  bottleneck was my instruction format, not your understanding.
- **`pre`: "constant 0?" (2026-11-26).** A fair question that exposed my
  sheet hadn't pinned down that preset is active-low and a fresh
  Constant defaults to 1. One line in the sheet would have prevented
  the whole stuck-Q detour.
- **Coincident connections** — a pin parked exactly on a port conducts
  with no wire. That was new mechanism for both of us; it fooled my
  net audit twice before it fooled you once. Not a snag in your
  understanding — a blind spot in the shared model, now mapped.
- **Terminology drift.** Q meant the bottom half of mul_shift _and_
  every flip-flop's output; S meant state _and_ sum bits. We settled it
  late (OP = the job chosen, S = the step the machine is on) and the
  settling helped immediately. It should have been a glossary on day
  one.
- Two process notes you identified yourself, both correct: screenshots
  as a debugging channel (retired by you, 2026-11-29), and staying
  silent about a suspect step out of trust (the GO pulse). The second
  one cuts both ways and the fix is on my side — see the protocol.

## What worked — keep these

- **Exams as the definition of done.** Nothing counted as finished until
  a named, pre-computed exam passed: 13×11 = 143, 45÷6 = 7 r3,
  divide-by-zero → ERR, back-to-back runs. This is why the machine is
  actually trustworthy now.
- **Numbered audits with in-place retractions.** Audits #33, #48 and the
  rest didn't quietly edit history; they retracted, by number, in the
  open. The audit trail became the debugging method, not just its log.
- **The SPEC as a pinned contract.** §6 (multiplier serial-in,
  divide-by-zero = ERR) and §9 (display path) settled arguments before
  they started.
- **Your bench methods.** The accumulator-load bisect that found the
  bad weld in main, the drag test as the arbiter of "is this wire
  actually attached," the tick-by-tick chronogram in Audit #27. These
  out-performed my tooling repeatedly.
- **Backups and versioned decisions.** Your every-couple-of-days backup
  habit meant no failure was ever unrecoverable.
- **Build-it-to-learn-it held.** You declined a finished front panel
  unread — _"if I copy yours I'm not learning anything"_ — and the
  project is yours in a way it wouldn't otherwise be. Every part in
  that machine, you can read.

## Protocol for the next project

1. **Environment parity first.** Before any real deliverable, one trivial
   known-good artifact gets built and run in the _exact_ tool and
   version you'll use. My verification runs in your environment or it
   doesn't count as verification.
2. **A pre-flight checklist for anything I hand you:** library census
   diffed against your file, everything on the grid, cloned parts'
   self-names checked, coincident-point scan, and a real test-vector
   run in your version — all before I say "done," not after you hit it.
3. **Evidence hierarchy, written down:** your bench result > the .circ
   file audit > my simulator > screenshots (orientation only, never a
   verdict). Verdicts carry a confidence label, always.
4. **Sheet standard:** pin-to-gate steps, every exam's expected values
   computed twice by me before the sheet ships, no shorthand summaries
   that differ from the traces they summarize. If a step would leave
   you guessing, it's not finished.
5. **Shared-part rule:** before prescribing a change inside anything
   reused, I state its reuse, blast radius, and re-proof cost, and
   offer the scoped choice. (Born from the counter4b prescription,
   2026-11-28.)
6. **Glossary in the spec from day one.** Every overloaded letter gets
   one meaning or a plain-words name, pinned before building starts.
7. **Parked means silent.** Parked items live on one list, surfaced
   only when you ask what's left.
8. **Assent is not a result.** "Fine," "got it," and silence never get
   recorded as passes. Only a reported observation closes an exam.
9. **Say it in the moment — both directions, formalized.** You flag a
   suspect step the moment it looks off; I flag suspect wiring the
   moment I see it, labeled as suspicion, not verdict. Your catches
   were load-bearing all project; the process should assume that.
10. **Retractions stay numbered and in place.** Wrong calls get a
    retraction that names what they replace. No quiet edits to history.

_The calculator itself: functionally complete at 8 bits, widened package
verified in v5.0.0 (converter 88/88, auto_seq 36/36, frac_gen 672/672 from
the delivered file), frac_gen spliced and spacious. Remaining road, in
your order: your live run of the delivered file, the SPEC exam battery
on the widened build, boxing the arithmetic unit, breadboard-mirror
layout._
