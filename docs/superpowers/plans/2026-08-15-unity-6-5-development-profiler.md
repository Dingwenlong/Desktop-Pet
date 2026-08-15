# Unity 6.5 Development Player Profiling Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Build and run a bounded, privacy-safe Unity 6.5 Development Player profile that attributes the unresolved CPU/frame-time cost without changing production quality, pacing, Unity version, art, or Gate 1 status.

**Architecture:** Add a development-only runtime profiling path behind a fail-closed `--lanxi-profile` option, stable custom `ProfilerMarker` scopes around Lanxi-owned work, and `ProfilerRecorder` sampling for Unity main-loop/wait/GC metrics. Build to a separate development artifact, run two fixed 30-second safe scenarios (`target-present` and `target-missing`), bind all evidence to the executable SHA-256, and select one mutually exclusive next diagnostic boundary from measured ratios. Unity documents that Development builds enable the Profiler and that `ProfilerRecorder` is available in Player builds; this plan deliberately excludes automatic Editor attachment and deep profiling to keep overhead bounded.

**Tech Stack:** Unity `6000.5.8f1`, C#/.NET Standard Unity runtime, `Unity.Profiling.ProfilerMarker`, `Unity.Profiling.ProfilerRecorder`, NUnit EditMode/PlayMode tests, Windows PowerShell 5.1, Win32 safe-target harness.

## Global Constraints

- Work in an isolated worktree created with `superpowers:using-git-worktrees`; start from accepted diagnostic HEAD `b8326b19f1a85f220b1652bd5628fddd2ebdac01` or its clean descendant.
- Active Unity is `6000.5.8f1`; Unity `6000.3.11f1` remains an inactive fallback and must not be installed, activated, or selected in this plan.
- Retain `Ultra`, the 420 x 640 render window, D3D11, current Koharu model, textures, physics, and render fidelity.
- Full Gate 1 limits remain working set `<=600 MB`, average CPU `<=5%`, aggregate FPS `>=29`, and at least `95%` of one-second windows at `>=27` frames.
- This plan is diagnostic only. It must not change production vSync/target-FPS defaults, run a 60-second canary, run the 600-second full gate, mark Gate 1 passed, or push a beta branch/tag.
- Profiling is accepted only with `--lanxi-metrics`, `--lanxi-profile`, `FullClickThrough`, and exactly one safe target name: `LanxiPhase1Target` or `LanxiPhase1TargetMissing`.
- Verification may create/control only `LanxiPhase1Target` and exact owned PIDs. It must not enumerate titles, capture, inspect, or mutate ChatGPT/Codex.
- The Development Player must build to `artifacts/phase-1-development/LanxiPrototypeDevelopment.exe`; the production artifact under `artifacts/phase-1` must not be overwritten.
- Development build options are exactly `BuildOptions.CleanBuildCache | BuildOptions.Development`; do not add `ConnectWithProfiler`, `EnableDeepProfilingSupport`, `WaitForPlayerConnection`, or `AllowDebugging`.
- Profile exactly two scenarios for `30` seconds each and discard the first `5` one-second profile samples and first `5` external CPU samples.
- Every child and root profiling JSON must record the Development Player SHA-256; any missing/mismatched hash, non-`Ultra` quality, invalid recorder, log parse error, cleanup error, or owned-process residue is an infrastructure failure, not a performance result.
- Cubism SDK/Core/Koharu bytes and `.local` evidence remain untracked. Koharu remains proof content, not Lanxi production art.
- Do not activate Cubism PRO or start Lanxi art, rigging, or production assets until Gate 1 passes.
- Use `apply_patch` for tracked edits; do not create `.bak`, `.before_*`, or timestamp backup files.
- Commits use `Dingwenlong <1928684991@qq.com>`. Do not configure a remote or push in this plan.

## Current Evidence Boundary

- Final decision-valid matrix: `.local/evidence/phase-1-pacing-matrix.json`, generated `2026-08-15T12:38:18.5540357Z`.
- Tested production artifact SHA-256: `ED6BDA55AD55566D1C4E1AF4498A0907FC2A7545A77A1651D08AC01026F402D3`.
- All six final cases were exact `Ultra` and hash-bound; `selectedCandidate=null`.
- The earlier pre-move `Low` run is invalid for controlled comparison and must not be reused or cited as a stationary-`MoveTo` delta.
- Desktop behavior remains `14/14`; EditMode is `75/75`; PlayMode is `1/1`; exact owned-process residue is zero.

---

### Task 1: Add a fail-closed Development Player profile option

**Files:**
- Modify: `src/LanxiDesktop/Assets/Lanxi/Prototype/PrototypeRuntimeOptions.cs`
- Modify: `src/LanxiDesktop/Assets/Lanxi/Prototype/PrototypeBootstrap.cs`
- Modify: `src/LanxiDesktop/Assets/Lanxi/Tests/EditMode/PrototypeRuntimeOptionsTests.cs`
- Modify: `src/LanxiDesktop/Assets/Lanxi/Tests/EditMode/ProjectContractTests.cs`

**Interfaces:**
- Produces: `PrototypeRuntimeOptions.EnableProfiler : bool`.
- Produces: `PrototypeProfilerPolicy.EnsureDevelopmentPlayer(bool requested, bool isDebugBuild) : void` in `PrototypeRuntimeOptions.cs`.
- Consumes later: Task 3 enables recorder creation only when `EnableProfiler` is true.

- [ ] **Step 1: Write failing parser and build-kind tests**

Add these tests to `PrototypeRuntimeOptionsTests.cs`:

