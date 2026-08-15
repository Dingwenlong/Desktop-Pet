# Unity 6.5 Performance Diagnostics Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Produce an evidence-backed Unity 6.5 frame-pacing candidate and eliminate redundant stationary window moves without reducing visual quality or weakening the Phase 1 gate.

**Architecture:** Extend the existing fail-closed runtime options with paired, safe-target-only frame-pacing overrides and emit the actual applied settings before frame telemetry. Reuse the existing exact-PID performance harness for a controlled pacing matrix, then add one pure movement policy so the Win32 overlay is moved only when the damped follower produces a different pixel position. This plan stops at the measured-candidate boundary; production default selection, the final 600-second gate, and beta publication require a follow-up plan containing the exact winning values.

**Tech Stack:** Unity `6000.5.8f1`, C# 9, Unity Test Framework/NUnit, URP, Cubism SDK for Unity `5-r.5`, Windows PowerShell 5.1, Win32 User32/DWM, D3D11.

## Global Constraints

- Repository root is exactly `D:\Devs\Live2D`; Unity project root is `D:\Devs\Live2D\src\LanxiDesktop`.
- Keep Unity `6000.5.8f1` active. Unity `6000.3.11f1` remains an inactive fallback.
- Keep the `Ultra` quality tier, 420 x 640 render window, D3D11, current Koharu model, textures, physics, and render fidelity unchanged.
- Diagnostic pacing overrides are legal only with `--lanxi-metrics` and exactly one target named `LanxiPhase1Target` or `LanxiPhase1TargetMissing`.
- Verification may control only the script-created safe target and exact PIDs it starts. It must not inspect, capture, move, resize, click, or terminate ChatGPT/Codex.
- Fixed gate limits remain: working set `<= 600 MB`, average CPU `<= 5%`, aggregate FPS `>= 29`, and at least 95% of full-gate one-second windows at `>= 27` frames.
- A 20-second matrix case is diagnostic only. A provisional candidate needs FPS `>= 29`, CPU `<= 5%`, and at least 90% of its post-warmup windows at `>= 27` frames.
- No candidate means stop and plan a Development Player profiler run; do not guess a production value or switch Unity versions.
- Keep Cubism PRO inactive and do not start Lanxi art or rigging.
- Use `apply_patch` for source and document edits. Do not create backup copies in the repository.
- Commit author and committer must be `Dingwenlong <1928684991@qq.com>`.
- Do not configure or push the GitHub remote in this diagnostic plan.

## File Map

- Modify `src/LanxiDesktop/Assets/Lanxi/Prototype/PrototypeRuntimeOptions.cs`: parse and validate paired pacing overrides.
- Modify `src/LanxiDesktop/Assets/Lanxi/Prototype/PrototypeBootstrap.cs`: apply the override before Win32 initialization while preserving the current production default.
- Modify `src/LanxiDesktop/Assets/Lanxi/Prototype/PrototypePerformanceProbe.cs`: emit the effective quality/vSync/target/refresh configuration once.
- Modify `src/LanxiDesktop/Assets/Lanxi/Tests/EditMode/PrototypeRuntimeOptionsTests.cs`: safe and unsafe option contracts.
- Modify `src/LanxiDesktop/Assets/Lanxi/Tests/EditMode/PrototypePerformanceAccumulatorTests.cs`: culture-invariant configuration log contract.
- Modify `scripts/verification/Test-LanxiPhase1Performance.ps1`: accept paired diagnostic pacing values and a safe evidence filename without changing full-gate defaults.
- Modify `tests/verification/Test-LanxiPhase1PerformanceContract.ps1`: protect the new diagnostic/full-gate boundary.
- Create `scripts/verification/Test-LanxiPhase1PacingMatrix.ps1`: orchestrate safe 20-second cases and select a provisional candidate.
- Create `tests/verification/Test-LanxiPhase1PacingMatrixContract.ps1`: AST/source privacy and threshold contract.
- Create `src/LanxiDesktop/Assets/Lanxi/Desktop/Overlay/WindowMovePolicy.cs`: pure equality-based movement decision.
- Create `src/LanxiDesktop/Assets/Lanxi/Tests/EditMode/WindowMovePolicyTests.cs`: stationary and moving contracts.
- Modify `README.md`: document diagnostic-only options and matrix command.
- Modify `CURRENT-DECISION-STATE.md`: retain only the latest matrix result and next evidence-backed action.

---

### Task 1: Add fail-closed frame-pacing diagnostics

**Files:**
- Modify: `src/LanxiDesktop/Assets/Lanxi/Prototype/PrototypeRuntimeOptions.cs`
- Modify: `src/LanxiDesktop/Assets/Lanxi/Prototype/PrototypeBootstrap.cs`
- Modify: `src/LanxiDesktop/Assets/Lanxi/Prototype/PrototypePerformanceProbe.cs`
- Test: `src/LanxiDesktop/Assets/Lanxi/Tests/EditMode/PrototypeRuntimeOptionsTests.cs`
- Test: `src/LanxiDesktop/Assets/Lanxi/Tests/EditMode/PrototypePerformanceAccumulatorTests.cs`

