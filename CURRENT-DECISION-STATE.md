# CURRENT DECISION STATE

- Updated: `2026-08-14T17:31:12+08:00`
- Project root: `D:\Devs\Live2D`
- Active gate: `Phase 1 / Task 3 close provisional Unity 6.5 toolchain evidence`
- State policy: replace stale facts in place; do not append a diary.

## Current Objective

Produce verifiable Phase 1 evidence that provisional Unity `6000.5.8f1`, Cubism R5, and a Win32 transparent desktop overlay are viable on this computer; fall back to Live2D-tested Unity `6000.3.11f1` on a version-sensitive failure before formal Lanxi art or Cubism PRO activation.

## Hard Constraints

- Follow the approved Unity design; Electron is closed.
- Quality-first full-body Lanxi remains the end goal, but only Phase 1 is active now.
- Do not modify ChatGPT/Codex, read chat content/UI, capture it, or intercept its traffic.
- Status and future sensory/audio inputs remain local-only and opt-in.
- Do not activate the one-time Cubism PRO trial before approved layered art is ready for formal rigging.
- The user must personally accept EULAs, select license eligibility, sign in, and approve any purchase.
- System-sensitive writes require validated candidates, recoverable state, authoritative reread, independent smoke test, and rollback on failure.
- Every Unity invocation must use an explicit project path under `D:\Devs\Live2D\src\LanxiDesktop`; never let the repository root become a Unity project.
- Unity `6000.5.8f1` remains provisional until the URP, Cubism R5, transparency, Windows build, and bounded smoke matrix passes; a bare Editor launch is insufficient.
- Do not commit installers, SDK/Core bytes, Unity generated folders, logs, local evidence, backups, credentials, or internal content.

## Verified Decision Evidence

| ID | Current fact | Evidence |
|---|---|---|
| E1 | The full Unity/Live2D design was explicitly approved. | User confirmation on 2026-08-14. |
| E2 | Approved design snapshot exists and is stable. | `C:\Users\jimmy\Documents\Codex\2026-08-14\project-delivery-hub-plugin-project-delivery\outputs\2026-08-14-lanxi-live2d-unity-design.md`; SHA-256 `4EB7B83FCED7701AFD68DF4561B36C43A349128B0A5848C267FB347B0AA3F28E`. |
| E3 | The repository baseline is committed and implementation is isolated on a feature branch. | Baseline commit `474edea`; current branch `feature/lanxi-phase1`; no remote publication. |
| E4 | The tested toolchain audit detects Git `2.54.0.windows.1` as installed and meeting the `2.54.0` floor. | `tests\toolchain\Run-ToolchainTests.ps1` PASS and `.local\evidence\toolchain-state.json`. |
| E5 | A fresh-process audit detects Git, Unity Hub `3.20.1`, provisional exact Unity Editor `6000.5.8f1`, and Cubism Editor `5.3.03` as installed and meeting the active policy. | `.local\evidence\toolchain-state.json`; requirements SHA-256 `581E2C7903CFC8B18EA8323077396B7048E545056946D2F04A2B10BF421894D9`. |
| E6 | Visual Studio Community 2026 `18.8.2` is installed, but the VC x64 workload was not detected by `vswhere -requires Microsoft.VisualStudio.Component.VC.Tools.x86.x64`. | Read-only uninstall registry and `vswhere` output. This is not a Phase 1 blocker because Phase 1 uses C# P/Invoke only. |
| E7 | Target hardware is i5-12400F, 32GB RAM, GeForce GT 740 4GB, Windows 11 x64. | Local read-only hardware inventory. |
| E8 | C: has 33.4GB free, D: 199.0GB, and E: 178.3GB after Unity installation. | `Get-PSDrive` at 2026-08-14T17:31:12+08:00. Project source, caches, builds, and evidence remain rooted on D:. |
| E9 | The computer currently has no camera or microphone available for project validation. | Direct user statement. Real hardware validation remains deferred. |
| E10 | Phase decomposition and the detailed Phase 1 plan now exist. | `docs\superpowers\plans\2026-08-14-lanxi-live2d-master-roadmap.md` and `docs\superpowers\plans\2026-08-14-lanxi-phase-1-runtime-prototype.md`. |
| E11 | Tool discovery plus installer signature/publisher policy are covered by dependency-free PowerShell tests, including a fresh `powershell -File` invocation and a real signed Windows executable. | Latest `tests\toolchain\Run-ToolchainTests.ps1` run PASS. |
| E12 | Unity Hub `3.20.1` is installed at `E:\Devs\Unity Hub`, its executable signature is valid, and its exact registry uninstall command is known. | `.local\evidence\installed-state-partial.json`. |
| E13 | Unity Editor `6000.3.11f1` remains available from Unity's official release archive. The latest stable Cubism Editor release listed by Live2D is `5.3.03`. | Official Unity and Live2D release pages checked on 2026-08-14. |
| E14 | Cubism Editor `5.3.03` is installed at `E:\Devs\Live2D Cubism 5.3`; the installed executable signature and uninstall command are verified. The user confirmed first launch as FREE and no PRO trial activation. | `.local\evidence\installed-state-partial.json`. |
| E15 | No matching Unity Hub, target Unity Editor, or Cubism Editor installation or uninstall registry entry existed before installation. | `.local\evidence\preinstall-inventory.json`. |
| E16 | User chose to trial installed Unity `6000.5.8f1` before installing the 6.3 fallback. Its executable is Authenticode-valid; Windows Standalone Support is present; WebGL is extra and non-blocking; no installer process remains. | `.local\evidence\unity-editor-6000.5.8f1.json`. |
| E17 | The audit distinguishes exact version pins from minimum floors. The active Editor policy is exact `6000.5.8f1`, Cubism uses minimum `5.3.0`, and `6000.3.11f1` is recorded as fallback. | Version-policy red/green tests PASS and `config\toolchain.requirements.json`. |
| E18 | A bounded batch launch exited `0`, initialized engine `6000.5.8f1`, and ultimately connected to the licensing client. An omitted project path initially generated a Unity project at repository root; all six generated directories were moved recoverably under ignored `.local\quarantine`, and the root is clean again. | `.local\evidence\unity-editor-6000.5.8f1.json` and Git status. |