```csharp
[TestCase("LanxiPhase1Target")]
[TestCase("LanxiPhase1TargetMissing")]
public void ParseAcceptsProfilerOnlyForSafeMetricsTarget(string target)
{
    var options = PrototypeRuntimeOptions.Parse(new[]
    {
        "LanxiPrototypeDevelopment.exe",
        $"--lanxi-target-process={target}",
        "--lanxi-mode=FullClickThrough",
        "--lanxi-metrics",
        "--lanxi-profile"
    });

    Assert.That(options.EnableProfiler, Is.True);
    Assert.That(options.FramePacingOverride.HasValue, Is.False);
    Assert.That(options.TargetProcessNames, Is.EqualTo(new[] { target }));
}

[TestCase("ChatGPT")]
[TestCase("Codex")]
[TestCase("OtherProcess")]
public void ParseRejectsProfilerForNonSafeTarget(string target)
{
    Assert.Throws<ArgumentException>(() =>
        PrototypeRuntimeOptions.Parse(new[]
        {
            "LanxiPrototypeDevelopment.exe",
            $"--lanxi-target-process={target}",
            "--lanxi-metrics",
            "--lanxi-profile"
        }));
}

[Test]
public void ParseRejectsProfilerWithoutMetrics()
{
    Assert.Throws<ArgumentException>(() =>
        PrototypeRuntimeOptions.Parse(new[]
        {
            "LanxiPrototypeDevelopment.exe",
            "--lanxi-target-process=LanxiPhase1Target",
            "--lanxi-profile"
        }));
}

[Test]
public void ParseRejectsProfilerWithPacingOverride()
{
    Assert.Throws<ArgumentException>(() =>
        PrototypeRuntimeOptions.Parse(new[]
        {
            "LanxiPrototypeDevelopment.exe",
            "--lanxi-target-process=LanxiPhase1Target",
            "--lanxi-metrics",
            "--lanxi-profile",
            "--lanxi-vsync=0",
            "--lanxi-target-fps=60"
        }));
}

[Test]
public void ProfilerPolicyRejectsReleasePlayer()
{
    Assert.Throws<InvalidOperationException>(() =>
        PrototypeProfilerPolicy.EnsureDevelopmentPlayer(true, false));
    Assert.DoesNotThrow(() =>
        PrototypeProfilerPolicy.EnsureDevelopmentPlayer(true, true));
    Assert.DoesNotThrow(() =>
        PrototypeProfilerPolicy.EnsureDevelopmentPlayer(false, false));
}
```

Extend the duplicate-option test with:

```csharp
[TestCase("--lanxi-profile", "--lanxi-profile")]
```

In `ProjectContractTests.cs`, add a source contract asserting `PrototypeBootstrap.cs` calls:

```text
PrototypeProfilerPolicy.EnsureDevelopmentPlayer(
options.EnableProfiler,
Debug.isDebugBuild)
```

before `new Win32WindowSystem()`.

- [ ] **Step 2: Run targeted EditMode and verify RED**

Run Unity `6000.5.8f1` EditMode without `-quit`, filtered to `Lanxi.Tests.EditMode.PrototypeRuntimeOptionsTests`, with results/logs under:

```text
.local/evidence/unity-6.5-profiler-options-red.xml
.local/logs/unity-6.5-profiler-options-red.log
```

Expected: compilation fails only because `EnableProfiler` and `PrototypeProfilerPolicy` do not exist.

- [ ] **Step 3: Implement the exact parser boundary**

In `PrototypeRuntimeOptions.cs`:

```csharp
public static class PrototypeProfilerPolicy
{
    public static void EnsureDevelopmentPlayer(
        bool requested,
        bool isDebugBuild)
    {
        if (requested && !isDebugBuild)
        {
            throw new InvalidOperationException(
                "Profiler mode requires a Development Player.");
        }
    }
}
```

Add `bool enableProfiler` to the constructor and expose:

```csharp
public bool EnableProfiler { get; }
```

Parse `--lanxi-profile` once, then validate after pacing pairing:

```csharp
var safeTarget = targets.Length == 1 &&
    (targets[0].Equals(
         "LanxiPhase1Target",
         StringComparison.OrdinalIgnoreCase) ||
     targets[0].Equals(
         "LanxiPhase1TargetMissing",
         StringComparison.OrdinalIgnoreCase));
if (profile && (!metrics || !safeTarget))
{
    throw new ArgumentException(
        "Profiler mode requires metrics and a safe target.",
        nameof(arguments));
}
if (profile && framePacingOverride.HasValue)
{
    throw new ArgumentException(
        "Profiler mode must use production frame pacing defaults.",
        nameof(arguments));
}
```

Reuse the single `safeTarget` value for the existing pacing validation rather than duplicating the safe-name expression.

In `PrototypeBootstrap.Awake`, immediately after the `Application.isEditor` return and before any quality, Win32, or overlay mutation, call:

```csharp
PrototypeProfilerPolicy.EnsureDevelopmentPlayer(
    options.EnableProfiler,
    Debug.isDebugBuild);
```

- [ ] **Step 4: Run targeted and full EditMode GREEN**

Run the targeted filter, then the full EditMode suite. Require captured Unity exit code `0`, XML `failed=0`, `inconclusive=0`, and no compile errors. Use:

```text
.local/evidence/unity-6.5-profiler-options-green.xml
.local/logs/unity-6.5-profiler-options-green.log
```

- [ ] **Step 5: Commit Task 1**

