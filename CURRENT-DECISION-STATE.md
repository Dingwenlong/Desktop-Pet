# CURRENT DECISION STATE

- Updated: `2026-08-14T16:14:16+08:00`
- Project root: `D:\Devs\Live2D`
- Active gate: `Phase 1 / Task 3 installer verification before user license actions`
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
| E3 | The repository baseline is committed and implementation is isolated on a feature branch. | Baseline commit `474edea`; current branch `feature/lanxi-phase1`; no remote publication. |
| E4 | The tested toolchain audit detects Git `2.54.0.windows.1` as installed and meeting the `2.54.0` floor. | `tests\toolchain\Run-ToolchainTests.ps1` PASS and `.local\evidence\toolchain-state.json`. |
| E5 | Unity Hub, Unity Editor `6000.3.11f1`, and Cubism Editor `>=5.3 stable` are absent. | Versioned real audit, requirements SHA-256 `B63F1B6D83C40BC2423DB4343020EA8BE66DDF96145F3014B8695C7966314C36`. |
| E6 | Visual Studio Community 2026 `18.8.2` is installed, but the VC x64 workload was not detected by `vswhere -requires Microsoft.VisualStudio.Component.VC.Tools.x86.x64`. | Read-only uninstall registry and `vswhere` output. This is not a Phase 1 blocker because Phase 1 uses C# P/Invoke only. |
| E7 | Target hardware is i5-12400F, 32GB RAM, GeForce GT 740 4GB, Windows 11 x64. | Local read-only hardware inventory. |
| E8 | C: has about 51.7GB free; D: has about 199.6GB free. | `Get-PSDrive` on 2026-08-14. Large Unity editor files should use D:. |
| E9 | The computer currently has no camera or microphone available for project validation. | Direct user statement. Real hardware validation remains deferred. |
| E10 | Phase decomposition and the detailed Phase 1 plan now exist. | `docs\superpowers\plans\2026-08-14-lanxi-live2d-master-roadmap.md` and `docs\superpowers\plans\2026-08-14-lanxi-phase-1-runtime-prototype.md`. |
| E11 | Task 2 audit and exporter behavior are covered by a dependency-free PowerShell test, including a fresh `powershell -File` default invocation. | Latest test run PASS; `.local` output is ignored and absent from tracked delivery files. |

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

Evidence set `E = {E1..E11}`.

| Hypothesis | Immediate action | Prior | Likelihood `P(E|H)` | Normalized posterior |
|---|---|---:|---:|---:|
| H1 | Stage official Unity/Live2D installers, verify signatures and hashes, then stop for user-controlled license actions. | 0.55 | 0.95 | **92.85%** |
| H2 | Install tools without the signature/evidence gate. | 0.20 | 0.12 | 4.26% |
| H3 | Start formal Lanxi art before Gate 1 runtime evidence. | 0.20 | 0.08 | 2.84% |
| H4 | Activate the Cubism PRO trial now. | 0.05 | 0.005 | 0.04% |

Normalization check: weights are `0.5225`, `0.024`, `0.016`, `0.00025`; total `0.56275`.

**Decision:** H1 is active. H2 violates installer safety and H4 violates the one-time-trial hard constraint.

## Next Checkpoint

1. Complete Task 3's test-first publisher/signature validator.
2. Download installers only from official Unity and Live2D pages into ignored `.local\installers`.
3. Verify valid signatures, allowed publishers, SHA-256, versions, and uninstall paths before execution.
4. Stop for user action at the Unity/Live2D EULA and license checkpoints; do not automate them.

## Update and Eviction Rules

- Update immediately when a verified fact changes, a gate passes/fails, a blocker appears, or the user changes scope.
- Replace contradicted or superseded rows; do not keep both old and new beliefs here.
- Remove details that no longer affect the active gate. Preserve history in Git, plans, specifications, logs, and evidence files.
- Do not import role art details, motion catalogs, long discussion, installer output, or test logs into this file; link the authoritative source instead.
- Recompute posteriors only from current evidence. Record assumptions explicitly and never convert missing evidence into PASS.
