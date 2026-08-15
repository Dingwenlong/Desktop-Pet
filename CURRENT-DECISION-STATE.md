# CURRENT DECISION STATE

- Updated: `2026-08-15T20:05:36+08:00`
- Worktree: `D:\Devs\Live2D\.worktrees\lanxi-performance-diagnostics`
- Branch: `feature/lanxi-performance-diagnostics`
- Post-move matrix and fresh one-worker Player build source: `41bd647483f793142a0f639735c9d005b913386c`
- Post-move Player artifact SHA-256: `ed6bda55ad55566d1c4e1af4498a0907fc2a7545a77a1651d08ac01026f402d3`
- Active gate: `Phase 1 retained / Development Player profiling`

## Binding Constraints

- Unity is `6000.5.8f1`; `6000.3.11f1` is an inactive fallback, not a current switch target.
- Full Gate 1 requires working set `<=600 MB`, average CPU `<=5%`, aggregate FPS `>=29`, and at least `95%` of one-second windows at `>=27` frames.
- Retain `Ultra`, the 420 x 640 render window, D3D11, current model, textures, physics, and render fidelity.
- Verification may control only the script-created safe target and exact owned PIDs; it must not inspect, capture, or mutate ChatGPT/Codex.
- Cubism SDK/Core/Koharu bytes and local evidence remain untracked. Koharu is proof content, not Lanxi production art.
- Do not activate Cubism PRO or start Lanxi art, rigging, or production assets until Gate 1 passes.

## Post-Move Evidence

- The post-move one-worker Unity build used `unity-6.5-pacing-post-move-build.log`, captured `ExitCode=0`, and produced the artifact above.
- The safe post-move 20-second matrix completed as `Diagnostic` with six cases and used only `LanxiPhase1Target`; `titlesRead=false` and `realTargetsMutated=false`.
- The diagnostic candidate thresholds were aggregate FPS `>=29`, average CPU `<=5%`, and at least `90%` of post-warmup windows at `>=27` frames. No case met all three, so the script-selected `selectedCandidate` is null.

| Case | Effective vSync | Effective target FPS | Aggregate FPS | Average CPU | Window pass ratio | Qualifies |
|---|---:|---:|---:|---:|---:|---|
| default | 0 | 30 | 18.985234 | 5.377300% | 0.000000% | No |
| v1-f30 | 1 | 30 | 31.078514 | 5.951914% | 100.000000% | No |
| v0-f30 | 0 | 30 | 19.772823 | 5.326514% | 0.000000% | No |
| v0-f45 | 0 | 45 | 25.051380 | 5.551281% | 16.666667% | No |
| v0-f60 | 0 | 60 | 23.033235 | 7.452116% | 26.315789% | No |
| v0-f90 | 0 | 90 | 18.155335 | 5.778857% | 17.647059% | No |

`selectedCandidate`: `null`.

## Blocking Invariant

The post-move matrix still selects no candidate. Gate 1 remains open because this diagnostic does not run the production-default 600-second gate. Do not edit a production pacing default, run a 60-second canary, run the full gate, switch to Unity 6.3, or push beta. The required next boundary is bounded Unity Development Player + `ProfilerRecorder` sampling; Unity 6.3 remains deferred.

## Bayesian Next Action

```text
P(H_i | E) = P(E | H_i) P(H_i) / sum_j(P(E | H_j) P(H_j))
```

E is the completed post-move matrix with no qualifying pacing candidate after stationary native-move suppression. The hypotheses are mutually exclusive next-action choices.

| Hypothesis | Next action | Prior | Likelihood | Weight | Posterior |
|---|---|---:|---:|---:|---:|
| H1 | Frame pacing or stationary-move suppression alone is sufficient. | 0.65 | 0.10 | 0.0650 | **21.49%** |
| H2 | Runtime CPU work is primary; identify it with a bounded Development Player + `ProfilerRecorder` sample. | 0.25 | 0.85 | 0.2125 | **70.25%** |
| H3 | Unity 6.5 itself is primary; prepare a Unity 6.3 A/B only if H1/H2 remain insufficient. | 0.10 | 0.25 | 0.0250 | **8.26%** |

Normalization total: `0.3025`.

**Decision:** H2. The post-move result is a profiler blocker, not a production-default decision. The 14-item desktop matrix passed `14/14`, including move, resize, minimize, restore, and new-PID recovery, with no owned process remaining. Write and execute the bounded Development Player profiling plan before any Unity 6.3 A/B.