```powershell
git add -- `
  src/LanxiDesktop/Assets/Lanxi/Prototype/PrototypeRuntimeOptions.cs `
  src/LanxiDesktop/Assets/Lanxi/Prototype/PrototypeBootstrap.cs `
  src/LanxiDesktop/Assets/Lanxi/Tests/EditMode/PrototypeRuntimeOptionsTests.cs `
  src/LanxiDesktop/Assets/Lanxi/Tests/EditMode/ProjectContractTests.cs
git commit -m "feat: add safe development profiler option"
```

---

### Task 2: Add a separate Development Player builder

**Files:**
- Create: `src/LanxiDesktop/Assets/Lanxi/Editor/WindowsPrototypeDevelopmentBuilder.cs`
- Create: `src/LanxiDesktop/Assets/Lanxi/Editor/WindowsPrototypeDevelopmentBuilder.cs.meta`
- Create: `src/LanxiDesktop/Assets/Lanxi/Tests/EditMode/WindowsPrototypeDevelopmentBuilderTests.cs`
- Create: `src/LanxiDesktop/Assets/Lanxi/Tests/EditMode/WindowsPrototypeDevelopmentBuilderTests.cs.meta`

**Interfaces:**
- Produces: `WindowsPrototypeDevelopmentBuilder.Build()` editor entry point.
- Produces: `Options`, `Target`, `ScenePaths`, and `ResolveOutputPath()` for contract tests.
- Produces artifact: `artifacts/phase-1-development/LanxiPrototypeDevelopment.exe`.

- [ ] **Step 1: Write the failing builder contract**

Create `WindowsPrototypeDevelopmentBuilderTests.cs`:

```csharp
using System;
using Lanxi.Editor;
using NUnit.Framework;
using UnityEditor;

namespace Lanxi.Tests.EditMode
{
    public sealed class WindowsPrototypeDevelopmentBuilderTests
    {
        [Test]
        public void DevelopmentBuildIsSeparateAndBounded()
        {
            Assert.That(
                WindowsPrototypeDevelopmentBuilder.Target,
                Is.EqualTo(BuildTarget.StandaloneWindows64));
            Assert.That(
                WindowsPrototypeDevelopmentBuilder.Options,
                Is.EqualTo(
                    BuildOptions.CleanBuildCache |
                    BuildOptions.Development));
            Assert.That(
                WindowsPrototypeDevelopmentBuilder.Options &
                    BuildOptions.ConnectWithProfiler,
                Is.EqualTo(BuildOptions.None));
            Assert.That(
                WindowsPrototypeDevelopmentBuilder.Options &
                    BuildOptions.EnableDeepProfilingSupport,
                Is.EqualTo(BuildOptions.None));
            Assert.That(
                WindowsPrototypeDevelopmentBuilder.ScenePaths,
                Is.EqualTo(new[] { PrototypeSceneBuilder.ScenePath }));

            var normalized = WindowsPrototypeDevelopmentBuilder
                .ResolveOutputPath()
                .Replace('\\', '/');
            StringAssert.EndsWith(
                "/artifacts/phase-1-development/" +
                "LanxiPrototypeDevelopment.exe",
                normalized);
            Assert.That(
                normalized.EndsWith(
                    "/artifacts/phase-1/LanxiPrototype.exe",
                    StringComparison.OrdinalIgnoreCase),
                Is.False);
        }
    }
}
```

Use meta GUIDs:

```yaml
# WindowsPrototypeDevelopmentBuilder.cs.meta
fileFormatVersion: 2
guid: 8c6fa1d7283b456e9c70a8364274628a
```

```yaml
# WindowsPrototypeDevelopmentBuilderTests.cs.meta
fileFormatVersion: 2
guid: 98fa21dbeb584ae0b933bcf3e7cbf198
```

- [ ] **Step 2: Run the builder test and verify RED**

Expected: compilation fails only because `WindowsPrototypeDevelopmentBuilder` is absent.

- [ ] **Step 3: Implement the separate builder**

Follow `WindowsPrototypeBuilder` without changing it. The new class must expose:

```csharp
public static BuildTarget Target => BuildTarget.StandaloneWindows64;

public static BuildOptions Options =>
    BuildOptions.CleanBuildCache |
    BuildOptions.Development;

public static string[] ScenePaths =>
    new[] { PrototypeSceneBuilder.ScenePath };
```

`Build()` must call `LanxiProjectSetup.Apply()`, validate the scene, create only the development output directory, call `BuildPipeline.BuildPlayer`, reject non-`Succeeded`, and log the exact output path. `ResolveOutputPath()` must use the same repository-root derivation as the production builder and return:

```csharp
Path.GetFullPath(Path.Combine(
    repositoryRoot,
    "artifacts",
    "phase-1-development",
    "LanxiPrototypeDevelopment.exe"));
```

Use menu item:

```csharp
[MenuItem("Lanxi/Build Phase 1 Windows Development Prototype")]
```

- [ ] **Step 4: Run targeted and full EditMode GREEN**

Require exit code `0`, all builder tests passing, and unchanged production-builder contract.

- [ ] **Step 5: Commit Task 2**

```powershell
git add -- `
  src/LanxiDesktop/Assets/Lanxi/Editor/WindowsPrototypeDevelopmentBuilder.cs `
  src/LanxiDesktop/Assets/Lanxi/Editor/WindowsPrototypeDevelopmentBuilder.cs.meta `
  src/LanxiDesktop/Assets/Lanxi/Tests/EditMode/WindowsPrototypeDevelopmentBuilderTests.cs `
  src/LanxiDesktop/Assets/Lanxi/Tests/EditMode/WindowsPrototypeDevelopmentBuilderTests.cs.meta
git commit -m "build: add bounded Unity development player"
```