**Interfaces:**
- Produces: `PrototypeFramePacingOverride(int vSyncCount, int targetFrameRate)`.
- Produces: nullable `PrototypeRuntimeOptions.FramePacingOverride`.
- Produces: `PrototypePerformanceConfiguration` and `PrototypePerformanceLogFormatter.FormatConfiguration(...)`.
- Consumes: existing `PrototypeRuntimeOptions.Parse(IEnumerable<string>)` and `PrototypePerformanceProbe`.

- [ ] **Step 1: Add the failing safe-option test**

Add to `PrototypeRuntimeOptionsTests.cs`:

```csharp
[Test]
public void ParseAcceptsPairedPacingOverrideOnlyForSafeMetricsTarget()
{
    var options = PrototypeRuntimeOptions.Parse(new[]
    {
        "LanxiPrototype.exe",
        "--lanxi-target-process=LanxiPhase1Target",
        "--lanxi-mode=FullClickThrough",
        "--lanxi-metrics",
        "--lanxi-vsync=0",
        "--lanxi-target-fps=60"
    });

    Assert.That(options.FramePacingOverride.HasValue, Is.True);
    Assert.That(options.FramePacingOverride.Value.VSyncCount, Is.EqualTo(0));
    Assert.That(options.FramePacingOverride.Value.TargetFrameRate, Is.EqualTo(60));
}
```

- [ ] **Step 2: Add failing unsafe and malformed option tests**

Add these cases to `PrototypeRuntimeOptionsTests.cs`:

```csharp
[TestCase("--lanxi-vsync=0")]
[TestCase("--lanxi-target-fps=60")]
public void ParseRejectsUnpairedPacingOverride(string option)
{
    Assert.Throws<ArgumentException>(() =>
        PrototypeRuntimeOptions.Parse(new[]
        {
            "LanxiPrototype.exe",
            "--lanxi-target-process=LanxiPhase1Target",
            "--lanxi-metrics",
            option
        }));
}

[TestCase("--lanxi-vsync=-1", "--lanxi-target-fps=60")]
[TestCase("--lanxi-vsync=5", "--lanxi-target-fps=60")]
[TestCase("--lanxi-vsync=0", "--lanxi-target-fps=29")]
[TestCase("--lanxi-vsync=0", "--lanxi-target-fps=121")]
[TestCase("--lanxi-vsync=abc", "--lanxi-target-fps=60")]
public void ParseRejectsOutOfRangePacingOverride(
    string vSyncOption,
    string targetOption)
{
    Assert.Throws<ArgumentException>(() =>
        PrototypeRuntimeOptions.Parse(new[]
        {
            "LanxiPrototype.exe",
            "--lanxi-target-process=LanxiPhase1Target",
            "--lanxi-metrics",
            vSyncOption,
            targetOption
        }));
}

[Test]
public void ParseRejectsPacingOverrideWithoutMetrics()
{
    Assert.Throws<ArgumentException>(() =>
        PrototypeRuntimeOptions.Parse(new[]
        {
            "LanxiPrototype.exe",
            "--lanxi-target-process=LanxiPhase1Target",
            "--lanxi-vsync=0",
            "--lanxi-target-fps=60"
        }));
}

[TestCase("ChatGPT")]
[TestCase("Codex")]
[TestCase("OtherProcess")]
public void ParseRejectsPacingOverrideForNonSafeTarget(string processName)
{
    Assert.Throws<ArgumentException>(() =>
        PrototypeRuntimeOptions.Parse(new[]
        {
            "LanxiPrototype.exe",
            $"--lanxi-target-process={processName}",
            "--lanxi-metrics",
            "--lanxi-vsync=0",
            "--lanxi-target-fps=60"
        }));
}
```

Extend the duplicate table with:

```csharp
[TestCase("--lanxi-vsync=0", "--lanxi-vsync=1")]
[TestCase("--lanxi-target-fps=45", "--lanxi-target-fps=60")]
```

- [ ] **Step 3: Add the failing configuration-log test**

Add to `PrototypePerformanceAccumulatorTests.cs`:

```csharp
[Test]
public void ConfigurationLogUsesInvariantEffectiveValues()
{
    var configuration = new PrototypePerformanceConfiguration(
        "Ultra",
        0,
        60,
        59.94d);

    Assert.That(
        PrototypePerformanceLogFormatter.FormatConfiguration(configuration),
        Is.EqualTo(
            "LANXI_CONFIG quality=Ultra vsync=0 targetFps=60 " +
            "refreshHz=59.940"));
}
```

- [ ] **Step 4: Run EditMode and verify RED**

```powershell
$unity = 'C:\Program Files\Unity\Hub\Editor\6000.5.8f1\Editor\Unity.exe'
& $unity -batchmode -nographics -accept-apiupdate `
  -projectPath 'D:\Devs\Live2D\src\LanxiDesktop' `
  -runTests -testPlatform EditMode `
  -testResults 'D:\Devs\Live2D\.local\evidence\unity-6.5-pacing-options-red.xml' `
  -logFile 'D:\Devs\Live2D\.local\logs\unity-6.5-pacing-options-red.log' `
  -quit
