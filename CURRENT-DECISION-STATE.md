# CURRENT DECISION STATE

- Updated: `2026-08-15T19:37:56+08:00`
- Worktree: `D:\Devs\Live2D\.worktrees\lanxi-performance-diagnostics`
- Branch: `feature/lanxi-performance-diagnostics`
- Pre-move matrix runner source: `250b8ec94f6de709d64193c2f7718611ae1d4025`
- Fresh one-worker Player build source: `b493f98f91addd443c8092af1a994acedd43a672`
- Active gate: `Phase 1 retained / Task 4 stationary native-move suppression`

## Binding Constraints

- Unity is `6000.5.8f1`; `6000.3.11f1` is an inactive fallback, not a current switch target.
- Full Gate 1 requires working set `<=600 MB`, average CPU `<=5%`, aggregate FPS `>=29`, and at least `95%` of one-second windows at `>=27` frames.
- Retain `Ultra`, the 420 x 640 render window, D3D11, current model, textures, physics, and render fidelity.
- Verification may control only the script-created safe target and exact owned PIDs; it must not inspect, capture, or mutate ChatGPT/Codex.
- Cubism SDK/Core/Koharu bytes and local evidence remain untracked. Koharu is proof content, not Lanxi production art.
- Do not activate Cubism PRO or start Lanxi art, rigging, or production assets until Gate 1 passes.

## Pre-Move Evidence

- Final diagnostic EditMode evidence is `72/72` passing (`.local\evidence\unity-6.5-pacing-matrix-editmode.xml`).
- The safe 20-second pre-move matrix completed as `Diagnostic` with six cases and used only `LanxiPhase1Target`; `titlesRead=false` and `realTargetsMutated=false`.
- The diagnostic candidate thresholds were aggregate FPS `>=29`, average CPU `<=5%`, and at least `90%` of post-warmup windows at `>=27` frames. No case met all three.

| Case | Effective vSync | Effective target FPS | Aggregate FPS | Average CPU | Window pass ratio | Qualifies |
|---|---:|---:|---:|---:|---:|---|
| default | 0 | 30 | 18.071023 | 5.719455% | 0.000000% | No |
| v1-f30 | 1 | 30 | 30.577338 | 5.885654% | 100.000000% | No |
| v0-f30 | 0 | 30 | 19.017015 | 5.374370% | 0.000000% | No |
| v0-f45 | 0 | 45 | 25.084633 | 5.392962% | 11.111111% | No |
| v0-f60 | 0 | 60 | 25.478715 | 7.341903% | 36.842105% | No |
| v0-f90 | 0 | 90 | 26.339451 | 7.247391% | 47.368421% | No |

`selectedCandidate`: `null`.

## Blocking Invariant

Gate 1 remains open. This is a pre-move diagnostic result, so it does not disprove the untested stationary native-move suppression. It neither authorizes a production pacing value nor a canary/full gate. Execute Task 4, then rebuild and rerun the matrix in Task 5; profile only if that post-move matrix still has no candidate. Unity 6.3 remains deferred.

## Bayesian Next Action

```text
P(H_i | E) = P(E | H_i) P(H_i) / sum_j(P(E | H_j) P(H_j))
```

E is the completed pre-move matrix with no pacing-only candidate. The hypotheses are mutually exclusive next-action choices; H1 remains untested by E.

| Hypothesis | Next action | Prior | Likelihood | Weight | Posterior |
|---|---|---:|---:|---:|---:|
| H1 | Implement and test stationary native-move suppression, then rebuild and run the post-move matrix. | 0.65 | 0.70 | 0.4550 | **82.35%** |
| H2 | Profile a Development Player before changing stationary native moves. | 0.25 | 0.35 | 0.0875 | **15.84%** |
| H3 | Run a Unity 6.3 A/B before Task 4/5. | 0.10 | 0.10 | 0.0100 | **1.81%** |

Normalization total: `0.5525`.

**Decision:** H1. Complete Task 4 stationary native-move suppression and Task 5 post-move rebuild/matrix. A Development Player profile is the fail-closed next boundary only if that matrix again selects no candidate.