---

### Task 3: Instrument Lanxi-owned work and emit one-second profiler windows

**Files:**
- Create: `src/LanxiDesktop/Assets/Lanxi/Prototype/PrototypeProfileMarkers.cs`
- Create: `src/LanxiDesktop/Assets/Lanxi/Prototype/PrototypeProfileMarkers.cs.meta`
- Create: `src/LanxiDesktop/Assets/Lanxi/Prototype/PrototypeProfilerProbe.cs`
- Create: `src/LanxiDesktop/Assets/Lanxi/Prototype/PrototypeProfilerProbe.cs.meta`
- Modify: `src/LanxiDesktop/Assets/Lanxi/Prototype/PrototypeBootstrap.cs`
- Create: `src/LanxiDesktop/Assets/Lanxi/Tests/EditMode/PrototypeProfilerAccumulatorTests.cs`
- Create: `src/LanxiDesktop/Assets/Lanxi/Tests/EditMode/PrototypeProfilerAccumulatorTests.cs.meta`

**Interfaces:**
- Produces custom markers: `Lanxi.PrototypeUpdate`, `Lanxi.RefreshTarget`, `Lanxi.HabitatUpdate`, `Lanxi.FollowTarget`, `Lanxi.ClickThroughPoll`.
- Produces exactly one capability line with fields `mainThread`, `playerLoop`, `waitForTargetFps`, `gcAlloc`, `prototypeUpdate`, `refreshTarget`, `habitatUpdate`, `followTarget`, and `clickThrough`.
- Produces one `LANXI_PROFILE` line per completed window with `elapsed`, `frames`, `mainThreadNs`, `playerLoopNs`, `waitForTargetFpsNs`, `gcAllocBytes`, `prototypeUpdateNs`, `refreshTargetNs`, `habitatUpdateNs`, `followTargetNs`, and `clickThroughNs`.
- Consumes: `PrototypeRuntimeOptions.EnableProfiler` from Task 1.

- [ ] **Step 1: Write failing pure accumulator/formatter tests**

Create `PrototypeProfilerAccumulatorTests.cs` with these four tests:

```csharp
[Test]
public void TwoFramesProduceAveragedNanosecondsAndSummedGcBytes()
{
    var accumulator = new PrototypeProfilerAccumulator();
    accumulator.AddFrame(new PrototypeProfilerFrame(
        10, 8, 2, 100, 4, 1, 1, 1, 1));
    accumulator.AddFrame(new PrototypeProfilerFrame(
        20, 12, 4, 300, 6, 3, 1, 2, 2));

    Assert.That(
        accumulator.TryCompleteWindow(1f, out var window),
        Is.True);
    Assert.That(window.FrameCount, Is.EqualTo(2));
    Assert.That(window.MainThreadNanoseconds, Is.EqualTo(15));
    Assert.That(window.PlayerLoopNanoseconds, Is.EqualTo(10));
    Assert.That(window.WaitForTargetFpsNanoseconds, Is.EqualTo(3));
    Assert.That(window.GcAllocatedBytes, Is.EqualTo(400));
    Assert.That(window.PrototypeUpdateNanoseconds, Is.EqualTo(5));
}

[Test]
public void FormatterUsesStableInvariantProtocol()
{
    var line = PrototypeProfilerLogFormatter.FormatWindow(
        7.25f,
        new PrototypeProfilerWindow(2, 15, 10, 3, 400, 5, 2, 1, 1, 1));
    Assert.That(line, Is.EqualTo(
        "LANXI_PROFILE elapsed=7.250 frames=2 " +
        "mainThreadNs=15 playerLoopNs=10 waitForTargetFpsNs=3 " +
        "gcAllocBytes=400 prototypeUpdateNs=5 refreshTargetNs=2 " +
        "habitatUpdateNs=1 followTargetNs=1 clickThroughNs=1"));
}

[Test]
public void InvalidRecorderCapabilityFailsClosed()
{
    Assert.Throws<InvalidOperationException>(() =>
        PrototypeProfilerCapabilityPolicy.EnsureAllValid(
            new[] { true, true, false, true, true, true, true, true, true }));
}

[Test]
public void AccumulatorResetsAfterCompletedWindow()
{
    var accumulator = new PrototypeProfilerAccumulator();
    accumulator.AddFrame(new PrototypeProfilerFrame(
        10, 8, 2, 100, 4, 1, 1, 1, 1));
    Assert.That(accumulator.TryCompleteWindow(1f, out _), Is.True);
    accumulator.AddFrame(new PrototypeProfilerFrame(
        20, 16, 4, 200, 8, 2, 2, 2, 2));
    Assert.That(accumulator.TryCompleteWindow(2f, out var second), Is.True);
    Assert.That(second.MainThreadNanoseconds, Is.EqualTo(20));
    Assert.That(second.GcAllocatedBytes, Is.EqualTo(200));
}
```

Use meta GUIDs:

```yaml
# PrototypeProfileMarkers.cs.meta
fileFormatVersion: 2
guid: c0972a2d75d54cd3ad4186705218c9bc
```

```yaml
# PrototypeProfilerProbe.cs.meta
fileFormatVersion: 2
guid: 4ad1a2db63aa4a18839dc4d4da06797e
```

```yaml
# PrototypeProfilerAccumulatorTests.cs.meta
fileFormatVersion: 2
guid: d393726ba1ad4e408807ead23df89fac
```

- [ ] **Step 2: Run targeted EditMode and verify RED**

Expected: compilation fails only for the absent profiler protocol/accumulator types.