```

Expected: compilation fails only because `FramePacingOverride`, `PrototypePerformanceConfiguration`, and the formatter do not exist.

- [ ] **Step 5: Implement the immutable override and final validation**

Add above `PrototypeRuntimeOptions` in `PrototypeRuntimeOptions.cs`:

```csharp
public readonly struct PrototypeFramePacingOverride
{
    public PrototypeFramePacingOverride(int vSyncCount, int targetFrameRate)
    {
        VSyncCount = vSyncCount;
        TargetFrameRate = targetFrameRate;
    }

    public int VSyncCount { get; }

    public int TargetFrameRate { get; }
}
```

Add `PrototypeFramePacingOverride? framePacingOverride` to the private constructor, expose `public PrototypeFramePacingOverride? FramePacingOverride { get; }`, and parse the two prefixes with invariant integers:

```csharp
const string vSyncPrefix = "--lanxi-vsync=";
const string targetFpsPrefix = "--lanxi-target-fps=";
int? vSyncCount = null;
int? targetFrameRate = null;
var vSyncSeen = false;
var targetFpsSeen = false;
```

Use this branch inside the existing loop before the unknown-namespace branch:

```csharp
else if (argument.StartsWith(
             vSyncPrefix,
             StringComparison.OrdinalIgnoreCase))
{
    if (vSyncSeen ||
        !int.TryParse(
            argument.Substring(vSyncPrefix.Length),
            System.Globalization.NumberStyles.None,
            System.Globalization.CultureInfo.InvariantCulture,
            out var value) ||
        value < 0 || value > 4)
    {
        throw new ArgumentException("Invalid vSync override.", nameof(arguments));
    }

    vSyncCount = value;
    vSyncSeen = true;
}
else if (argument.StartsWith(
             targetFpsPrefix,
             StringComparison.OrdinalIgnoreCase))
{
    if (targetFpsSeen ||
        !int.TryParse(
            argument.Substring(targetFpsPrefix.Length),
            System.Globalization.NumberStyles.None,
            System.Globalization.CultureInfo.InvariantCulture,
            out var value) ||
        value < 30 || value > 120)
    {
        throw new ArgumentException(
            "Invalid target FPS override.",
            nameof(arguments));
    }

    targetFrameRate = value;
    targetFpsSeen = true;
}
```

After the loop, validate the complete combination rather than argument order:

```csharp
if (vSyncCount.HasValue != targetFrameRate.HasValue)
{
    throw new ArgumentException(
        "Frame pacing overrides must be supplied together.",
        nameof(arguments));
}

PrototypeFramePacingOverride? framePacingOverride = null;
if (vSyncCount.HasValue)
{
    var safeTarget = targets.Length == 1 &&
        (targets[0].Equals(
             "LanxiPhase1Target",
             StringComparison.OrdinalIgnoreCase) ||
         targets[0].Equals(
             "LanxiPhase1TargetMissing",
             StringComparison.OrdinalIgnoreCase));
    if (!metrics || !safeTarget)
    {
        throw new ArgumentException(
            "Frame pacing overrides require metrics and a safe target.",
            nameof(arguments));
    }

    framePacingOverride = new PrototypeFramePacingOverride(
        vSyncCount.Value,
        targetFrameRate.Value);
}
```

Pass `framePacingOverride` into the constructor and assign the public property.

- [ ] **Step 6: Implement effective configuration telemetry**

Add to `PrototypePerformanceProbe.cs`:

```csharp
public readonly struct PrototypePerformanceConfiguration
{
    public PrototypePerformanceConfiguration(
        string qualityName,
        int vSyncCount,
        int targetFrameRate,
        double refreshRate)
    {
        QualityName = qualityName ??
            throw new ArgumentNullException(nameof(qualityName));
        VSyncCount = vSyncCount;
        TargetFrameRate = targetFrameRate;
        RefreshRate = refreshRate;
    }

    public string QualityName { get; }
    public int VSyncCount { get; }
    public int TargetFrameRate { get; }
    public double RefreshRate { get; }
}

public static class PrototypePerformanceLogFormatter
{
    public static string FormatConfiguration(
        PrototypePerformanceConfiguration configuration)
    {
        return string.Format(
            System.Globalization.CultureInfo.InvariantCulture,
            "LANXI_CONFIG quality={0} vsync={1} targetFps={2} " +
            "refreshHz={3:F3}",
            configuration.QualityName,
            configuration.VSyncCount,
            configuration.TargetFrameRate,
            configuration.RefreshRate);
    }
}
```

Add `Configure` and `Start` to `PrototypePerformanceProbe`:

```csharp
private PrototypePerformanceConfiguration configuration;
private bool configured;

public void Configure(PrototypePerformanceConfiguration value)
{
    configuration = value;
    configured = true;
}

