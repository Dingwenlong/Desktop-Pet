# CURRENT DECISION STATE

- Updated: `2026-08-15T20:39:50+08:00`
- Worktree: `D:\Devs\Live2D\.worktrees\lanxi-performance-diagnostics`
- Branch: `feature/lanxi-performance-diagnostics`
- Post-move matrix and fresh one-worker Player build source: `3326651e0e293f6ffd06614a6d976ffa9284610f`
- Post-move Player artifact SHA-256: `ED6BDA55AD55566D1C4E1AF4498A0907FC2A7545A77A1651D08AC01026F402D3`
- Active gate: `Phase 1 retained / Development Player profiling`

## Binding Constraints

- Unity is `6000.5.8f1`; `6000.3.11f1` is an inactive fallback, not a current switch target.
- Full Gate 1 requires working set `<=600 MB`, average CPU `<=5%`, aggregate FPS `>=29`, and at least `95%` of one-second windows at `>=27` frames.
- Retain `Ultra`, the 420 x 640 render window, D3D11, current model, textures, physics, and render fidelity.
- Verification may control only the script-created safe target and exact owned PIDs; it must not inspect, capture, or mutate ChatGPT/Codex.
- Cubism SDK/Core/Koharu bytes and local evidence remain untracked. Koharu is proof content, not Lanxi production art.
- Do not activate Cubism PRO or start Lanxi art, rigging, or production assets until Gate 1 passes.

## Post-Move Evidence

- The post-move one-worker Unity build used `unity-6.5-pacing-post-move-build.log`, captured `ExitCode=0`, and produced the hash-bound artifact above.
- The safe post-move 20-second matrix completed as `Diagnostic` with six cases and used only `LanxiPhase1Target`; every child effective quality is exactly `Ultra`, every child and matrix-row executable SHA-256 matches the artifact, the matrix-root hash matches, `titlesRead=false`, and `realTargetsMutated=false`.
- The diagnostic candidate thresholds were aggregate FPS `>=29`, average CPU `<=5%`, and at least `90%` of post-warmup windows at `>=27` frames. No case met all three, so the script-selected `selectedCandidate` is null.

| Case | Effective vSync | Effective target FPS | Aggregate FPS | Average CPU | Window pass ratio | Qualifies |
|---|---:|---:|---:|---:|---:|---|
| default | 1 | 30 | 19.891310 | 6.420015% | 5.263158% | No |
| v1-f30 | 1 | 30 | 19.051629 | 6.546262% | 0.000000% | No |
| v0-f30 | 0 | 30 | 16.650909 | 6.374449% | 0.000000% | No |
| v0-f45 | 0 | 45 | 17.389471 | 6.481536% | 0.000000% | No |
| v0-f60 | 0 | 60 | 27.558225 | 6.647049% | 78.947368% | No |
| v0-f90 | 0 | 90 | 33.055249 | 7.071614% | 89.473684% | No |

`selectedCandidate`: `null`.

## Blocking Invariant

The post-move matrix still selects no candidate. Gate 1 remains open because this diagnostic does not run the production-default 600-second gate. Do not edit a production pacing default, run a 60-second canary, run the full gate, switch to Unity 6.3, or push beta. The required next boundary is bounded Unity Development Player + `ProfilerRecorder` sampling; Unity 6.3 remains deferred.

## Bayesian Next Action

```text
P(H_i | E) = P(E | H_i) P(H_i) / sum_j(P(E | H_j) P(H_j))
```

E is the completed hash-bound `Ultra` post-move matrix with no qualifying pacing candidate after stationary native-move suppression, plus a passing 14-item desktop matrix. The hypotheses are mutually exclusive immediate next-action choices. Priors encode the approved order of operations: profile Unity 6.5 before a version A/B, and stop/re-architect only after bounded diagnostics no longer justify iteration. Likelihoods encode how strongly E supports taking each action now: missing CPU attribution strongly supports profiling, does not yet isolate the Unity version, and does not justify stopping while desktop behavior remains intact.

| Hypothesis | Next action | Prior | Likelihood | Weight | Posterior |
|---|---|---:|---:|---:|---:|
| H1 | Run bounded Unity 6.5 Development Player + `ProfilerRecorder` sampling next. | 0.65 | 0.90 | 0.5850 | **85.71%** |
| H2 | Run the Unity 6.3 A/B next, before profiling Unity 6.5. | 0.25 | 0.35 | 0.0875 | **12.82%** |
| H3 | Stop and re-architect Phase 1 next, without further bounded diagnostics. | 0.10 | 0.10 | 0.0100 | **1.47%** |

Normalization total: `0.6825`.

**Decision:** H1. The post-move result is a profiler blocker, not a production-default decision. The 14-item desktop matrix passed `14/14`, including move, resize, minimize, restore, and new-PID recovery, with no owned process remaining. Write and execute the bounded Unity 6.5 Development Player profiling plan; Unity 6.3 remains deferred.