- [ ] **Step 3: Implement the stable marker and pure protocol types**

In `PrototypeProfileMarkers.cs`, define public static readonly markers:

```csharp
public static readonly ProfilerMarker PrototypeUpdate =
    new ProfilerMarker("Lanxi.PrototypeUpdate");
public static readonly ProfilerMarker RefreshTarget =
    new ProfilerMarker("Lanxi.RefreshTarget");
public static readonly ProfilerMarker HabitatUpdate =
    new ProfilerMarker("Lanxi.HabitatUpdate");
public static readonly ProfilerMarker FollowTarget =
    new ProfilerMarker("Lanxi.FollowTarget");
public static readonly ProfilerMarker ClickThroughPoll =
    new ProfilerMarker("Lanxi.ClickThroughPoll");
```

In `PrototypeProfilerProbe.cs`, implement the exact constructor signatures used by the tests:

```csharp
public readonly struct PrototypeProfilerFrame
{
    public PrototypeProfilerFrame(
        long mainThreadNanoseconds,
        long playerLoopNanoseconds,
        long waitForTargetFpsNanoseconds,
        long gcAllocatedBytes,
        long prototypeUpdateNanoseconds,
        long refreshTargetNanoseconds,
        long habitatUpdateNanoseconds,
        long followTargetNanoseconds,
        long clickThroughNanoseconds);
}

public readonly struct PrototypeProfilerWindow
{
    public PrototypeProfilerWindow(
        int frameCount,
        long mainThreadNanoseconds,
        long playerLoopNanoseconds,
        long waitForTargetFpsNanoseconds,
        long gcAllocatedBytes,
        long prototypeUpdateNanoseconds,
        long refreshTargetNanoseconds,
        long habitatUpdateNanoseconds,
        long followTargetNanoseconds,
        long clickThroughNanoseconds);
}
```

Time fields are the integer average across frames; `GcAllocatedBytes` is the integer sum. Reject negative values and invalid/non-positive elapsed times. `TryCompleteWindow` uses the same one-second boundary/reset rule as `PrototypePerformanceAccumulator`.

`PrototypeProfilerCapabilityPolicy.EnsureAllValid` must require exactly nine entries and throw if any entry is false.

- [ ] **Step 4: Implement recorder lifetime and logging**

`PrototypeProfilerProbe` starts exactly nine recorders in `Start()`:

```csharp
mainThread = ProfilerRecorder.StartNew(
    ProfilerCategory.Internal, "Main Thread", 1,
    ProfilerRecorderOptions.Default);
playerLoop = ProfilerRecorder.StartNew(
    ProfilerCategory.Internal, "PlayerLoop", 1,
    ProfilerRecorderOptions.Default);
waitForTargetFps = ProfilerRecorder.StartNew(
    ProfilerCategory.Internal, "WaitForTargetFPS", 1,
    ProfilerRecorderOptions.Default);
gcAlloc = ProfilerRecorder.StartNew(
    ProfilerCategory.Internal, "GC.Alloc", 1,
    ProfilerRecorderOptions.Default);
prototypeUpdate = ProfilerRecorder.StartNew(
    PrototypeProfileMarkers.PrototypeUpdate, 1,
    ProfilerRecorderOptions.Default);
refreshTarget = ProfilerRecorder.StartNew(
    PrototypeProfileMarkers.RefreshTarget, 1,
    ProfilerRecorderOptions.Default);
habitatUpdate = ProfilerRecorder.StartNew(
    PrototypeProfileMarkers.HabitatUpdate, 1,
    ProfilerRecorderOptions.Default);
followTarget = ProfilerRecorder.StartNew(
    PrototypeProfileMarkers.FollowTarget, 1,
    ProfilerRecorderOptions.Default);
clickThrough = ProfilerRecorder.StartNew(
    PrototypeProfileMarkers.ClickThroughPoll, 1,
    ProfilerRecorderOptions.Default);
```

Log capability validity as `0`/`1` in this exact field order:

```text
LANXI_PROFILE_CAPS mainThread=1 playerLoop=1 waitForTargetFps=1 gcAlloc=1 prototypeUpdate=1 refreshTarget=1 habitatUpdate=1 followTarget=1 clickThrough=1
```

Call `EnsureAllValid` immediately after the capability line. `LateUpdate()` samples `LastValue` into the accumulator and logs one invariant `LANXI_PROFILE` window. `OnDisable()` disposes all nine recorders once; guard the method with a `disposed` boolean.

- [ ] **Step 5: Wrap Lanxi-owned runtime work without duplicating logic**

Refactor the existing `Update()` body to `UpdateRuntime()` and use development-only scopes:

```csharp
private void Update()
{
#if DEVELOPMENT_BUILD
    using (PrototypeProfileMarkers.PrototypeUpdate.Auto())
    {
        UpdateRuntime();
    }
#else
    UpdateRuntime();
#endif
}
```

Inside `UpdateRuntime()`, wrap only the existing calls; do not move or duplicate them:

```csharp
#if DEVELOPMENT_BUILD
using (PrototypeProfileMarkers.RefreshTarget.Auto())
#endif
{
    RefreshTarget();
}

#if DEVELOPMENT_BUILD
using (PrototypeProfileMarkers.HabitatUpdate.Auto())
#endif
{
    habitat.Update(target != null, Time.unscaledDeltaTime);
}
```

Use the same pattern for `FollowTarget(target)` and `clickThrough.Poll(interactionMode)`. In `Awake`, after configuring `PrototypePerformanceProbe`, add `PrototypeProfilerProbe` only when `options.EnableProfiler` is true.