private void Start()
{
    if (!configured)
    {
        throw new InvalidOperationException(
            "Performance probe must be configured before Start.");
    }

    Debug.Log(
        PrototypePerformanceLogFormatter.FormatConfiguration(configuration));
}
```

- [ ] **Step 7: Apply only diagnostic overrides in the player**

In `PrototypeBootstrap.Awake`, remove the current early `Application.targetFrameRate = 30;`. After parsing and after the editor return, apply:

```csharp
if (options.FramePacingOverride.HasValue)
{
    var pacing = options.FramePacingOverride.Value;
    QualitySettings.vSyncCount = pacing.VSyncCount;
    Application.targetFrameRate = pacing.TargetFrameRate;
}
else
{
    Application.targetFrameRate = 30;
}
```

Replace the metrics component creation with:

```csharp
if (options.EnableMetrics)
{
    var refreshRate = Screen.currentResolution.refreshRateRatio.value;
    var probe = gameObject.AddComponent<PrototypePerformanceProbe>();
    probe.Configure(new PrototypePerformanceConfiguration(
        QualitySettings.names[QualitySettings.GetQualityLevel()],
        QualitySettings.vSyncCount,
        Application.targetFrameRate,
        refreshRate));
}
```

Expected production behavior: without both diagnostic arguments, the current `Ultra` quality/vSync behavior and `targetFrameRate=30` assignment remain unchanged.

- [ ] **Step 8: Run EditMode and verify GREEN**

Run the Step 4 command with result/log names `unity-6.5-pacing-options-green.*`.

Expected: all EditMode tests pass and the XML contains no failed test case.

- [ ] **Step 9: Commit Task 1**

```powershell
git add -- `
  src/LanxiDesktop/Assets/Lanxi/Prototype/PrototypeRuntimeOptions.cs `
  src/LanxiDesktop/Assets/Lanxi/Prototype/PrototypeBootstrap.cs `
  src/LanxiDesktop/Assets/Lanxi/Prototype/PrototypePerformanceProbe.cs `
  src/LanxiDesktop/Assets/Lanxi/Tests/EditMode/PrototypeRuntimeOptionsTests.cs `
  src/LanxiDesktop/Assets/Lanxi/Tests/EditMode/PrototypePerformanceAccumulatorTests.cs
git commit -m "feat: add safe frame pacing diagnostics"
```

---

### Task 2: Build the safe pacing matrix

**Files:**
- Modify: `scripts/verification/Test-LanxiPhase1Performance.ps1`
- Modify: `tests/verification/Test-LanxiPhase1PerformanceContract.ps1`
- Create: `scripts/verification/Test-LanxiPhase1PacingMatrix.ps1`
- Create: `tests/verification/Test-LanxiPhase1PacingMatrixContract.ps1`
- Modify: `README.md`

**Interfaces:**
- Consumes: `--lanxi-vsync`, `--lanxi-target-fps`, `LANXI_CONFIG`, and `LANXI_METRICS` from Task 1.
- Produces: one per-case JSON file and `.local/evidence/phase-1-pacing-matrix.json` with `selectedCandidate` or `null`.
- Preserves: the default 600-second `phase-1-performance.json` full-gate behavior.

- [ ] **Step 1: Write the failing performance-extension contract**

Extend `$required` in `Test-LanxiPhase1PerformanceContract.ps1` with:

```powershell
'[Nullable[int]] $VSyncCount',
'[Nullable[int]] $TargetFrameRate',
'[string] $EvidenceFileName = ''phase-1-performance.json''',
'--lanxi-vsync=',
'--lanxi-target-fps=',
'LANXI_CONFIG',
'DurationSeconds -eq 600'
```

Add these fail-closed source checks:

```powershell
if ($source -notmatch 'VSyncCount\.HasValue\s+-ne\s+TargetFrameRate\.HasValue') {
    throw 'Pacing values must be paired.'
}
if ($source -notmatch "\^phase-1-[A-Za-z0-9.-]+\\.json\$") {
    throw 'Evidence filename must be constrained to the local evidence namespace.'
}
```

- [ ] **Step 2: Write the failing matrix contract**

Create `tests/verification/Test-LanxiPhase1PacingMatrixContract.ps1`:

```powershell
[CmdletBinding()]
param()

$ErrorActionPreference = 'Stop'
$repositoryRoot = (Resolve-Path (Join-Path $PSScriptRoot '..\..')).Path
$scriptPath = Join-Path $repositoryRoot `
    'scripts\verification\Test-LanxiPhase1PacingMatrix.ps1'
if (!(Test-Path -LiteralPath $scriptPath -PathType Leaf)) {
    throw "Pacing matrix does not exist: $scriptPath"
}

$source = [System.IO.File]::ReadAllText($scriptPath)
$tokens = $null
$parseErrors = $null
[System.Management.Automation.Language.Parser]::ParseFile(
    $scriptPath,
    [ref] $tokens,
    [ref] $parseErrors) | Out-Null
if ($parseErrors.Count -gt 0) {
    throw "Pacing matrix has parse errors: $($parseErrors.Message -join '; ')"
}

$required = @(
    'Test-LanxiPhase1Performance.ps1',
    'phase-1-pacing-matrix.json',
    'LanxiPhase1Target',
    'FullClickThrough',
    '20',
    '29.0',
    '5.0',
    '27',
    '0.90',
    'selectedCandidate',
    'Diagnostic'
)
foreach ($value in $required) {
    if (!$source.Contains($value)) {
        throw "Missing pacing-matrix contract: $value"
    }
}
if ($source -match 'MainWindowTitle|ChatGPT|Codex') {
    throw 'The pacing matrix must operate only on the safe target.'
}

[pscustomobject]@{
    Result = 'Passed'
    ScriptPath = $scriptPath
    RequiredContracts = $required.Count
}
```

- [ ] **Step 3: Run both contracts and verify RED**

```powershell
powershell -NoProfile -ExecutionPolicy Bypass `
  -File .\tests\verification\Test-LanxiPhase1PerformanceContract.ps1
powershell -NoProfile -ExecutionPolicy Bypass `
  -File .\tests\verification\Test-LanxiPhase1PacingMatrixContract.ps1
