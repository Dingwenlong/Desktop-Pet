# CURRENT DECISION STATE

- Updated: `2026-08-14T23:02:54+08:00`
- Project root: `D:\Devs\Live2D`
- Branch: `feature/lanxi-phase1`
- Evidence-bound source: `0af8165a0b6ac606a452816c30121a8e8c74441c`
- Active gate: `Phase 1 retained / Unity 6.5 frame-pacing remediation`

## Current Objective

Make the Koharu runtime prototype pass the fixed Phase 1 performance gate without reducing visual quality. Do not start Lanxi art, rigging, or Cubism PRO activation until the full gate passes.

## Hard Constraints

- Active Unity is `6000.5.8f1`; Unity `6000.3.11f1` remains an inactive fallback.
- Gate limits remain: steady working set `<= 600 MB`, average CPU `<= 5%`, aggregate FPS `>= 29`, and at least `95%` of one-second windows at `>= 27` frames.
- Verification controls only `LanxiPhase1Target` and exact owned PIDs; it does not inspect, capture, or mutate ChatGPT/Codex.
- Quality, texture resolution, model fidelity, physics, and the 420 x 640 render window may not be reduced to pass the gate.
- Cubism SDK/Core/Koharu bytes and local evidence remain untracked. Koharu is proof content, not Lanxi production art.

## Current Evidence

| ID | Decision-relevant fact | Evidence |
|---|---|---|
| E1 | Unity `6000.5.8f1` + Cubism SDK `5-r.5` passes EditMode `57/57`, PlayMode `1/1`, deterministic build, safe smoke, and desktop matrix `14/14`. | `.local\evidence\unity-6.5-safe-runtime-final-*.xml`; `.local\evidence\phase-1-smoke.json`; `.local\evidence\phase-1-manual.json` |
| E2 | The 600-second gate fails only performance: memory `207970304` bytes passes; CPU `6.938176%`, FPS `20.376535`, and frame-window ratio `1.4975%` fail. | `.local\evidence\phase-1-performance.json` |
| E3 | Target absent yields about `24.89 FPS / 6.56% CPU`; safe target present yields about `22.25 FPS / 6.89% CPU`. Continuous docking is a secondary cost, not the sole cause. | `.local\evidence\phase-1-profile-summary.json`; corresponding `.local\logs\phase-1-profile-*.log` |
| E4 | `Medium` yields about `25.60 FPS`; `Low` yields about `17.53 FPS`. Lower quality does not solve the failure. Standalone `Ultra` has vSync 1, which overrides `targetFrameRate=30`; the vSync 0 software-limiter path performed worse. | `src\LanxiDesktop\ProjectSettings\QualitySettings.asset`; `.local\evidence\phase-1-profile-summary.json` |
| E5 | Exact-PID GPU Engine usage averages `2.54%`, peaks `2.71%`; the GT 740 is not saturated in the sampled safe-target run. | `.local\evidence\phase-1-profile-summary.json`; `.local\logs\phase-1-profile-gpu-20260814-145444097.log` |
| E6 | `FollowTarget` calls `MoveTo` every frame even when the computed position equals the current position. | `src\LanxiDesktop\Assets\Lanxi\Prototype\PrototypeBootstrap.cs` |

## Blocking Invariant

Gate 1 remains open because CPU, aggregate FPS, and frame-window stability fail. Correctness, memory, transparency, interaction, lifecycle, DPI, cleanup, and GPU headroom currently pass.

## Bayesian Next Action

```text
P(H_i | E) = P(E | H_i) P(H_i) / sum_j(P(E | H_j) P(H_j))
```

These are explicit engineering decision weights. Hard-constraint violations receive zero likelihood.

| Hypothesis | Next action | Prior | Likelihood | Weight | Posterior |
|---|---|---:|---:|---:|---:|
| H1 | Frame pacing plus redundant static window moves are the primary actionable cause. Run the approved pacing matrix, then suppress unchanged moves. | 0.65 | 0.92 | 0.598 | **91.58%** |
| H2 | Cubism/URP CPU work is primary despite low GPU load. Use a Development Player profiler only if the pacing matrix has no credible candidate. | 0.25 | 0.18 | 0.045 | 6.89% |
| H3 | Unity 6.5 itself requires replacement. Run a Unity 6.3 A/B only after H1/H2 evidence is insufficient. | 0.10 | 0.10 | 0.010 | 1.53% |

Normalization total: `0.653`.

**Decision:** H1. Follow `docs\superpowers\specs\2026-08-14-unity-6-5-performance-remediation-design.md`. Do not lower quality or switch Unity versions yet.

## Next Checkpoint

1. Add fail-closed pacing diagnostics and a safe matrix with tests.
2. Select a candidate only from measured CPU/FPS evidence; suppress unchanged window moves.
3. Run a short canary, then the full 600-second gate only if the canary is credible.
4. After Gate 1 passes, publish a clean `beta` source snapshot to `Dingwenlong/Desktop-Pet` as `Dingwenlong <1928684991@qq.com>`.
