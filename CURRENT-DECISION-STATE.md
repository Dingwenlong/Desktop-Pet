# CURRENT DECISION STATE

- Updated: `2026-08-14T18:16:24+08:00`
- Project root: `D:\Devs\Live2D`
- Branch: `feature/lanxi-phase1`
- Active gate: `Phase 1 / Task 7 unlocked-desktop visual and click confirmation`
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
| E7 | Unity 6.5 builds and runs the local D3D11 overlay proof; managed style bits and Smart switching work at runtime. | Build log ends `Build Successful`; EXE SHA-256 `ED6BDA55AD55566D1C4E1AF4498A0907FC2A7545A77A1651D08AC01026F402D3`; `.local\evidence\unity-6.5-task7-final.xml` has `21` passed and `0` failed. Runtime probes observed Interactive `0x00080188`, Passthrough `0x000801A8`, and Smart toggling between them as the cursor entered/left the conservative region. |

## Unresolved Decision Facts

- Whether Cubism SDK for Unity R5 imports and renders its official sample under Unity `6000.5.8f1`.
- Whether unlocked-desktop visual composition is transparent and real clicks pass/land correctly on the current GT 740 driver. The attempted screenshot captured the Windows lock screen, so it is explicitly not PASS evidence.
- Whether the Windows x64 build and bounded smoke matrix pass.
- Exact accepted Cubism SDK R5 package revision, hash, and license files; restore remains closed until Task 9.

## Bayesian Next Action

For mutually exclusive actions, use:

```text
P(H_i | E) = P(E | H_i) P(H_i) / sum_j(P(E | H_j) P(H_j))
```

The values are explicit engineering decision weights, not population measurements. A hard-constraint violation forces posterior probability to zero.

Evidence set: `E = {E1..E7}`.

| Hypothesis | Immediate action | Prior | Likelihood | Posterior |
|---|---|---:|---:|---:|
| H1 | Keep Unity 6.5, commit the verified overlay source, and obtain the missing unlocked-desktop visual/click evidence. | 0.80 | 0.95 | **97.44%** |
| H2 | Install Unity `6000.3.11f1` now despite no evidenced 6.5 failure. | 0.15 | 0.10 | 1.92% |
| H3 | Treat style/build success as full transparency proof and skip the visual gate. | 0.05 | 0.10 | 0.64% |

Weights: `0.760`, `0.015`, `0.005`; normalization total `0.780`.

**Decision:** H1. Unity 6.5 has no demonstrated compatibility failure, so do not install 6.3. Preserve the verified Task 7 implementation, then rerun only the visual/click matrix after the normal desktop is unlocked.

## Next Checkpoint

1. Verify Task 7 delivery hygiene and commit `feat: add transparent desktop overlay policy`.
2. On an unlocked desktop, run the local proof over a safe checkerboard and explicitly check transparency, Passthrough clicks, Interactive clicks, Smart inside/outside, and Alt-Tab behavior.
3. If the visual matrix passes, close Task 7 and continue Task 8. If it fails, capture the exact invariant and diagnose whether it is version-sensitive before installing 6.3.