- [ ] **Step 6: Run EditMode and PlayMode GREEN**

Require full EditMode `failed=0`, then PlayMode `1/1`. Run `git diff --check` and confirm no source under `Assets/Live2D` changed.

- [ ] **Step 7: Commit Task 3**

```powershell
git add -- `
  src/LanxiDesktop/Assets/Lanxi/Prototype/PrototypeProfileMarkers.cs `
  src/LanxiDesktop/Assets/Lanxi/Prototype/PrototypeProfileMarkers.cs.meta `
  src/LanxiDesktop/Assets/Lanxi/Prototype/PrototypeProfilerProbe.cs `
  src/LanxiDesktop/Assets/Lanxi/Prototype/PrototypeProfilerProbe.cs.meta `
  src/LanxiDesktop/Assets/Lanxi/Prototype/PrototypeBootstrap.cs `
  src/LanxiDesktop/Assets/Lanxi/Tests/EditMode/PrototypeProfilerAccumulatorTests.cs `
  src/LanxiDesktop/Assets/Lanxi/Tests/EditMode/PrototypeProfilerAccumulatorTests.cs.meta
git commit -m "perf: add bounded runtime profiler markers"
```

---

### Task 4: Build the safe two-scenario profiler harness

**Files:**
- Modify: `scripts/verification/Test-LanxiPhase1Performance.ps1`
- Modify: `tests/verification/Test-LanxiPhase1PerformanceContract.ps1`
- Create: `scripts/verification/Test-LanxiPhase1Profiler.ps1`
- Create: `tests/verification/Test-LanxiPhase1ProfilerContract.ps1`
- Modify: `README.md`

**Interfaces:**
- Consumes: Development Player, `--lanxi-profile`, `LANXI_PROFILE_CAPS`, and `LANXI_PROFILE`.
- Produces child evidence: `.local/evidence/phase-1-profiler-target-present.json` and `phase-1-profiler-target-missing.json`.
- Produces root evidence: `.local/evidence/phase-1-profiler.json`.
- Produces one `nextBoundary`: `WindowIntegration`, `FramePacingWait`, `CubismOrRenderPipeline`, or `MixedRuntime`.

- [ ] **Step 1: Write failing performance-extension and profiler contracts**

Extend `Test-LanxiPhase1PerformanceContract.ps1` to require:

```text
[switch] $EnableProfiler
[ValidateSet('Present', 'Missing')]
[string] $TargetScenario = 'Present'
--lanxi-profile
LanxiPhase1TargetMissing
LANXI_PROFILE_CAPS
LANXI_PROFILE
phase-1-development
LanxiPrototypeDevelopment.exe
```

Create `Test-LanxiPhase1ProfilerContract.ps1`. Parse the script AST and require the exact constants:

```powershell
$required = @(
    'Test-LanxiPhase1Performance.ps1',
    'phase-1-profiler.json',
    'phase-1-profiler-target-present.json',
    'phase-1-profiler-target-missing.json',
    'LanxiPhase1Target',
    'LanxiPhase1TargetMissing',
    'Ultra',
    '30',
    '5',
    'WindowIntegration',
    'FramePacingWait',
    'CubismOrRenderPipeline',
    'MixedRuntime',
    'executableSha256',
    'selectedNextBoundary',
    'Diagnostic'
)
```

Reject `MainWindowTitle`, `ChatGPT`, `Codex`, `ConnectWithProfiler`, and `EnableDeepProfilingSupport`. Add AST checks binding root-evidence deletion before child invocation, exact two scenario objects, SHA equality before samples are consumed, and root SHA projection.

- [ ] **Step 2: Run both contracts and verify RED**

Expected: performance contract reports the first missing extension; profiler contract reports the missing script.

- [ ] **Step 3: Extend the performance harness without changing its normal/full-gate behavior**

Add parameters:

```powershell
[switch] $EnableProfiler,

[ValidateSet('Present', 'Missing')]
[string] $TargetScenario = 'Present'
```

When `$EnableProfiler` is false, preserve every existing path, argument, target creation, evidence field, threshold, and 600-second rule.

When true, enforce before side effects:

```powershell
if ($DurationSeconds -ne 30) {
    throw 'Profiler diagnostics require exactly 30 seconds.'
}
if ($script:HasPacingOverride) {
    throw 'Profiler diagnostics use production frame-pacing defaults.'
}
$developmentRoot = [System.IO.Path]::GetFullPath(
    (Join-Path $repositoryRoot 'artifacts\phase-1-development'))
$expectedDevelopmentExecutable = Join-Path $developmentRoot `
    'LanxiPrototypeDevelopment.exe'
if (![string]::Equals(
        $resolvedExecutable,
        $expectedDevelopmentExecutable,
        [StringComparison]::OrdinalIgnoreCase)) {
    throw 'Profiler diagnostics require the exact Development Player.'
}
```

For `Present`, create `LanxiPhase1Target.exe` and pass target name `LanxiPhase1Target`. For `Missing`, do not create/start a target and pass `LanxiPhase1TargetMissing`. In both scenarios, launch with `-screen-quality Ultra`, `--lanxi-metrics`, `--lanxi-profile`, `FullClickThrough`, D3D11, and an explicit log path.

Parse exactly one capability line and require every field to equal `1`. Parse profile lines with this exact regex:

```powershell
$profilePattern =
    '^LANXI_PROFILE elapsed=(?<elapsed>[0-9]+\.[0-9]+) ' +
    'frames=(?<frames>[0-9]+) mainThreadNs=(?<main>[0-9]+) ' +
    'playerLoopNs=(?<loop>[0-9]+) waitForTargetFpsNs=(?<wait>[0-9]+) ' +
    'gcAllocBytes=(?<gc>[0-9]+) prototypeUpdateNs=(?<prototype>[0-9]+) ' +
    'refreshTargetNs=(?<refresh>[0-9]+) habitatUpdateNs=(?<habitat>[0-9]+) ' +
    'followTargetNs=(?<follow>[0-9]+) clickThroughNs=(?<click>[0-9]+)$'
```

Persist parsed `profilerCapabilities` and `profilerSamples` in child evidence. A missing/invalid capability or fewer than `30` profile windows sets `result='Failed'`.

- [ ] **Step 4: Implement the deterministic two-scenario profiler wrapper**

`Test-LanxiPhase1Profiler.ps1` parameters:

```powershell
[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)]
    [string] $ExecutablePath
)
```

Delete `.local/evidence/phase-1-profiler.json` before validating the executable. Resolve the exact Development Player and compute SHA-256 once. Run exactly:

```powershell
$scenarios = @(
    [pscustomobject]@{ Name = 'target-present'; TargetScenario = 'Present' },
    [pscustomobject]@{ Name = 'target-missing'; TargetScenario = 'Missing' }
)
```

Invoke the performance harness with `-EnableProfiler`, `-DurationSeconds 30`, and unique evidence filenames. Require exit code `0`, exact `Ultra`, no pacing override, matching SHA, no cleanup errors, and safe privacy for each child.

Discard the first five `profilerSamples` and first five external `samples`. For each remaining scenario calculate arithmetic means for every nanosecond field, total GC bytes, and external average CPU. Calculate:

```powershell
$presentMain = [double] $present.averageMainThreadNanoseconds
$missingMain = [double] $missing.averageMainThreadNanoseconds
$presentPrototype = [double] $present.averagePrototypeUpdateNanoseconds
$presentWait = [double] $present.averageWaitForTargetFpsNanoseconds
$presentResidual = [Math]::Max(
    0.0,
    $presentMain - $presentWait - $presentPrototype)
$presentPrototypeRatio = if ($presentMain -gt 0) {
    $presentPrototype / $presentMain
} else { 0.0 }
$presentWaitRatio = if ($presentMain -gt 0) {
    $presentWait / $presentMain
} else { 0.0 }
$presentResidualRatio = if ($presentMain -gt 0) {
    $presentResidual / $presentMain
} else { 0.0 }
$targetDeltaNanoseconds = $presentMain - $missingMain
```

Select exactly one next boundary in this order:

```powershell
if ($targetDeltaNanoseconds -ge 1000000.0 -and
    $presentPrototype -ge 500000.0) {
    $selectedNextBoundary = 'WindowIntegration'
}
elseif ($presentWaitRatio -ge 0.25) {
    $selectedNextBoundary = 'FramePacingWait'
}
elseif ($presentResidualRatio -ge 0.50) {
    $selectedNextBoundary = 'CubismOrRenderPipeline'
}
else {
    $selectedNextBoundary = 'MixedRuntime'
}
```

These names are diagnostic routing labels, not causal proof. Write UTF-8 without BOM root evidence:

```powershell
$root = [ordered]@{
    result = 'Diagnostic'
    generatedAtUtc = [DateTime]::UtcNow.ToString('o')
    buildKind = 'Development'
    executableSha256 = $executableSha256
    durationSecondsPerScenario = 30
    warmupSamplesDiscarded = 5
    scenarios = @($scenarioResults)
    comparison = [ordered]@{
        targetDeltaNanoseconds = $targetDeltaNanoseconds
        presentPrototypeRatio = $presentPrototypeRatio
        presentWaitRatio = $presentWaitRatio
        presentResidualRatio = $presentResidualRatio
    }
    selectedNextBoundary = $selectedNextBoundary
    privacy = [ordered]@{
        titlesRead = $false
        realTargetsMutated = $false
        targetKind = 'local-safe-checkerboard-or-explicitly-missing'
    }
}
```

- [ ] **Step 5: Document the bounded profiler**

In `README.md`, document the development artifact, exact build command, profiler command, two scenarios, 30/5 timing, no deep profiling/Editor connection, and diagnostic-only result. State that it cannot close Gate 1 or authorize Unity 6.3/beta.

- [ ] **Step 6: Run full PowerShell contracts GREEN**

Run every `tests/verification/*.ps1`; require each exit code `0`. Run `git diff --check`.

- [ ] **Step 7: Commit Task 4**

```powershell
git add -- `
  scripts/verification/Test-LanxiPhase1Performance.ps1 `
  scripts/verification/Test-LanxiPhase1Profiler.ps1 `
  tests/verification/Test-LanxiPhase1PerformanceContract.ps1 `
  tests/verification/Test-LanxiPhase1ProfilerContract.ps1 `
  README.md