## Unresolved Facts That Can Change the Decision

- Whether this computer has previously consumed the one-time Cubism PRO trial.
- User eligibility and chosen tier for Unity; no legal identity is inferred.
- Whether the user selected Unity Personal or another eligible plan; no account or organization data is inspected.
- Exact Cubism SDK R5 package revision, signer/package hash, and license filenames; Task 9 remains closed.
- Whether Unity `6000.5.8f1` can create the pinned URP project and compile the deterministic test assemblies.
- Whether Cubism R5 imports and renders its legal sample correctly on Unity `6000.5.8f1`; Live2D publishes `6000.3.11f1` as its tested LTS environment.
- Whether Unity 6.5 URP/D3D11 transparency works correctly with the current GT 740 driver.
- Whether later real-time vocal separation meets quality/performance goals; it is outside Phase 1.

## Bayesian Next-Action Decision

For mutually exclusive immediate actions `H_i`, use:

```text
P(H_i | E) = P(E | H_i) P(H_i) / sum_j(P(E | H_j) P(H_j))
```

The priors and likelihoods below are explicit expert decision weights, not measured population statistics. A hard-constraint violation forces an action's posterior to zero regardless of score.

Evidence set `E = {E1..E18}`.

| Hypothesis | Immediate action | Prior | Likelihood `P(E|H)` | Normalized posterior |
|---|---|---:|---:|---:|
| H1 | Close Task 3 evidence, then initialize the explicit Unity 6.5 URP project and run the next version-sensitive gates. | 0.75 | 0.96 | **95.49%** |
| H2 | Install fallback `6000.3.11f1` immediately despite the user's request to test 6.5 first. | 0.15 | 0.20 | 3.98% |
| H3 | Treat the bare Editor launch as full Cubism/overlay compatibility and skip the remaining gates. | 0.08 | 0.05 | 0.53% |
| H4 | Activate Cubism PRO or begin formal art before Gate 1. | 0.02 | 0 | 0% |

Normalization check: weights are `0.72`, `0.03`, `0.004`, `0`; total `0.754`.

**Decision:** H1 is active. The fallback is deferred until a concrete compatibility failure, matching the user's instruction.

## Next Checkpoint

1. Run the complete Task 3 verification set and commit only tracked source/provenance files; keep installers, evidence, Unity caches, and quarantine ignored.
2. Initialize `D:\Devs\Live2D\src\LanxiDesktop` explicitly with Unity `6000.5.8f1` and URP; never invoke Unity without `-projectPath` or `-createProject` targeting that directory.
3. Run Task 4 compile/settings tests. Continue the 6.5 trial through Cubism R5 import/sample render, transparency, Windows build, and smoke gates.
4. Install `6000.3.11f1` only if a failure is evidenced as version-sensitive or if the 6.5 compatibility matrix fails.

## Update and Eviction Rules

- Update immediately when a verified fact changes, a gate passes/fails, a blocker appears, or the user changes scope.
- Replace contradicted or superseded rows; do not keep both old and new beliefs here.
- Remove details that no longer affect the active gate. Preserve history in Git, plans, specifications, logs, and evidence files.
- Do not import role art details, motion catalogs, long discussion, installer output, or test logs into this file; link the authoritative source instead.
- Recompute posteriors only from current evidence. Record assumptions explicitly and never convert missing evidence into PASS.
