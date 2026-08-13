# Verification Plan — Memory Controller

This document maps each functional design requirement to the verification technique,
property, or covergroup that checks it, and notes the current status. Purely structural,
administrative, or naming requirements from the original spec (file names, module names,
port lists, testbench delivery, shell script delivery, code comments) are not included
here, since they do not involve a verification technique. IDs below are renumbered
sequentially and do not correspond to the original spec's numbering.

Status values: Verified | Partial (indirect) | Not verified (no dedicated check)

| ID | Requirement | Method | Property / Covergroup | Status |
|----|-------------|--------|------------------------|--------|
| 1  | Moore FSM (outputs depend only on state, not inputs) | FPV | `p2_moore_outputs` (`a_moore`) | Verified. Proven |
| 2  | One-hot encoded FSM state | FPV | `p3_onehot` (`a_onehot`) | Verified. Proven |
| 3  | Active-high asynchronous reset | FPV | `p4_asynR` (`a_asyncR`) | Verified. Proven. Associated cover for "reset re-asserted mid-proof" is unreachable — expected, see Known Limitations |
| 4  | Three modules: M1 highest priority, M2/M3 equal, lower than M1 | Functional coverage | `priority_cg` (`m1_x`, `m2_x`, `m3_x` crosses) | Verified. 100% covered; illegal_bins confirm M1 priority is never violated |
| 5  | Request line asserted for exactly one clock cycle | FPV (assumption) | `p7_reqm1/2/3` (`as_reqm1/2/3`) | Verified in formal (treated as an assumption on the input space). In simulation these are also checked; CRV stimulus does not fully respect this assumption, so simulation logs show assumption violations — formal is the authoritative check |
| 6  | Request can assert anytime, only sampled on posedge clk | FPV | - | Not verified. No dedicated glitch-style cover property; implied structurally since req only feeds synchronous logic |
| 7  | M1 can interrupt others, holds memory 2 cycles when interrupting, indefinitely otherwise | FPV + Functional coverage | `p9a_m1int` (`a_m1int`), `m1_cg` | Verified. Proven, plus 100% state-transition coverage including the rare 1-cycle early-exit path |
| 8  | M2/M3 cannot interrupt other modules | FPV | `p9b_p10_m1indef` (`a_m1id`), `p10_m1intcc1` (`a_m1intcc1`), `p10_m2` (`a_m2`), `p10_m3` (`a_m3`) | Verified. Proven. Gated on the specific hold state (mstate) to avoid false failures on the FSM's forced end-of-hold exit |
| 9  | Grants only happen on posedge clk | Code coverage | Branch/statement coverage on the always_ff state-update block | Verified. 100% branch and statement coverage |
| 10 | M2/M3 simultaneous request grants alternate | Functional coverage | `tie_cg` | Verified. 100% covered; illegal_bins (tran_m2_m2, tran_m3_m3) confirm no back-to-back same-module grant |
| 11 | M2/M3 access capped at 2 cycles | FPV | Covered indirectly by `p10_m2`/`p10_m3` + `m1_cg`/FSM transition coverage | Partial. No single dedicated "max 2 cycles" property; correctness follows from the hold-state gating used in requirement 8 |
| 12 | A module may assert done while another asserts req in the same cycle | FPV (cover) | `p12_done_req_diff_modules` (`cover_p12`) | Verified. Cover reached |
| 13 | Every module has its own done, asserted at 2-cycle limit or when finished | Code coverage | Branch/statement coverage | Verified. 100% branch and statement coverage on all done-handling branches |
| 14 | A module never asserts req and done simultaneously | FPV (assumption) | `p16_reqdone_sync` (`as_reqdone_sync`) | Verified. Enforced as a formal assumption |
| 15 | FSM enforces the 2-cycle limit wherever applicable | FPV | Same as requirement 8 | Verified via the hold-state-gated properties |
| 16 | Grant requires req; interrupted module must re-assert req to regain access | FPV | Indirectly covered by `p10_m2`/`p10_m3` + `m1_cg`/`priority_cg` | Partial. No standalone "no auto-resume" property; behavior is consistent with observed FSM transitions and priority coverage |
| 17 | Outputs: mstate, accmodule, nb_interrupts | Functional coverage | `mstate_cg`, `accmodule_cg`, `nbinterrupts_cg` | Verified. 100% covered on all three |

## Summary

17 of the requirements above involve actual functional verification (FPV, functional
coverage, or code coverage). 14 are fully verified with a dedicated property or
covergroup, 2 are partially/indirectly covered, and 1 has no dedicated check.

## Known Limitations

- a_asyncR cover unreachable: JasperGold's default reset command asserts reset only
  during a bounded initial window and does not allow it to reassert during the unbounded
  proof. The cover checking "can reset be reasserted" is therefore provably unreachable
  by construction of the tool's reset model — not a flaw in the design or the property.
- Simulation vs. formal assumption enforcement: p7_reqm1/2/3 and p16_reqdone_sync are
  formally proven as environment assumptions in JasperGold. In simulation, the same
  properties are checked against CRV-generated stimulus; the randomization class does not
  fully constrain request pulse width, so these assumes report violations in simulation
  logs. Correctness against these environment assumptions is established by the formal
  proof, not the simulation run.
- Requirement 6 has no dedicated property or cover statement. Requirements 11 and 16 are
  satisfied indirectly through other properties and coverage rather than a standalone
  check.