git commit -m "test: add bounded development profiler harness"
```

---

### Task 5: Execute the profile and record the next evidence boundary

**Files:**
- Modify: `CURRENT-DECISION-STATE.md`
- Evidence only: `.local/evidence/unity-6.5-profiler-editmode.xml`
- Evidence only: `.local/evidence/unity-6.5-profiler-playmode.xml`
- Evidence only: `.local/evidence/phase-1-profiler-target-present.json`
- Evidence only: `.local/evidence/phase-1-profiler-target-missing.json`
- Evidence only: `.local/evidence/phase-1-profiler.json`

**Interfaces:**
- Consumes all Task 1-4 code and the accepted final Ultra null-candidate state.
- Produces one measured `selectedNextBoundary` and the minimum evidence needed for the next plan.

- [ ] **Step 1: Run final Unity tests**

Run Unity EditMode and PlayMode through hidden `Start-Process`, without `-quit` for tests. Capture process exit codes. Require EditMode `failed=0`, `inconclusive=0`; PlayMode remains exactly `1/1`.

- [ ] **Step 2: Run all PowerShell contracts**

```powershell
Get-ChildItem .\tests\verification\*.ps1 | ForEach-Object {
  powershell -NoProfile -ExecutionPolicy Bypass -File $_.FullName
  if ($LASTEXITCODE -ne 0) {
    throw "Verification contract failed: $($_.Name)"
  }
}
```

- [ ] **Step 3: Build the Development Player once**

```powershell
$unity = 'C:\Program Files\Unity\Hub\Editor\6000.5.8f1\Editor\Unity.exe'
$arguments = @(
  '-batchmode', '-nographics', '-accept-apiupdate',
  '-job-worker-count', '1', '-background-job-worker-count', '1',
  '-projectPath', 'D:\Devs\Live2D\src\LanxiDesktop',
  '-executeMethod', 'Lanxi.Editor.WindowsPrototypeDevelopmentBuilder.Build',
  '-logFile', 'D:\Devs\Live2D\.local\logs\unity-6.5-development-profiler-build.log',
  '-quit'
)
$process = Start-Process -FilePath $unity -ArgumentList $arguments `
  -PassThru -WindowStyle Hidden
$process.WaitForExit()
if ($process.ExitCode -ne 0) {
  throw "Development build failed with ExitCode=$($process.ExitCode)."
}
```

When executing in an isolated worktree, rebase both `D:\Devs\Live2D` paths to that worktree. Compute and record the artifact SHA-256; require the build log to contain `Build Finished, Result: Success.` and the artifact to exist at the exact development path.

- [ ] **Step 4: Run the bounded profiler**

```powershell
powershell -NoProfile -ExecutionPolicy Bypass `
  -File .\scripts\verification\Test-LanxiPhase1Profiler.ps1 `
  -ExecutablePath `
    .\artifacts\phase-1-development\LanxiPrototypeDevelopment.exe
if ($LASTEXITCODE -ne 0) {
  throw 'Development profiler infrastructure failed.'
}
```

Require two scenarios, exact 30-second durations, five discarded warmup samples, exact `Ultra`, matching root/child/artifact SHA-256, all nine recorder capabilities valid, no cleanup errors, safe privacy, and zero remaining owned processes.

- [ ] **Step 5: Apply the fail-closed routing boundary**

Read `phase-1-profiler.json`. If `result` is not `Diagnostic`, any capability is invalid, the root hash differs from the current artifact, either child failed, or `selectedNextBoundary` is outside the four allowed values, stop without changing `CURRENT-DECISION-STATE.md`.

Use the selected value only to choose the next plan:

- `WindowIntegration`: plan deeper markers around enumeration, placement, bounds reads, and native calls; do not alter pacing or Unity version.
- `FramePacingWait`: plan an Editor Profiler capture of wait/present markers; do not select a production pacing value from Development-build timing.
- `CubismOrRenderPipeline`: plan a hash-bound Unity `6000.5.8f1` versus `6000.3.11f1` A/B using identical project bytes and Ultra settings; do not switch the active project yet.
- `MixedRuntime`: plan one bounded manual Unity Profiler capture with the same safe target and no deep profiling; do not guess a code fix.

- [ ] **Step 6: Synchronize the minimal Bayesian decision state**

Replace the current profiling placeholder with:

- Development source commit and artifact SHA-256.
- Exact build options and explicit absence of deep profiling/Editor connection.
- Two scenario summaries, comparison ratios, and `selectedNextBoundary`.
- Recorder capability validity, Ultra, privacy, cleanup, and test results.
- Three mutually exclusive immediate next-action hypotheses: the selected route, the strongest remaining alternative, and stop/re-architect. Recompute priors, likelihoods, weights, normalization, and posteriors; do not reuse the previous `85.71/12.82/1.47` values.
- Gate 1 remains open; no production pacing, canary/full gate, Unity switch, art/rigging, or beta authority.

Do not copy raw per-second samples into `CURRENT-DECISION-STATE.md`.

- [ ] **Step 7: Verify hygiene and commit Task 5**

```powershell
git diff --check
git status --short
git ls-files | rg `
  '(^|/)(Library|Temp|Logs|\.local|artifacts)(/|$)|^src/LanxiDesktop/Assets/Live2D/'
```

Expected: only `CURRENT-DECISION-STATE.md` is pending and the forbidden tracked-path scan is empty.

```powershell
git add -- CURRENT-DECISION-STATE.md
git commit -m "docs: record Unity development profile decision"
```

After task review and whole-branch review, write the next implementation plan for the exact measured `selectedNextBoundary`. Do not push or publish from this plan.

---

## Plan Completion Criteria

- Runtime profiling cannot be enabled on a Release Player or a non-safe target.
- Production builder, production pacing defaults, quality, render settings, art, and SDK bytes are unchanged.
- Development artifact is separate and uses only `Development | CleanBuildCache`.
- Two 30-second scenarios complete with five warmup samples discarded.
- Nine recorder capabilities are valid; every evidence layer is exact `Ultra` and SHA-256 bound.
- Evidence names one of four deterministic next boundaries without claiming causal proof.
- EditMode, PlayMode, PowerShell contracts, cleanup, and repository hygiene pass.
- `CURRENT-DECISION-STATE.md` contains the new minimal verified state and Gate 1 remains open.
