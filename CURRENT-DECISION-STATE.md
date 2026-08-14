# CURRENT DECISION STATE

- Updated: `2026-08-14T20:26:41+08:00`
- Project root: `D:\Devs\Live2D`
- Branch: `feature/lanxi-phase1`
- Verified base HEAD: `4ffafe67a6ff`
- Active gate: `Phase 1 / Task 10 manual matrix and preliminary performance proof`
- State policy: replace stale facts in place; retain only facts that can change the next action.

## Current Objective

Close the remaining manual visual and preliminary performance checks for the official Koharu-based Unity `6000.5.8f1` prototype. Do not begin Lanxi art or rigging until the runtime gate passes.

## Hard Constraints

- Unity 6.5 is the active baseline; Unity 6.3 remains installed but inactive.
- Cubism SDK/Core/sample bytes stay ignored; only provenance, source integration, and the reproducible compatibility patch are tracked.
- Do not inspect, capture, modify, or inject into ChatGPT/Codex UI or content. Window integration is limited to process identity and OS window metadata.
- Do not activate the Cubism PRO trial.

## Decision Evidence

| ID | Current fact | Verifiable evidence |
|---|---|---|
| E1 | Tasks 1-8 passed on Unity `6000.5.8f1`, including D3D11 transparency, frameless overlay, Smart click behavior, content-free window detection, placement, and habitat recovery. | Commits through `4ffafe6`; `.local\evidence\unity-6.5-task8-final.xml` has `31/31` passed; `.local\evidence\unity-6.5-smart-click-matrix.json` is `Passed`. |
| E2 | Official stable URP Cubism `5-r.5` is restored locally with exactly one Koharu prefab. | Package SHA-256 `C9AC920B3A7359DC9EBE4EC0E9AD3C50367D615BDAEBA3FC028141E90D45A0A1`; `docs\third-party\live2d.md`. |
| E3 | Unmodified R5 fails on 6.5 with seven obsolete-API errors; the local patch removes only those editor API incompatibilities while preserving Cubism's integer motion-ID protocol. | `.local\logs\cubism-r5-import-unity-6.5.log`; `third-party-patches\CubismSdkForUnity-5-r.5-unity-6.5.patch`; restore script round-trip returned byte-identical patched files. |
| E4 | Unity 6.5 generated `Phase1Prototype` with one official Koharu model and the desktop bootstrap. | `.local\logs\unity-6.5-task9-build-scene.log` exits `0`; generated scene is tracked while `Assets\Live2D` remains ignored. |
| E5 | The generated scene and native Cubism runtime load under Unity 6.5. | `.local\evidence\unity-6.5-task9-editmode.xml` is `31/31`; `.local\evidence\unity-6.5-task9-playmode.xml` is `1/1`; PlayMode log has no native-plugin load exception. |
| E6 | The deterministic Unity 6.5 Windows x64 build succeeds when the build worker count is constrained to one; the earlier parallel attempt failed transiently in Unity's own `MovedFromExtractor`, and replaying that exact internal command succeeded. | `.local\logs\unity-6.5-task10-build-final.log`; executable SHA-256 `ED6BDA55AD55566D1C4E1AF4498A0907FC2A7545A77A1651D08AC01026F402D3`. |
| E7 | The built prototype starts on D3D11 and reaches all required overlay styles without elevation. | `.local\evidence\phase-1-smoke.json`: `Passed`, startup `4723 ms`, working set `198426624` bytes, style `0x000800A8`, layered/tool-window/topmost all true. |
| E8 | Unity's own camera capture shows the full Koharu model and cannot include desktop or target-window content. | `.local\evidence\phase-1-first-frame.png`; `580 x 1030`; `.local\logs\phase-1-smoke-20260814-124643052.log` identifies Unity `6000.5.8f1`, D3D11, and GeForce GT 740. |

## Unresolved Decision Facts

- Whether real desktop composition with the Koharu build passes the full manual matrix across available monitors and DPI modes; the existing local compositor capture was inconclusive because its test-background coordinates were not aligned on the secondary display.
- Whether the sample holds the 10-minute CPU, working-set, and frame-stability budget.

## Bayesian Next Action

For mutually exclusive actions:

```text
P(H_i | E) = P(E | H_i) P(H_i) / sum_j(P(E | H_j) P(H_j))
```

The values are explicit engineering decision weights, not population measurements. A hard-constraint violation forces posterior probability to zero.

| Hypothesis | Immediate action | Prior | Likelihood | Posterior |
|---|---|---:|---:|---:|
| H1 | Keep Unity 6.5 and finish the manual/performance checks. | 0.97 | 0.99 | **99.97%** |
| H2 | Revert the active baseline to installed Unity 6.3 after the successful 6.5 build/smoke proof. | 0.02 | 0.015 | 0.03% |
| H3 | Skip runtime proof and begin Lanxi art/rigging. | 0.01 | 0 | 0% |

Weights: `0.9603`, `0.0003`, `0`; normalization total `0.9606`.

**Decision:** H1. Unity 6.5 has passed Cubism compile, scene generation, automated tests, Windows build, native loading, camera render, and bounded startup/style smoke checks. Keep 6.3 inactive and finish only the remaining manual/performance evidence.

## Next Checkpoint

1. Run the real-compositor manual matrix using only a dedicated safe background; fix the multi-monitor DPI alignment in the local evidence harness first.
2. Measure 10-minute idle CPU, working set, and frame stability without activating or capturing ChatGPT/Codex.
3. Recompute the Gate 1 decision; begin Lanxi art only if both checks pass.
