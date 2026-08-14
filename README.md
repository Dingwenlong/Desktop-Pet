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
  -ExecutablePath .\artifacts\phase-1\LanxiPrototype.exe `
  -TargetProcessNames ChatGPT,Codex
```

## Local Evidence

Installers, SDK packages, Unity generated folders, logs, screenshots, smoke-test output, and performance evidence stay under `.local` or `artifacts`. Do not copy them into source or delivery documentation. `CURRENT-DECISION-STATE.md` retains only the minimum verified facts required for the active decision.

## Licenses

Unity and Live2D eligibility, account selection, agreements, trial activation, and purchases are user decisions. Automation must not accept terms, create accounts, choose a legal identity, activate Cubism PRO, or perform purchases. Third-party notices are recorded without redistributing proprietary installers or SDK/Core bytes.
