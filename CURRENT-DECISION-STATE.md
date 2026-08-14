# CURRENT DECISION STATE

- Updated: `2026-08-14T19:14:57+08:00`
- Project root: `D:\Devs\Live2D`
- Branch: `feature/lanxi-phase1`
- Active gate: `Phase 1 / Task 9 local Cubism R5 restore and official sample scene`
- State policy: replace stale facts in place; keep only facts that can change the next action.

## Current Objective

Prove that Unity `6000.5.8f1` can support the Phase 1 Cubism/Win32 desktop-companion prototype on this computer. Install the Live2D-tested fallback Unity `6000.3.11f1` only after a concrete version-sensitive failure.

## Hard Constraints

- Unity is selected; Electron is closed. Quality-first full-body Lanxi remains the final goal.
- Phase 1 uses an official Live2D sample only; do not activate the one-time Cubism PRO trial.
- Do not modify ChatGPT/Codex, read chat content/UI, capture it, or intercept traffic.
- Every Unity invocation must explicitly target `D:\Devs\Live2D\src\LanxiDesktop`.
- Keep installers, SDK/Core bytes, `Library`, builds, logs, evidence, credentials, and backups out of Git.
- Treat `6000.5.8f1` as provisional until Cubism import/render, D3D11 transparency, Windows x64 build, and bounded smoke gates pass.

## Decision Evidence

| ID | Current fact | Verifiable evidence |
|---|---|---|
| E1 | The approved Unity/Live2D design and Phase 1 plan are fixed. | `docs\superpowers\specs\2026-08-14-lanxi-live2d-unity-design.md`; normalized SHA-256 `2B8BB543DE93FD7EC7B8A9F9930312A5E75134BD7B4BFC31C3BED255D67952A6`; Phase 1 plan in `docs\superpowers\plans`. |
| E2 | Required local tools are present: Git `2.54.0.windows.1`, Unity Hub `3.20.1`, Unity `6000.5.8f1`, Windows Standalone Support, and Cubism Editor `5.3.03` in FREE mode. | `tests\toolchain\Run-ToolchainTests.ps1` PASS; `.local\evidence\toolchain-state.json`; user confirmed FREE with no PRO trial. |
| E3 | Unity 6.5 created the Universal 2D project successfully and initialized D3D11 on the GeForce GT 740. | `src\LanxiDesktop\ProjectSettings\ProjectVersion.txt`; URP `17.6.0` in `Packages\manifest.json`; `.local\logs\unity-6.5-create-lanxi.log` ends with return code `0`. |
| E4 | The reproducible desktop-project contract is green on Unity 6.5: Linear, background execution, windowed Win64, Mono, D3D11 only, and BitBlt swapchain. | `.local\evidence\unity-6.5-task4-green.xml`: `2` passed, `0` failed; setup log reports successful self-verification. |
| E5 | Target-window selection and live Win32 enumeration use content-free metadata only. | `.local\evidence\unity-6.5-task6-final.xml`: `13` passed, `0` failed; `.local\logs\window-audit-20260814-095739.log` contains only allowed process name, bounds, visibility, minimized/foreground state, and DPI, and its forbidden-field/schema checks passed. |
| E6 | Live2D publishes Unity `6000.3.11f1` as an R5 development environment; this is fallback evidence, not proof that 6.5 is incompatible. | Official Cubism Unity Components R5 development-environment listing recorded in `docs\third-party\live2d.md`. |
| E7 | Unity 6.5 builds and runs the repaired D3D11 overlay with SDR alpha processing and frameless Win32 styles. | Rebuild log ends `Build Successful`; `.local\evidence\unity-6.5-task7-alpha-chrome-green.xml` has `23` passed and `0` failed; `UniversalRP.asset` has HDR off and Alpha Processing on. |
| E8 | Unlocked-desktop visual composition and real Smart click behavior pass on the GT 740 without capturing the full desktop. | `.local\evidence\unity-6.5-overlay-repaired-first-frame.png` shows the safe target label through the transparent region with opaque cyan proof content and no title bar. `.local\evidence\unity-6.5-smart-click-matrix.json` is `Passed`: outside style `0x000800A8` hit only the safe target and incremented it once; inside style `0x00080088` hit Unity and left the target count at one; cursor restoration is true. |
| E9 | Task 8 habitat transitions and critically damped physical-pixel following are deterministic under bounded frame steps. | `.local\evidence\unity-6.5-task8-final.xml` has `31` passed and `0` failed, including continuous detach timing, flicker guards, ordered return states, monotonic no-overshoot following, 500ms stall clamping, and work-area-diagonal recovery snap. |

## Unresolved Decision Facts

- Whether Cubism SDK for Unity R5 imports and renders its official sample under Unity `6000.5.8f1`.
- Whether the Windows x64 build and bounded smoke matrix pass.
- Exact accepted Cubism SDK R5 package revision, hash, and license files; restore remains closed until Task 9.

## Bayesian Next Action

For mutually exclusive actions, use:

```text
P(H_i | E) = P(E | H_i) P(H_i) / sum_j(P(E | H_j) P(H_j))
```

The values are explicit engineering decision weights, not population measurements. A hard-constraint violation forces posterior probability to zero.

Evidence set: `E = {E1..E9}`.

| Hypothesis | Immediate action | Prior | Likelihood | Posterior |
|---|---|---:|---:|---:|
| H1 | Keep Unity 6.5, commit Task 8, and restore the exact official Cubism R5 sample locally for Task 9. | 0.92 | 0.95 | **99.32%** |
| H2 | Install Unity `6000.3.11f1` before attempting the official R5 sample on 6.5. | 0.06 | 0.10 | 0.68% |
| H3 | Skip the official sample compatibility gate and begin Lanxi model production. | 0.02 | 0 | 0% |

Weights: `0.874`, `0.006`, `0`; normalization total `0.880`.

**Decision:** H1. Tasks 7 and 8 are closed on Unity 6.5. Do not install 6.3; test the exact official Cubism R5 sample on 6.5 before any fallback decision or Lanxi model work.

## Next Checkpoint

1. Verify Task 8 delivery hygiene and commit `feat: add elastic habitat lifecycle`.
2. Resolve the exact official Cubism R5 package, license files, and checksum into `.local` only, then import without activating Cubism PRO.
3. Generate and test the single official sample scene under Unity 6.5; install Unity 6.3 only for an evidenced version-sensitive failure.
