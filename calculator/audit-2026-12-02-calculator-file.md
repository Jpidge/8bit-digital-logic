# Audit — John's calculator file, 2026-12-02

File audited: `calculator_circruit-af22553b.circ` (uploaded 2026-12-02). Reference: his previous upload `calculator_circruit-6442007e.circ` (2026-11-29), the latest before this one.

## Whole file vs the Nov 29 upload

- 21 of 24 shared circuits are **byte-identical**: accumulator, add3, adder, bin2dec, counter4b, counter_9ring, d_ff, d_ff_nand, d_register, display_conv_register, display_sel_register, div_bench, div_shift_register, divider, entry_register, fulladder_1bit, m_register, mul_shift_register, mult_bench, multiplier, result_bench, result_register.
- **control_unit**: one Text label moved (462,792) → (460,790), same text. Cosmetic only.
- **disp_seq**: one Text label ("SCLR") moved (757,696) → (755,695). Cosmetic only.
- **main**: all changes are John's own work since Nov 29 —
  - the LED watch-panel on the control lines (IDLE/LOAD/EXEC/DONE/FIN LEDs) moved from x=4160 to x=4200; Logisim re-uniquified the tunnel labels on paste (IDLE_00_98b0b094, LOAD_01_da36f835, EXEC_11_f435d164, DONE_10_8332595e, FIN unchanged) and both ends of each net carry the same new label, so panel and LEDs still agree;
  - a raw Telnet echo bench added directly on main (Telnet at (3280,2550), TN_BYTE looped back, TN_AV driving RD/WR, RX_WAITING LED, a Probe);
  - one SYS_CLK tunnel shifted (3690,1660) → (3680,1660) with its stub wire adjusted.
- **customA, customB, custom_com** no longer exist. They were pin-test / grab-bag bench circuits; no circuit in the file instances them. No dangling references.
- Global scans: **zero** double-branch junction-trap points in any circuit; **every** wire endpoint on the 10px grid.

## auto_seq — steps 1–2 verified net by net

- **Step 1 (pins): complete.** SYS_CLK, CLEAR, START, IDLE, SEQ_RUN in; AGO, ALACC, FORCEADD, READY out — all four output pins carry `type: output` and face west.
- **Step 2 (clock/clear): complete and exact.**
  - All ten clk points (ARM + S0–S8) are on one net, driven by a NOT whose input is the SYS_CLK pin. Falling-edge clocking as specced.
  - CLEAR pin net reaches the clr points of ARM and S1–S8 (eight ring stages, S0 correctly absent).
  - S0 exception exact: NOT(CLEAR) drives S0's pre; a Ground sits on S0's clr.
  - Constants sit on the pre points of ARM and S1–S8 (nine total). CATCH correctly has none.
  - S4 and S5 (unverifiable from the screenshots) check out in the file: clk, clr, and pre Constant all present.
  - The screenshot question is settled: **S0's output net and S1's pre net are different nets.** No short; the picture lied at that zoom.

## auto_seq — step 3 state (in progress, as found)

Built and correct: CATCH's set line (NOT gate fed by START, output on CATCH's pre); Grounds on CATCH's D and clk points; the CATCH-clear OR gate with CLEAR on its bottom input and its output on CATCH's clr.
Placed but not yet wired: the OR's top input (NARM — the NOT(ARM output) gate is placed at (730,130) but floating); the ARM-D inverter's input (its output reaches ARM's D; input bare); CATCH's output and ARM's output (both bare); the LAUNCH AND (placed at (760,180), unwired); the two output OR gates at (2010,210) and (2010,290) (step 6, placed early, unwired).
All nine stage D inputs are bare — step 5 not started. This is a clean mid-build state; nothing found contradicts the sheet.

Note: the file holds exactly 11 d_ff_nand (9 ring + ARM + CATCH) — the parts count. The extra "LAUNCH" flip-flop visible in the Dec 2 screenshots is not in the saved file.

## telnet_front (in this file)

**Correction (2026-12-02, after John's pushback — the first read was wrong):** this IS the bench circuit, copy-pasted by John exactly as he said. Component-for-component it matches the bench file's telnet_front (153 comps both, same labels: W_A, SEEN, W_S, W_L, the x10 and +dv adders, the 8-bit NUM register), with the whole circuit translated by (+50, +60) — the offset Logisim pasted it at, which John left as-is. A raw absolute-coordinate comparison missed this; the first version of this note wrongly called it "his own layout."

State of his copy: it carries the Dec 1 junction fix (the clock source run is split at the translated point (190,260), branches landing as true endpoints) and has 12 flip-flops — i.e., it is the bench telnet_front as of after the junction fix and before AVQ. No AVQ stage yet, as John said. The AVQ sheet's steps port to this copy by adding (+50, +60) to every bench coordinate, equivalently by net name (AVAIL net → AVQ → SEEN's D).
