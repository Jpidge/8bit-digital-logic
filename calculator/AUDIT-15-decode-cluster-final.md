# Audit #15 — M7 decode cluster, final pass (2026-11-27)

File: `calculator_circruit-94cc80b8.circ`, circuit `control_unit`.
Verdict: **CLEAN — the decode cluster is complete.** Both items
left over from Audit #14 are fixed, and all eight control lines
verify net-for-net:

- CTR_CLR = in_LOAD ✓
- LOAD_ENTRY = in_LOAD ✓ (same tapped net as CTR_CLR)
- LOAD_MUL = in_LOAD · is_MUL ✓
- LOAD_DIV = in_LOAD · is_DIV ✓
- RUN_MUL = in_EXEC · is_MUL · ¬MUL_DONE ✓
  (MUL_DONE is now a real input pin, wired to and_RM's negated
  third input — the Audit #14 stub is gone)
- RUN_DIV = in_EXEC · is_DIV · ¬DIV_DONE · ¬ERR ✓
  (and_RD widened to 4 inputs; the two negated inputs are the
  DIV_DONE and ERR nets; the ERR pin is now read)
- LOAD_RES = in_DONE (S1·S0) ✓
- DISPLAY_RUN = in_DONE ✓ (same net)

Support checks: is_MUL = OP1·¬OP0, is_DIV = OP1·OP0, both built
once and tapped. in_LOAD and in_EXEC are taps of the core's own
AND outputs. The single DONE pin from pass 1 is gone, replaced
by separate MUL_DONE / DIV_DONE pins. Sequencer core re-verified
exact (Audit #12 equations unchanged).

**M7 remaining: the FIN field only** — its output will land on
the net the FIN hand pin currently feeds (the third input of
the core's S1·¬S0·FIN AND). Then control_unit drops onto main.
