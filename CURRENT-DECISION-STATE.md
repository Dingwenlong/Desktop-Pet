# CURRENT DECISION STATE

- Updated: `2026-08-14T19:04:05+08:00`
- Project root: `D:\Devs\Live2D`
- Branch: `feature/lanxi-phase1`
- Active gate: `Phase 1 / Task 8 elastic habitat lifecycle and recovery logic`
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

## Unresolved Decision Facts

- Whether Cubism SDK for Unity R5 imports and renders its official sample under Unity `6000.5.8f1`.
- Whether elastic detach, free-desktop, notice, return, damping, and display-recovery transitions satisfy Task 8 invariants.
- Whether the Windows x64 build and bounded smoke matrix pass.
- Exact accepted Cubism SDK R5 package revision, hash, and license files; restore remains closed until Task 9.

## Bayesian Next Action

For mutually exclusive actions, use:

```text
P(H_i | E) = P(E | H_i) P(H_i) / sum_j(P(E | H_j) P(H_j))
```

The values are explicit engineering decision weights, not population measurements. A hard-constraint violation forces posterior probability to zero.

Evidence set: `E = {E1..E8}`.

| Hypothesis | Immediate action | Prior | Likelihood | Posterior |
|---|---|---:|---:|---:|
| H1 | Keep Unity 6.5, commit the verified overlay repair, and implement Task 8 from failing pure-logic tests. | 0.90 | 0.99 | **99.33%** |
| H2 | Install Unity `6000.3.11f1` now despite the completed 6.5 overlay gate. | 0.08 | 0.05 | 0.45% |
| H3 | Skip Task 8 lifecycle invariants and jump directly to Cubism restore. | 0.02 | 0.10 | 0.22% |

Weights: `0.891`, `0.004`, `0.002`; normalization total `0.897`.

**Decision:** H1. Task 7 is closed on Unity 6.5. Do not install 6.3; continue with the deterministic Task 8 habitat lifecycle before restoring Cubism in Task 9.

## Next Checkpoint

1. Verify Task 7 repair delivery hygiene and commit `fix: preserve transparent overlay alpha`.
2. Write failing Task 8 state-machine and critically damped follower tests.
3. Keep Cubism restore closed until Task 8 passes; install Unity 6.3 only for a later evidenced version-sensitive incompatibility.
