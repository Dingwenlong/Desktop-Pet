# CURRENT DECISION STATE

- Updated: `2026-08-15T19:26:40+08:00`
- Worktree: `D:\Devs\Live2D\.worktrees\lanxi-performance-diagnostics`
- Branch: `feature/lanxi-performance-diagnostics`
- Matrix runner source: `250b8ec94f6de709d64193c2f7718611ae1d4025`
- Reused Player build source: `e07b56bd891df2c7993ab1896216bd8901100731`
- Active gate: `Phase 1 retained / Unity 6.5 performance profiling`

## Current Evidence

- Final diagnostic EditMode evidence is `72/72` passing (`.local\evidence\unity-6.5-pacing-matrix-editmode.xml`). The Player artifact was reused because the subsequent source change only repaired the PowerShell matrix runner.
- The safe 20-second matrix completed as `Diagnostic` with six cases. It used only the script-created `LanxiPhase1Target`; `titlesRead=false` and `realTargetsMutated=false`.
- Candidate thresholds were aggregate FPS `>=29`, average CPU `<=5%`, and at least `90%` of post-warmup windows at `>=27` frames. No case met all three thresholds.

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

Gate 1 remains open. The matrix is diagnostic only and did not run the production-default 600-second gate. Do not infer a production pacing value, suppress stationary moves, run a 60-second canary, or start a Unity 6.3 A/B from this result.

## Bayesian Next Action

```text
P(H_i | E) = P(E | H_i) P(H_i) / sum_j(P(E | H_j) P(H_j))
```

The hypotheses are mutually exclusive engineering explanations. E is the completed six-case matrix with no qualifying pacing candidate.

| Hypothesis | Next action | Prior | Likelihood | Weight | Posterior |
|---|---|---:|---:|---:|---:|
| H1 | Frame pacing or stationary-move suppression alone is sufficient. | 0.65 | 0.10 | 0.0650 | **21.49%** |
| H2 | Runtime CPU work is primary; identify it with a bounded Development Player + `ProfilerRecorder` sample. | 0.25 | 0.85 | 0.2125 | **70.25%** |
| H3 | Unity 6.5 itself is primary; prepare a Unity 6.3 A/B only if H1/H2 remain insufficient. | 0.10 | 0.25 | 0.0250 | **8.26%** |

Normalization total: `0.3025`.

**Decision:** H2. Write and execute a bounded Development Player profiling plan. Unity 6.3 remains deferred; no pacing or stationary-move production change is authorized.
