# Lanxi Live2D Desktop Companion

## Purpose

This repository contains the source and delivery controls for the quality-first Lanxi Live2D desktop companion. The first active gate proves the Unity, Cubism, and Windows transparent-overlay runtime before formal Lanxi art or rigging begins.

## Privacy Boundary

Lanxi is an external desktop application. It must not modify ChatGPT/Codex, inspect chat content or UI structure, capture those windows, or intercept their traffic. Window integration is limited to process identity, bounds, visibility, focus, display, and DPI. Future state, camera, microphone, and computer-audio inputs are local-only and opt-in.

## Prerequisites

- Windows 11 x64.
- Git and Windows PowerShell 5.1.
- Unity Hub with Unity `6000.5.8f1`. Unity `6000.3.11f1` is installed only as an inactive fallback.
- Live2D Cubism 5 Editor stable and Cubism 5 SDK for Unity R5, installed or restored only after the user accepts the applicable terms.

The Cubism PRO trial must remain inactive until the layered Lanxi art is approved and formal rigging is ready to start.

## Restore Toolchain

Run the read-only audit after Task 2 creates it:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\scripts\toolchain\Export-LanxiToolchainState.ps1
```

Generated state belongs under `.local\evidence` and is intentionally untracked. Installation requires official download sources, valid Authenticode signatures, SHA-256 evidence, authoritative post-install reread, and user-controlled EULA, account, and license actions.

## Restore Cubism SDK

The proprietary Cubism SDK package, Core binaries, and official sample assets are not stored in Git.

1. Accept the official Live2D SDK terms.
2. Place the verified R5 Unity package at `.local\sdk\CubismSdkForUnity-5-r.5.unitypackage`.
3. Import the package into `src\LanxiDesktop`.
4. Apply the audited Unity 6.5 compatibility with `powershell -NoProfile -ExecutionPolicy Bypass -File .\scripts\restore\Apply-CubismUnity65Compatibility.ps1`.
5. Confirm `src\LanxiDesktop\Assets\Live2D` remains ignored.

Package identity, hashes, notices, compatibility scope, and the accepted restore path are recorded in `docs\third-party\live2d.md`.

## Run Tests

PowerShell toolchain tests:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\tests\toolchain\Run-ToolchainTests.ps1
```

Unity EditMode and PlayMode batch commands are defined in `docs\superpowers\plans\2026-08-14-lanxi-phase-1-runtime-prototype.md` after the Unity project exists.

Safe-verification script contracts:

```powershell
Get-ChildItem .\tests\verification\*.ps1 | ForEach-Object {
  powershell -NoProfile -ExecutionPolicy Bypass -File $_.FullName
  if ($LASTEXITCODE -ne 0) { throw "Verification contract failed: $($_.Name)" }
}
```

## Temporary Runtime Verification Options

The built prototype accepts two session-only verification overrides:

- `--lanxi-target-process=<process-name>` replaces the production target allowlist for that process launch.
- `--lanxi-mode=Interactive|FullClickThrough|Smart` selects the interaction policy; `FullClickThrough` maps to the internal passthrough mode.
- `--lanxi-vsync=<0-4>` and `--lanxi-target-fps=<30-120>` are paired, session-only frame-pacing overrides for diagnostics.

`--lanxi-metrics` additionally writes one `LANXI_METRICS` frame window per second. The paired frame-pacing options are rejected unless metrics and the safe target are both present. These values are not persisted. Duplicate, malformed, and unknown `--lanxi-*` options fail before any window style is changed. `--lanxi-capture-frame=<absolute-path>` remains reserved for the bounded camera-only smoke capture.

## Build Prototype

The deterministic Windows x64 builder writes only to `artifacts\phase-1`, which remains untracked. The one-worker flags avoid an observed transient Unity 6.5 `MovedFromExtractor` race during a clean player build.

```powershell
& 'C:\Program Files\Unity\Hub\Editor\6000.5.8f1\Editor\Unity.exe' `
  -batchmode -nographics -accept-apiupdate `
  -job-worker-count 1 -background-job-worker-count 1 `
  -projectPath 'D:\Devs\Live2D\src\LanxiDesktop' `
  -executeMethod Lanxi.Editor.WindowsPrototypeBuilder.Build `
  -logFile 'D:\Devs\Live2D\.local\logs\unity-6.5-phase1-build.log' -quit
```

Run the bounded smoke check after building. Its screenshot is exported by Unity from the pet camera and cannot contain content behind the transparent window.

```powershell
powershell -NoProfile -ExecutionPolicy Bypass `
  -File .\scripts\verification\Test-LanxiPhase1Prototype.ps1 `
  -ExecutablePath .\artifacts\phase-1\LanxiPrototype.exe
```

The smoke script defaults to the deliberately absent `LanxiPhase1TargetMissing` process. It does not enumerate or capture real application windows.

Run the scripted desktop matrix against the uniquely named local checkerboard target:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass `
  -File .\scripts\verification\Test-LanxiPhase1ManualMatrix.ps1 `
  -ExecutablePath .\artifacts\phase-1\LanxiPrototype.exe
```

Run the only performance command that can close the Phase 1 budget gate:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass `
  -File .\scripts\verification\Test-LanxiPhase1Performance.ps1 `
  -ExecutablePath .\artifacts\phase-1\LanxiPrototype.exe `
  -DurationSeconds 600
```

A shorter value from 15 through 599 seconds is a diagnostic canary and is always recorded as `Canary`, never `Passed`.

Run the diagnostic frame-pacing matrix separately:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass `
  -File .\scripts\verification\Test-LanxiPhase1PacingMatrix.ps1 `
  -ExecutablePath .\artifacts\phase-1\LanxiPrototype.exe `
  -DurationSeconds 20
```

The performance harness explicitly pins Unity to `-screen-quality Ultra` for every diagnostic launch and rejects evidence unless `LANXI_CONFIG` reports effective quality exactly `Ultra`. Each performance evidence file records the resolved executable's SHA-256; the matrix requires every child case to match its single executable hash and records that hash at the matrix root. These diagnostic-only controls cannot close Gate 1 and do not change Unity or frame-pacing production defaults. If no case qualifies, the matrix records no selected candidate and stops without guessing or switching targets.

The manual and performance scripts compile and control only `.local\tools\LanxiPhase1Target.exe`, verify its executable path and PID before mutation, prefer the secondary display, and clean up only exact owned processes. Manual captures are accepted only after the local cyan checkerboard and rendered pet are both visible.

## Local Evidence

Installers, SDK packages, Unity generated folders, logs, screenshots, smoke-test output, and performance evidence stay under `.local` or `artifacts`. Key Phase 1 outputs are `.local\evidence\phase-1-smoke.json`, `.local\evidence\phase-1-manual.json`, `.local\evidence\phase-1-performance.json`, `.local\evidence\phase-1-pacing-matrix.json`, and the Unity test XML files. Do not copy generated evidence into source or delivery documentation. `CURRENT-DECISION-STATE.md` retains only the minimum verified facts required for the active decision.

## Licenses

Unity and Live2D eligibility, account selection, agreements, trial activation, and purchases are user decisions. Automation must not accept terms, create accounts, choose a legal identity, activate Cubism PRO, or perform purchases. Third-party notices are recorded without redistributing proprietary installers or SDK/Core bytes.