```

Expected: the performance contract reports the first missing extension and the matrix contract reports the missing script.

- [ ] **Step 4: Extend the performance harness without weakening the full gate**

Add parameters to `Test-LanxiPhase1Performance.ps1`:

```powershell
[Nullable[int]] $VSyncCount,
[Nullable[int]] $TargetFrameRate,

[ValidatePattern('^phase-1-[A-Za-z0-9.-]+\.json$')]
[string] $EvidenceFileName = 'phase-1-performance.json'
```

Validate immediately after strict mode:

```powershell
if ($VSyncCount.HasValue -ne $TargetFrameRate.HasValue) {
    throw 'VSyncCount and TargetFrameRate must be supplied together.'
}
if ($VSyncCount.HasValue -and
    ($VSyncCount.Value -lt 0 -or $VSyncCount.Value -gt 4)) {
    throw 'VSyncCount must be in the range 0 through 4.'
}
if ($TargetFrameRate.HasValue -and
    ($TargetFrameRate.Value -lt 30 -or $TargetFrameRate.Value -gt 120)) {
    throw 'TargetFrameRate must be in the range 30 through 120.'
}
if ($DurationSeconds -eq 600 -and $VSyncCount.HasValue) {
    throw 'The full gate must use production frame-pacing defaults.'
}
```

In `Start-Prototype`, build the argument list and append only the paired override:

```powershell
$arguments = New-Object System.Collections.Generic.List[string]
@(
    '-force-d3d11',
    '--lanxi-target-process=LanxiPhase1Target',
    '--lanxi-mode=FullClickThrough',
    '--lanxi-metrics',
    '-logFile',
    $LogPath
) | ForEach-Object { $arguments.Add($_) }
if ($script:VSyncCount.HasValue) {
    $arguments.Add("--lanxi-vsync=$($script:VSyncCount.Value)")
    $arguments.Add("--lanxi-target-fps=$($script:TargetFrameRate.Value)")
}
$process = Start-Process `
    -FilePath $Executable `
    -ArgumentList $arguments.ToArray() `
    -PassThru
```

After waiting for `LANXI_METRICS`, also require `LANXI_CONFIG`. Parse exactly one matching line with:

```powershell
$configurationPattern =
    '^LANXI_CONFIG quality=(?<quality>.+?) vsync=(?<vsync>[0-4]) ' +
    'targetFps=(?<target>[0-9]+) refreshHz=(?<refresh>[0-9]+\.[0-9]+)$'
```

Change the evidence path to:

```powershell
$evidencePath = Join-Path $evidenceDirectory $EvidenceFileName
```

Add the parsed `effectiveFramePacing` and requested nullable values to the evidence object. Preserve the existing default filename, thresholds, `Canary` rule, safe target, and exact-PID cleanup.

- [ ] **Step 5: Implement deterministic matrix case selection**

Create `scripts/verification/Test-LanxiPhase1PacingMatrix.ps1` with parameters:

```powershell
[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)]
    [string] $ExecutablePath,

    [ValidateRange(20, 60)]
    [int] $DurationSeconds = 20
)
```

Use these fixed cases:

```powershell
$cases = New-Object System.Collections.ArrayList
$cases.Add([pscustomobject]@{ Name = 'default'; VSync = $null; Target = $null }) | Out-Null
$cases.Add([pscustomobject]@{ Name = 'v1-f30'; VSync = 1; Target = 30 }) | Out-Null
$cases.Add([pscustomobject]@{ Name = 'v0-f30'; VSync = 0; Target = 30 }) | Out-Null
$cases.Add([pscustomobject]@{ Name = 'v0-f45'; VSync = 0; Target = 45 }) | Out-Null
$cases.Add([pscustomobject]@{ Name = 'v0-f60'; VSync = 0; Target = 60 }) | Out-Null
```

For each case, call the performance harness with a unique evidence filename:

```powershell
$arguments = @(
    '-NoProfile',
    '-ExecutionPolicy', 'Bypass',
    '-File', $performanceScript,
    '-ExecutablePath', $resolvedExecutable,
    '-DurationSeconds', $DurationSeconds,
    '-EvidenceFileName', "phase-1-pacing-$($case.Name).json"
)
if ($null -ne $case.VSync) {
    $arguments += @(
        '-VSyncCount', $case.VSync,
        '-TargetFrameRate', $case.Target)
}
& powershell.exe @arguments
if ($LASTEXITCODE -ne 0) {
    throw "Pacing case failed infrastructure checks: $($case.Name)"
}
```

Read each JSON, discard the first three frame windows and first three CPU samples, then compute:

```powershell
$caseEvidence = Get-Content -Raw -LiteralPath $caseEvidencePath |
    ConvertFrom-Json
if ([System.IO.Path]::GetFileName($caseEvidence.safeTargetPath) -ne
    'LanxiPhase1Target.exe') {
    throw "Unexpected safe target for case $($case.Name)."
}
if ($caseEvidence.privacy.interactionMode -ne 'FullClickThrough' -or
    $caseEvidence.privacy.realTargetsMutated -ne $false -or
    $caseEvidence.privacy.titlesRead -ne $false) {
    throw "Privacy boundary failed for case $($case.Name)."
}
$frameWindows = @($caseEvidence.frameWindows | Select-Object -Skip 3)
$cpuSamples = @($caseEvidence.samples | Select-Object -Skip 3)
$totalFrames = ($frameWindows | Measure-Object frames -Sum).Sum
$elapsedSpan =
    $frameWindows[-1].elapsedSeconds -
    $frameWindows[0].elapsedSeconds + 1.0
$aggregateFps = $totalFrames / [double] $elapsedSpan
$averageCpu = ($cpuSamples | Measure-Object cpuPercent -Average).Average
$passingWindows = @(
    $frameWindows | Where-Object { $_.frames -ge 27 }
).Count
$windowRatio = $passingWindows / [double] $frameWindows.Count
$qualifies = $aggregateFps -ge 29.0 -and
    $averageCpu -le 5.0 -and
    $windowRatio -ge 0.90
$result = [pscustomobject][ordered]@{
    name = $case.Name
    requestedVSyncCount = $case.VSync
    requestedTargetFrameRate = $case.Target
    effectiveVSyncCount = $caseEvidence.effectiveFramePacing.vSyncCount
    effectiveTargetFrameRate =
        $caseEvidence.effectiveFramePacing.targetFrameRate
    aggregateFps = [double] $aggregateFps
    averageCpuPercent = [double] $averageCpu
    windowPassRatio = [double] $windowRatio
    qualifies = [bool] $qualifies
    evidenceFile = "phase-1-pacing-$($case.Name).json"
}
$results.Add($result) | Out-Null
```

If none of the first five cases qualifies, append and run exactly one `v0-f90` case. Select from every qualifying case, including `default`, sorted by average CPU ascending and aggregate FPS descending. A qualifying `default` means stationary-move suppression may be sufficient and the follow-up plan must preserve production pacing values:

```powershell
$selected = @(
    $results |
        Where-Object { $_.qualifies } |
        Sort-Object averageCpuPercent,
            @{ Expression = 'aggregateFps'; Descending = $true } |
        Select-Object -First 1
)
```

Write UTF-8 without BOM to `.local/evidence/phase-1-pacing-matrix.json`:

```powershell
$matrix = [ordered]@{
    result = 'Diagnostic'
    generatedAtUtc = [DateTime]::UtcNow.ToString('o')
    cases = @($results)
    selectedCandidate = if ($selected.Count -eq 1) { $selected[0] } else { $null }
    privacy = [ordered]@{
        titlesRead = $false
        realTargetsMutated = $false
        targetKind = 'local-safe-checkerboard'
    }
}
```

- [ ] **Step 6: Document the diagnostics**

In `README.md`, add the two paired options under Temporary Runtime Verification Options and state that they are rejected without metrics plus a safe target. Add:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass `
  -File .\scripts\verification\Test-LanxiPhase1PacingMatrix.ps1 `
  -ExecutablePath .\artifacts\phase-1\LanxiPrototype.exe `
  -DurationSeconds 20
```

State explicitly that the matrix is diagnostic, cannot close Gate 1, and does not alter quality or production defaults.

- [ ] **Step 7: Run contracts and verify GREEN**

```powershell
Get-ChildItem .\tests\verification\*.ps1 | ForEach-Object {
  powershell -NoProfile -ExecutionPolicy Bypass -File $_.FullName
  if ($LASTEXITCODE -ne 0) {
    throw "Verification contract failed: $($_.Name)"
  }
}
```

Expected: every verification contract returns `Passed`.

- [ ] **Step 8: Commit Task 2**

```powershell
git add -- `
  scripts/verification/Test-LanxiPhase1Performance.ps1 `
  scripts/verification/Test-LanxiPhase1PacingMatrix.ps1 `
  tests/verification/Test-LanxiPhase1PerformanceContract.ps1 `
  tests/verification/Test-LanxiPhase1PacingMatrixContract.ps1 `
  README.md
git commit -m "test: add safe frame pacing matrix"
```

---

### Task 3: Run the pre-move pacing matrix and record the decision

**Files:**
- Modify: `CURRENT-DECISION-STATE.md`
- Evidence only: `.local/evidence/unity-6.5-pacing-matrix-editmode.xml`
- Evidence only: `.local/evidence/phase-1-pacing-matrix.json`

**Interfaces:**
- Consumes: Task 1 runtime options and Task 2 matrix.
- Produces: a provisional candidate or a verified no-candidate result for Task 4/5.

- [ ] **Step 1: Run final EditMode for the diagnostic source**

```powershell
$unity = 'C:\Program Files\Unity\Hub\Editor\6000.5.8f1\Editor\Unity.exe'
& $unity -batchmode -nographics -accept-apiupdate `
  -projectPath 'D:\Devs\Live2D\src\LanxiDesktop' `
  -runTests -testPlatform EditMode `
  -testResults 'D:\Devs\Live2D\.local\evidence\unity-6.5-pacing-matrix-editmode.xml' `
  -logFile 'D:\Devs\Live2D\.local\logs\unity-6.5-pacing-matrix-editmode.log' `
  -quit
if ($LASTEXITCODE -ne 0) { throw 'EditMode diagnostics regression failed.' }
```

- [ ] **Step 2: Build once with one worker**

```powershell
& $unity -batchmode -nographics -accept-apiupdate `
  -job-worker-count 1 -background-job-worker-count 1 `
  -projectPath 'D:\Devs\Live2D\src\LanxiDesktop' `
  -executeMethod Lanxi.Editor.WindowsPrototypeBuilder.Build `
  -logFile 'D:\Devs\Live2D\.local\logs\unity-6.5-pacing-matrix-build.log' `
  -quit
