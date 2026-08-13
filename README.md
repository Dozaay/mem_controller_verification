# Memory Controller Verification

A SystemVerilog memory arbiter (`mem_controller`) that grants exclusive memory access to
three requesting modules under a fixed priority scheme, verified using two complementary
approaches: constrained-random simulation with functional coverage, and formal property
verification (FPV) in Cadence JasperGold.

## Design summary

- **M1** has the highest priority and can interrupt M2 or M3 mid-access, holding memory for
  up to 2 cycles while interrupting.
- **M2** and **M3** share equal, lower priority and cannot interrupt each other or M1.
  Simultaneous M2/M3 requests are resolved by alternating the grant between them.
- Every module access (other than M1's indefinite hold) is capped at 2 clock cycles.
- Outputs: `mstate` (one-hot FSM state), `accmodule` (module currently holding memory),
  `nb_interrupts` (count of M2/M3 interruptions by M1).

## Repository structure

```
rtl/
    * controller.sv         # DUT
tb/
    * tb.sv                 # Testbench: CRV stimulus + functional coverage
    * crv.svh                # Constrained-random stimulus class (included in tb.sv)
    * covergroups.svh        # Functional coverage (included in tb.sv)
    * properties.sv          # SVA properties (assertions + assumptions)
    * bind.sv                 # Binds properties.sv to the DUT — used for formal only
scripts/
    * runme.sh               # Simulation flow (ModelSim/Questa)
    * run_mem_top.tcl        # Formal flow (JasperGold)
reports/
    * cov.txt                # Simulation coverage report
    * fpv_report.txt         # Formal proof report
docs/
    * verification_plan.md   # Requirement-by-requirement traceability
```

## How to run (linux)

**Simulation (functional coverage, ModelSim/Questa):**
```sh
cd scripts
runme.sh
```

**Formal (property proofs, JasperGold):**
```sh
jg run_mem_top.tcl
```
(run from inside `scripts/`, or adjust paths in the Tcl script accordingly)

## Results

### Simulation — functional & code coverage
| Metric | Result |
|---|---|
| Branch coverage | 100.00% (48/48) |
| Statement coverage | 100.00% (38/38, DUT) |
| FSM state coverage | 100.00% (6/6) |
| FSM transition coverage | 100.00% (16/16) |
| Condition coverage | 96.77% (30/31) |
| Total covergroup coverage | 100.00% (6/6 covergroups) |
| Overall filtered coverage | 99.12% |

### Formal — property proofs (JasperGold)
| Metric | Result |
|---|---|
| Assertions proven | 8/8 (100%) |
| Assumptions | 4 (environment constraints) |
| Covers reached | 11/12 (91.7%) — the 1 unreachable cover is a known, explained tool artifact (see `docs/verification_plan.md`) |

See `docs/verification_plan.md` for the full requirement-by-requirement breakdown, and
`reports/` for the raw tool output.

## Key debugging findings

A few non-obvious bugs surfaced during verification, worth noting as evidence of the
debug process rather than just the final clean numbers:

- **Signal alignment bug in functional coverage:** an early version of `priority_cg`
  sampled `accmodule` (a registered signal) in the same cycle as the `req` that would
  cause it to change, capturing stale data before the grant had propagated. Fixed by
  registering delayed copies of `req`/`ps`/`ns` one cycle behind and sampling against those.
- **Off-by-one in `p9a_m1int`:** the original property checked M1's interrupt-hold state
  at a fixed 2-cycle offset. Coverage data showed the FSM occasionally exits after only 1
  cycle (when `done[M1]` is already high on entry), which the fixed-offset property
  misread as a violation. Fixed by checking a bounded range (`##[1:2]`) instead of an
  exact offset.
- **Over-broad guard in the `p10_*` "no interruption" properties:** the initial versions
  keyed only off `!done[i]`, which also matched the FSM's forced end-of-hold transition
  out of `M1_INTC2`/`M2M3_C2` — a legitimate exit, not an interruption. Fixed by gating
  each property on the specific hold state (`mstate`) so it only checks the cycles where
  an interruption is actually possible.

## Notes

- `bind.sv` attaches `properties.sv` to the DUT for the **formal flow only**. It is
  intentionally not bound during simulation; simulation focuses on constrained-random
  stimulus and functional coverage. See `docs/verification_plan.md` → Known Limitations
  for the reasoning.
- Two properties (Moore-output purity, `p2`; a done/req same-cycle cover, `p12`) were
  added after the initial verification pass to close previously identified gaps — see
  `docs/verification_plan.md` for details.
