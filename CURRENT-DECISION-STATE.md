# CURRENT DECISION STATE

- Updated: `2026-08-14T16:02:44+08:00`
- Project root: `D:\Devs\Live2D`
- Active gate: `Phase 1 / Task 1 repository baseline in progress`
- State policy: replace stale facts in place; do not append a diary.

## Current Objective

Produce verifiable Phase 1 evidence that Unity 6.3 LTS, Cubism R5, and a Win32 transparent desktop overlay are viable on this computer before formal Lanxi art, Cubism PRO activation, or full companion features begin.

## Hard Constraints

- Follow the approved Unity design; Electron is closed.
- Quality-first full-body Lanxi remains the end goal, but only Phase 1 is active now.
- Do not modify ChatGPT/Codex, read chat content/UI, capture it, or intercept its traffic.
- Status and future sensory/audio inputs remain local-only and opt-in.
- Do not activate the one-time Cubism PRO trial before approved layered art is ready for formal rigging.
- The user must personally accept EULAs, select license eligibility, sign in, and approve any purchase.
- System-sensitive writes require validated candidates, recoverable state, authoritative reread, independent smoke test, and rollback on failure.
- Do not commit installers, SDK/Core bytes, Unity generated folders, logs, local evidence, backups, credentials, or internal content.

## Verified Decision Evidence

| ID | Current fact | Evidence |
|---|---|---|
| E1 | The full Unity/Live2D design was explicitly approved. | User confirmation on 2026-08-14. |
| E2 | Approved design snapshot exists and is stable. | `C:\Users\jimmy\Documents\Codex\2026-08-14\project-delivery-hub-plugin-project-delivery\outputs\2026-08-14-lanxi-live2d-unity-design.md`; SHA-256 `4EB7B83FCED7701AFD68DF4561B36C43A349128B0A5848C267FB347B0AA3F28E`. |
| E3 | Project root was empty and had no `AGENTS.md`; Git is now initialized on `main` with no commit yet. | Read-only initial probe plus `git init -b main` output on 2026-08-14. |
| E4 | Git `2.54.0.1`, winget, .NET `10.0`, and Windows PowerShell are available. | `Get-Command` read-only inventory on 2026-08-14. |
| E5 | Unity Hub, Unity Editor, Cubism Editor, and Krita are not installed at the checked command/standard paths. | `Get-Command`, uninstall registry, and standard-path probes on 2026-08-14. |
| E6 | Visual Studio Community 2026 `18.8.2` is installed, but the VC x64 workload was not detected by `vswhere -requires Microsoft.VisualStudio.Component.VC.Tools.x86.x64`. | Read-only uninstall registry and `vswhere` output. This is not a Phase 1 blocker because Phase 1 uses C# P/Invoke only. |
| E7 | Target hardware is i5-12400F, 32GB RAM, GeForce GT 740 4GB, Windows 11 x64. | Local read-only hardware inventory. |
| E8 | C: has about 51.7GB free; D: has about 199.6GB free. | `Get-PSDrive` on 2026-08-14. Large Unity editor files should use D:. |
| E9 | The computer currently has no camera or microphone available for project validation. | Direct user statement. Real hardware validation remains deferred. |
| E10 | Phase decomposition and the detailed Phase 1 plan now exist. | `docs\superpowers\plans\2026-08-14-lanxi-live2d-master-roadmap.md` and `docs\superpowers\plans\2026-08-14-lanxi-phase-1-runtime-prototype.md`. |
| E11 | The in-project specification has identical normalized UTF-8 text but cannot be made byte-identical through `apply_patch` because that tool adds one EOF LF. | Source has 2 trailing LF; current target has 3. Normalized SHA-256 for both is `2B8BB543DE93FD7EC7B8A9F9930312A5E75134BD7B4BFC31C3BED255D67952A6`. Three bounded EOF attempts did not satisfy the raw SHA gate. |

## Unresolved Facts That Can Change the Decision

- Whether this computer has previously consumed the one-time Cubism PRO trial.
- User eligibility and chosen tier for Unity; no legal identity is inferred.
- Exact stable Cubism installer/SDK versions, signer subjects, and hashes available when execution starts.
- Whether Unity 6.3 URP transparency works correctly with the current GT 740 driver.
- Whether later real-time vocal separation meets quality/performance goals; it is outside Phase 1.

## Bayesian Next-Action Decision

For mutually exclusive immediate actions `H_i`, use:

```text
P(H_i | E) = P(E | H_i) P(H_i) / sum_j(P(E | H_j) P(H_j))
```

The priors and likelihoods below are explicit expert decision weights, not measured population statistics. A hard-constraint violation forces an action's posterior to zero regardless of score.

Evidence set `E = {E1..E11}`. The immediate hypotheses now concern only the Task 1 equality policy.

| Hypothesis | Immediate action | Prior | Likelihood `P(E|H)` | Normalized posterior |
|---|---|---:|---:|---:|
| H1 | Accept normalized UTF-8 content equality, retain the authoritative raw source SHA, and continue Task 1. | 0.55 | 0.98 | **74.40%** |
| H2 | Remove the project copy and retain only an external canonical-source pointer. | 0.30 | 0.60 | 24.84% |
| H3 | Bypass the file-editing rule and perform an exact byte copy with a shell write. | 0.10 | 0.05 | 0.69% |
| H4 | Keep retrying EOF mutations without changing the equality policy. | 0.05 | 0.01 | 0.07% |

Normalization check: weights are `0.539`, `0.18`, `0.005`, `0.0005`; total `0.7245`.

**Decision:** H1 was approved by the user. Normalized UTF-8 content equality is the active policy; H3 and H4 remain prohibited.

## Next Checkpoint

1. Finish Task 1 using the approved normalized UTF-8 equality gate.
2. Switch implementation work to `feature/lanxi-phase1` after the baseline commit.
3. Stop for user action at the Unity/Live2D EULA and license checkpoints; do not automate them.
4. Recompute this state after Gate 1 evidence, replacing tool-absence and prototype-uncertainty rows with exact versions, Git HEAD, tests, build hash, manual matrix, and performance results.

## Update and Eviction Rules

- Update immediately when a verified fact changes, a gate passes/fails, a blocker appears, or the user changes scope.
- Replace contradicted or superseded rows; do not keep both old and new beliefs here.
- Remove details that no longer affect the active gate. Preserve history in Git, plans, specifications, logs, and evidence files.
- Do not import role art details, motion catalogs, long discussion, installer output, or test logs into this file; link the authoritative source instead.
- Recompute posteriors only from current evidence. Record assumptions explicitly and never convert missing evidence into PASS.