if ($LASTEXITCODE -ne 0) { throw 'Pacing diagnostic build failed.' }
```

- [ ] **Step 3: Run the safe matrix**

```powershell
powershell -NoProfile -ExecutionPolicy Bypass `
  -File .\scripts\verification\Test-LanxiPhase1PacingMatrix.ps1 `
  -ExecutablePath .\artifacts\phase-1\LanxiPrototype.exe `
  -DurationSeconds 20
if ($LASTEXITCODE -ne 0) { throw 'Pacing matrix infrastructure failed.' }
```

Expected: `.local/evidence/phase-1-pacing-matrix.json` has `result=Diagnostic`, five or six cases, exact effective settings for every case, no cleanup error, and either one `selectedCandidate` or `null`.

- [ ] **Step 4: Confirm process cleanup and repository hygiene**

```powershell
$ownedPaths = @(
  (Resolve-Path '.\artifacts\phase-1\LanxiPrototype.exe').Path,
  (Resolve-Path '.\.local\tools\LanxiPhase1Target.exe').Path
)
$leftovers = @(Get-CimInstance Win32_Process | Where-Object {
  $_.ExecutablePath -in $ownedPaths
})
if ($leftovers.Count -ne 0) { throw 'Pacing matrix left owned processes running.' }
git diff --check
git status --short
```

- [ ] **Step 5: Replace stale profiling facts in the decision state**

Update `CURRENT-DECISION-STATE.md` with the exact matrix case values and recompute the mutually exclusive Bayesian weights. Preserve only facts that affect whether to suppress stationary moves, profile a Development Player, or prepare a Unity 6.3 A/B. Do not mark Gate 1 passed and do not copy raw sample arrays into the document.

- [ ] **Step 6: Commit Task 3**

```powershell
git add -- CURRENT-DECISION-STATE.md
git commit -m "docs: record frame pacing matrix decision"
```

---

### Task 4: Suppress redundant stationary window moves

**Files:**
- Create: `src/LanxiDesktop/Assets/Lanxi/Desktop/Overlay/WindowMovePolicy.cs`
- Create: `src/LanxiDesktop/Assets/Lanxi/Desktop/Overlay/WindowMovePolicy.cs.meta`
- Create: `src/LanxiDesktop/Assets/Lanxi/Tests/EditMode/WindowMovePolicyTests.cs`
- Create: `src/LanxiDesktop/Assets/Lanxi/Tests/EditMode/WindowMovePolicyTests.cs.meta`
- Modify: `src/LanxiDesktop/Assets/Lanxi/Prototype/PrototypeBootstrap.cs`

**Interfaces:**
- Produces: `WindowMovePolicy.ShouldMove(DesktopPoint current, DesktopPoint next) : bool`.
- Consumes: `DesktopPoint` value equality and `CriticallyDampedFollower.Step(...)`.

- [ ] **Step 1: Write the failing movement-policy tests**

Create `WindowMovePolicyTests.cs`:

```csharp
using Lanxi.Desktop.Geometry;
using Lanxi.Desktop.Overlay;
using NUnit.Framework;

namespace Lanxi.Tests.EditMode
{
    public sealed class WindowMovePolicyTests
    {
        [Test]
        public void StationaryPositionDoesNotRequireNativeMove()
        {
            var position = new DesktopPoint(120, 240);

            Assert.That(
                WindowMovePolicy.ShouldMove(position, position),
                Is.False);
        }

        [Test]
        public void ChangedPositionRequiresNativeMove()
        {
            Assert.That(
                WindowMovePolicy.ShouldMove(
                    new DesktopPoint(120, 240),
                    new DesktopPoint(121, 240)),
                Is.True);
        }
    }
}
```

Create the test meta file:

```yaml
fileFormatVersion: 2
guid: 3df30b78b7914b56b89b3e419274d946
```

- [ ] **Step 2: Run EditMode and verify RED**

Use the Task 1 Step 4 command with `unity-6.5-window-move-red.*` output names.

Expected: compilation fails only because `WindowMovePolicy` does not exist.

- [ ] **Step 3: Implement the minimal pure policy**

Create `WindowMovePolicy.cs`:

```csharp
using Lanxi.Desktop.Geometry;

namespace Lanxi.Desktop.Overlay
{
    public static class WindowMovePolicy
    {
        public static bool ShouldMove(
            DesktopPoint current,
            DesktopPoint next)
        {
            return current != next;
        }
    }
}
```

Create its meta file:

```yaml
fileFormatVersion: 2
guid: 1fe26aa01a77402188e53f38fa9962a5
```

- [ ] **Step 4: Apply the policy at the existing call site**

Replace the unconditional `overlayWindow.MoveTo(...)` in `PrototypeBootstrap.FollowTarget` with:

```csharp
var next = follower.Step(
    pet.TopLeft,
    desired,
    Time.unscaledDeltaTime);
if (WindowMovePolicy.ShouldMove(pet.TopLeft, next))
{
    overlayWindow.MoveTo(next);
}
```

Do not add a cached requested position; the current Win32 bounds remain authoritative so manual or external window movement can still be corrected.

- [ ] **Step 5: Run EditMode and PlayMode GREEN**

