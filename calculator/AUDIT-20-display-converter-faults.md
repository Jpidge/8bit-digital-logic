# Audit #20 — display converter faults (2026-11-27)

File: `calculator_circruit-f4b34294.circ`, circuit `main`
plus John's timing-chart screenshot the same evening.

John's timing chart showed the display converter's DONE ending
at E. Two faults, both NEW in this file:

1. Converter `load` floats. Its net contained nothing but
   itself; its last driver left when the DISPLAY_RUN wire
   moved to RUN_CONV. The chart showed it as U. A floating
   load-select poisons the converter's input register with
   unknowns at every tick, and DONE — computed from the
   converter's internals — inherits the E. Prime suspect.
2. DS0 and DS1 shorted. The converter's In0 and In1 were a
   single net: selector outputs DS0 and DS1 welded into one
   wire feeding both inputs. In the previous file they were
   separate. Whenever the display value's bottom two bits
   disagree, two drivers fight on one net.

Verified correct in the same file: DISPLAY_RUN → RUN_CONV
(the wire move itself), everything else on main bit-true.

Chart otherwise healthy: E = 3 captured, adder S = 3,
Z = 1 because the result register still held 0 in the
captured window.

Fixes given: restore a LOAD_CONV hand pin on `load` for now
(the automatic snapshot timing is a display-phase design
question), and find the stray bridge on the DS0/DS1 run.
