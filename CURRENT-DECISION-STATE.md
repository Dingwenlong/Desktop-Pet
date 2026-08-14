# CURRENT DECISION STATE

- Updated: `2026-08-14T22:32:33+08:00`
- Project root: `D:\Devs\Live2D`
- Branch: `feature/lanxi-phase1`
- Evidence-bound source base: `87e7baee2f89`
- Active gate: `Phase 1 retained / Unity 6.5 performance remediation`
- State policy: keep only current facts that can change the next action.

## Current Objective

Bring the official Koharu-based runtime prototype within the approved idle performance budget without weakening visual-quality or privacy constraints. Do not begin Lanxi art, rigging, or Cubism PRO activation until the full Phase 1 gate passes.

## Hard Constraints

- Unity `6000.5.8f1` remains active; installed Unity `6000.3.11f1` is an inactive fallback, not yet an evidence-backed replacement.
- Cubism SDK/Core/Koharu bytes remain ignored. Cubism Editor stays on FREE; do not activate PRO.
- Verification may control only the uniquely named local safe target and exact owned PIDs. It must not inspect, capture, or mutate ChatGPT/Codex.
- Gate thresholds remain: steady working set `<= 600 MB`, average CPU `<= 5%`, aggregate FPS `>= 29`, and at least `95%` of one-second windows at `>= 27` frames.
- The current Koharu sample is a runtime proof asset, not the approved Lanxi character design.

## Current Evidence

| ID | Decision-relevant fact | Verifiable evidence |
|---|---|---|
| E1 | Cubism SDK for Unity `5-r.5` runs on Unity `6000.5.8f1` with the tracked editor-only compatibility patch. SDK package SHA-256 is `C9AC920B3A7359DC9EBE4EC0E9AD3C50367D615BDAEBA3FC028141E90D45A0A1`; patch SHA-256 is `417BFFDEC6B2BAD0C05A8F436A1D7D2D31626DAB5E88721A191BC83D4569A132`. | `docs\third-party\live2d.md`; `third-party-patches\CubismSdkForUnity-5-r.5-unity-6.5.patch` |
| E2 | Final automated Unity regression passes: EditMode `57/57`, PlayMode `1/1`. The deterministic one-worker Windows x64 build succeeds. | `.local\evidence\unity-6.5-safe-runtime-final-editmode.xml`; `.local\evidence\unity-6.5-safe-runtime-final-playmode.xml`; `.local\logs\unity-6.5-safe-runtime-final-build.log` |
| E3 | Built artifact SHA-256 is `ED6BDA55AD55566D1C4E1AF4498A0907FC2A7545A77A1651D08AC01026F402D3`. Safe smoke passes in `4571 ms`, working set `196321280` bytes, style `0x000800A8`; layered/tool-window/topmost are true, the runtime target is `LanxiPhase1TargetMissing`, and zero target windows were inspected. | `.local\evidence\phase-1-smoke.json`; `.local\evidence\phase-1-first-frame.png` |
| E4 | Safe desktop matrix passes `14/14`: Interactive, FullClickThrough, Smart inside/outside, move, resize, minimize, restore, new PID recovery, missing target, clean Unity exit, and primary plus one secondary monitor at DPI `96`. No item is unavailable; no owned process remains. | `.local\evidence\phase-1-manual.json`; `.local\evidence\phase-1-manual-*.png` |
| E5 | Full `600`-second gate has `600/600` responsive samples and `601` frame windows. Memory passes at `207970304` bytes peak, but CPU fails at `6.938176%`, aggregate FPS fails at `20.376535`, and only `9/601` windows (`1.4975%`) reach 27 frames. Cleanup has zero errors. Hardware is NVIDIA GeForce GT 740 using D3D11. | `.local\evidence\phase-1-performance.json`; corresponding `.local\logs\phase-1-performance-player-*.log` |

## Blocking Invariant

Gate 1 remains open solely because the full performance run fails three fixed thresholds: CPU, aggregate FPS, and per-window frame stability. Automated correctness, build, safe smoke, memory, responsiveness, transparency, interaction, lifecycle, DPI, and cleanup checks pass. Starting Lanxi production art now remains disallowed.

## Bayesian Next Action

For mutually exclusive actions:

```text
P(H_i | E) = P(E | H_i) P(H_i) / sum_j(P(E | H_j) P(H_j))
```

These are explicit engineering decision weights, not population estimates. Hard-constraint violations receive zero likelihood.

| Hypothesis | Immediate action | Prior | Likelihood of current evidence | Weight | Posterior |
|---|---|---:|---:|---:|---:|
| H1 | Profile and optimize the Unity 6.5 render/update path, then rerun canary and the full gate. | 0.78 | 0.90 | 0.702 | **88.64%** |
| H2 | Run a controlled Unity 6.3 A/B only if profiling identifies a 6.5-specific bottleneck or quality-preserving 6.5 optimization is insufficient. | 0.20 | 0.45 | 0.090 | 11.36% |
| H3 | Ignore the failed budget and begin Lanxi art/rigging. | 0.02 | 0 | 0 | 0% |

Normalization total: `0.792`.

**Decision:** H1. Preserve Unity 6.5 and the fixed quality thresholds. Measure CPU/GPU cost by subsystem, make only quality-preserving runtime changes, use a short run only as a canary, and require a new `600`-second `Passed` result before Gate 1 closes. Unity 6.3 remains the bounded fallback experiment, not the next default action.

## Next Checkpoint

1. Produce a safe player profiling breakdown for render resolution, Cubism update/render, physics, window polling, and telemetry overhead.
2. Apply the smallest quality-preserving optimization and require a canary trend toward `>= 29 FPS` and `<= 5%` CPU.
3. Rerun the full 600-second gate only after the canary is credible; retain Gate 1 if any fixed threshold still fails.