Run EditMode with `unity-6.5-window-move-green.*`, then:

```powershell
$unity = 'C:\Program Files\Unity\Hub\Editor\6000.5.8f1\Editor\Unity.exe'
& $unity -batchmode -nographics -accept-apiupdate `
  -projectPath 'D:\Devs\Live2D\src\LanxiDesktop' `
  -runTests -testPlatform PlayMode `
  -testResults 'D:\Devs\Live2D\.local\evidence\unity-6.5-window-move-playmode.xml' `
  -logFile 'D:\Devs\Live2D\.local\logs\unity-6.5-window-move-playmode.log' `
  -quit
if ($LASTEXITCODE -ne 0) { throw 'PlayMode window-move regression failed.' }
```

Expected: all EditMode tests pass and PlayMode remains `1/1`.

- [ ] **Step 6: Commit Task 4**

```powershell
git add -- `
  src/LanxiDesktop/Assets/Lanxi/Desktop/Overlay/WindowMovePolicy.cs `
  src/LanxiDesktop/Assets/Lanxi/Desktop/Overlay/WindowMovePolicy.cs.meta `
  src/LanxiDesktop/Assets/Lanxi/Tests/EditMode/WindowMovePolicyTests.cs `
  src/LanxiDesktop/Assets/Lanxi/Tests/EditMode/WindowMovePolicyTests.cs.meta `
  src/LanxiDesktop/Assets/Lanxi/Prototype/PrototypeBootstrap.cs
git commit -m "perf: skip stationary overlay moves"
```

---

### Task 5: Re-run the matrix and close the diagnostic decision

**Files:**
- Modify: `CURRENT-DECISION-STATE.md`
- Evidence only: `.local/evidence/phase-1-pacing-matrix.json`
- Evidence only: `.local/evidence/phase-1-manual.json`

**Interfaces:**
- Consumes: all Task 1-4 source and the matrix selection algorithm.
- Produces: the exact `(vSyncCount, targetFrameRate)` candidate for the follow-up plan, or a fail-closed profiler decision.

- [ ] **Step 1: Rebuild the optimized source**

Run Task 3 Step 2 with log name `unity-6.5-pacing-post-move-build.log`.

- [ ] **Step 2: Re-run the complete safe pacing matrix**

Run Task 3 Step 3. Do not reuse the pre-move candidate or manually choose a case.

Expected: the matrix replaces its local evidence with results bound to the optimized build.

- [ ] **Step 3: Re-run the 14-item desktop matrix**

```powershell
powershell -NoProfile -ExecutionPolicy Bypass `
  -File .\scripts\verification\Test-LanxiPhase1ManualMatrix.ps1 `
  -ExecutablePath .\artifacts\phase-1\LanxiPrototype.exe
if ($LASTEXITCODE -ne 0) { throw 'Desktop matrix regressed.' }
```

Expected: all 14 available checks pass, including move, resize, minimize, restore, and new-PID recovery; no owned process remains.

- [ ] **Step 4: Apply the evidence boundary**

Read `.local/evidence/phase-1-pacing-matrix.json`:

```powershell
$matrix = Get-Content -Raw -LiteralPath `
  '.\.local\evidence\phase-1-pacing-matrix.json' | ConvertFrom-Json
if ($matrix.result -ne 'Diagnostic') {
  throw 'Unexpected pacing matrix result.'
}
if ($null -eq $matrix.selectedCandidate) {
  Write-Output 'No candidate: stop for Development Player profiling plan.'
} else {
  $matrix.selectedCandidate | Format-List `
    name, effectiveVSyncCount, effectiveTargetFrameRate, aggregateFps, `
    averageCpuPercent, windowPassRatio
}
```

If `selectedCandidate` is null, stop without a 60-second canary, production change, Unity 6.3 switch, or beta push. If present, carry those exact values into the follow-up production-finalization plan; do not edit production defaults in this task.

- [ ] **Step 5: Synchronize the minimal decision state**

Replace pre-move values in `CURRENT-DECISION-STATE.md` with the post-move build hash, exact case table, selected candidate or profiler blocker, 14-item matrix result, and recomputed Bayesian action weights. Keep Gate 1 open because this plan does not run the production-default 600-second gate.

- [ ] **Step 6: Verify final diagnostic hygiene**

```powershell
git diff --check
git status --short
git ls-files | rg `
  '(^|/)(Library|Temp|Logs|\.local|artifacts)(/|$)|^src/LanxiDesktop/Assets/Live2D/'
```

Expected: only `CURRENT-DECISION-STATE.md` is pending; the forbidden tracked-path scan returns no matches.

- [ ] **Step 7: Commit Task 5**

If a candidate exists:

```powershell
git add -- CURRENT-DECISION-STATE.md
git commit -m "docs: select Unity 6.5 pacing candidate"
```

If no candidate exists:

```powershell
git add -- CURRENT-DECISION-STATE.md
git commit -m "docs: retain Unity performance profiling gate"
```

Use `docs/superpowers/specs/2026-08-14-unity-6-5-performance-remediation-design.md` plus the resulting decision state to write the follow-up plan. That plan must contain the exact selected values and cover production-default TDD, a 60-second 95%-window canary, the full 600-second gate, final verification, and the clean `beta` branch/tag push. If there is no candidate, write a Development Player profiling plan instead.
