# Lanxi Safe Runtime Verification Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Complete the remaining Phase 1 interaction, compositor, multi-monitor DPI, and 10-minute performance gates without reading or manipulating ChatGPT/Codex.

**Architecture:** A pure `PrototypeRuntimeOptions` parser supplies temporary process-name and interaction-mode overrides to the existing bootstrap. Verification scripts compile a uniquely named local WinForms target under `.local`, operate only that target and the exact Unity process they start, and persist bounded evidence under `.local/evidence`. Optional frame telemetry is emitted to the Unity player log so the runtime never accepts an arbitrary metrics output path.

**Tech Stack:** Unity `6000.5.8f1`, C# 9, NUnit/EditMode/PlayMode, Windows PowerShell 5.1, Win32 user32 APIs, System.Windows.Forms, D3D11, Cubism SDK for Unity `5-r.5` with the tracked compatibility patch.

## Global Constraints

- Default target processes remain exactly `ChatGPT` and `Codex`; default interaction mode remains `Smart`.
- Test overrides are command-line only and are never persisted.
- The process-name override accepts one non-empty value matching `^[A-Za-z0-9._-]+$`; duplicate options, empty values, unknown modes, and unknown options in the `--lanxi-` namespace fail closed.
- `FullClickThrough` maps to internal `OverlayInteractionMode.Passthrough`.
- Verification must never read window titles, UI trees, pixels, or network traffic from ChatGPT/Codex and must never move, resize, minimize, restore, click, or terminate those processes.
- Screenshots contain only a script-generated safe background plus the Unity window, or a frame exported directly from the Unity camera.
- Scripts terminate only exact PIDs they started and restore the mouse cursor in `finally`.
- Evidence, compiled helpers, SDK/Core bytes, logs, screenshots, and builds stay under `.local` or `artifacts` and remain untracked.
- Missing secondary hardware is `Unavailable`, never `Passed`.
- Do not activate Cubism PRO and do not begin Lanxi art or rigging in this plan.

## File Map

- Create `src/LanxiDesktop/Assets/Lanxi/Prototype/PrototypeRuntimeOptions.cs`: pure fail-closed argument parser and immutable runtime choices.
- Create `src/LanxiDesktop/Assets/Lanxi/Prototype/PrototypePerformanceProbe.cs`: optional once-per-second frame telemetry to the Unity log.
- Modify `src/LanxiDesktop/Assets/Lanxi/Prototype/PrototypeBootstrap.cs`: consume parsed options and install telemetry when requested.
- Create `src/LanxiDesktop/Assets/Lanxi/Tests/EditMode/PrototypeRuntimeOptionsTests.cs`: parser and invalid-input contracts.
- Create `src/LanxiDesktop/Assets/Lanxi/Tests/PlayMode/PrototypePerformanceProbeTests.cs`: deterministic telemetry accumulator contract.
- Create `scripts/verification/helpers/LanxiPhase1Target.cs`: uniquely named safe WinForms target with click logging and a non-sensitive test pattern.
- Create `scripts/verification/Test-LanxiPhase1ManualMatrix.ps1`: three-mode hit testing, transparent compositor capture, target lifecycle, monitor, and DPI matrix.
- Create `scripts/verification/Test-LanxiPhase1Performance.ps1`: 600-second process and frame-stability sampler.
- Modify `README.md`: exact safe matrix and performance commands.
- Modify `CURRENT-DECISION-STATE.md`: replace pending beliefs with current evidence and the recomputed gate decision.

---

### Task 1: Parse temporary verification options

**Files:**
- Create: `src/LanxiDesktop/Assets/Lanxi/Prototype/PrototypeRuntimeOptions.cs`
- Create: `src/LanxiDesktop/Assets/Lanxi/Prototype/PrototypeRuntimeOptions.cs.meta`
- Create: `src/LanxiDesktop/Assets/Lanxi/Tests/EditMode/PrototypeRuntimeOptionsTests.cs`
- Create: `src/LanxiDesktop/Assets/Lanxi/Tests/EditMode/PrototypeRuntimeOptionsTests.cs.meta`

**Interfaces:**
- Consumes: `Lanxi.Desktop.Overlay.OverlayInteractionMode`.
- Produces: `PrototypeRuntimeOptions.Parse(IEnumerable<string>)`, `IReadOnlyList<string> TargetProcessNames`, `OverlayInteractionMode InteractionMode`, and `bool EnableMetrics`.

- [ ] **Step 1: Write failing default and valid-override tests**

```csharp
[Test]
public void ParseUsesPrivateProductionDefaults()
{
    var options = PrototypeRuntimeOptions.Parse(new[] { "LanxiPrototype.exe" });
    Assert.That(options.TargetProcessNames, Is.EqualTo(new[] { "ChatGPT", "Codex" }));
    Assert.That(options.InteractionMode, Is.EqualTo(OverlayInteractionMode.Smart));
    Assert.That(options.EnableMetrics, Is.False);
}

[Test]
public void ParseAcceptsOneSafeTargetAndFullClickThroughAlias()
{
    var options = PrototypeRuntimeOptions.Parse(new[]
    {
        "LanxiPrototype.exe",
        "--lanxi-target-process=LanxiPhase1Target",
        "--lanxi-mode=FullClickThrough",
        "--lanxi-metrics"
    });
    Assert.That(options.TargetProcessNames, Is.EqualTo(new[] { "LanxiPhase1Target" }));
    Assert.That(options.InteractionMode, Is.EqualTo(OverlayInteractionMode.Passthrough));
    Assert.That(options.EnableMetrics, Is.True);
}
```

- [ ] **Step 2: Run EditMode to verify RED**

Run Unity `6000.5.8f1` EditMode to `.local/evidence/unity-6.5-runtime-options-red.xml`.

Expected: compilation fails only because `PrototypeRuntimeOptions` does not exist.

- [ ] **Step 3: Add failing invalid-input cases**

```csharp
[TestCase("--lanxi-target-process=")]
[TestCase("--lanxi-target-process=bad name")]
[TestCase("--lanxi-target-process=ChatGPT,Codex")]
[TestCase("--lanxi-mode=Unknown")]
[TestCase("--lanxi-unknown=value")]
public void ParseRejectsInvalidLanxiArguments(string argument)
{
    Assert.Throws<ArgumentException>(() =>
        PrototypeRuntimeOptions.Parse(new[] { "LanxiPrototype.exe", argument }));
}

[Test]
public void ParseRejectsDuplicateOverrides()
{
    Assert.Throws<ArgumentException>(() => PrototypeRuntimeOptions.Parse(new[]
    {
        "LanxiPrototype.exe",
        "--lanxi-mode=Smart",
        "--lanxi-mode=Interactive"
    }));
}
```

- [ ] **Step 4: Implement the minimal immutable parser**

```csharp
public sealed class PrototypeRuntimeOptions
{
    private static readonly string[] Defaults = { "ChatGPT", "Codex" };
    private static readonly Regex ProcessNamePattern =
        new("^[A-Za-z0-9._-]+$", RegexOptions.CultureInvariant);

    public IReadOnlyList<string> TargetProcessNames { get; }
    public OverlayInteractionMode InteractionMode { get; }
    public bool EnableMetrics { get; }

    private PrototypeRuntimeOptions(
        string[] targetProcessNames,
        OverlayInteractionMode interactionMode,
        bool enableMetrics)
    {
        TargetProcessNames = Array.AsReadOnly(
            (string[])targetProcessNames.Clone());
        InteractionMode = interactionMode;
        EnableMetrics = enableMetrics;
    }

    public static PrototypeRuntimeOptions Parse(IEnumerable<string> arguments)
    {
        var targets = (string[])Defaults.Clone();
        var mode = OverlayInteractionMode.Smart;
        var metrics = false;
        var targetSeen = false;
        var modeSeen = false;
        var metricsSeen = false;

        foreach (var argument in arguments ??
                 throw new ArgumentNullException(nameof(arguments)))
        {
            const string targetPrefix = "--lanxi-target-process=";
            const string modePrefix = "--lanxi-mode=";
            if (argument.StartsWith(
                    targetPrefix,
                    StringComparison.OrdinalIgnoreCase))
            {
                if (targetSeen)
                    throw new ArgumentException("Duplicate target override.");
                var value = argument.Substring(targetPrefix.Length);
                if (!ProcessNamePattern.IsMatch(value))
                    throw new ArgumentException("Invalid target process name.");
                targets = new[] { value };
                targetSeen = true;
            }
            else if (argument.StartsWith(
                         modePrefix,
                         StringComparison.OrdinalIgnoreCase))
            {
                if (modeSeen)
                    throw new ArgumentException("Duplicate mode override.");
                var value = argument.Substring(modePrefix.Length);
                mode = value.Equals("Interactive", StringComparison.OrdinalIgnoreCase)
                    ? OverlayInteractionMode.Interactive
                    : value.Equals("Smart", StringComparison.OrdinalIgnoreCase)
                        ? OverlayInteractionMode.Smart
                        : value.Equals("FullClickThrough", StringComparison.OrdinalIgnoreCase)
                            ? OverlayInteractionMode.Passthrough
                            : throw new ArgumentException("Unknown interaction mode.");
                modeSeen = true;
            }
            else if (argument.Equals(
                         "--lanxi-metrics",
                         StringComparison.OrdinalIgnoreCase))
            {
                if (metricsSeen)
                    throw new ArgumentException("Duplicate metrics option.");
                metrics = true;
                metricsSeen = true;
            }
            else if (argument.StartsWith(
                         "--lanxi-",
                         StringComparison.OrdinalIgnoreCase))
            {
                throw new ArgumentException($"Unknown Lanxi option: {argument}");
            }
        }

        return new PrototypeRuntimeOptions(targets, mode, metrics);
    }
}
```

- [ ] **Step 5: Run EditMode and verify GREEN**

Expected: all parser tests and the existing suite pass with no compiler error.

- [ ] **Step 6: Commit**

```powershell
git add src/LanxiDesktop/Assets/Lanxi/Prototype/PrototypeRuntimeOptions.cs* `
  src/LanxiDesktop/Assets/Lanxi/Tests/EditMode/PrototypeRuntimeOptionsTests.cs*
git commit -m "feat: parse safe prototype runtime options"
```

---

### Task 2: Wire options and frame telemetry into the prototype

**Files:**
- Create: `src/LanxiDesktop/Assets/Lanxi/Prototype/PrototypePerformanceProbe.cs`
- Create: `src/LanxiDesktop/Assets/Lanxi/Prototype/PrototypePerformanceProbe.cs.meta`
- Modify: `src/LanxiDesktop/Assets/Lanxi/Prototype/PrototypeBootstrap.cs`
- Create: `src/LanxiDesktop/Assets/Lanxi/Tests/EditMode/PrototypePerformanceAccumulatorTests.cs`
- Create: `src/LanxiDesktop/Assets/Lanxi/Tests/EditMode/PrototypePerformanceAccumulatorTests.cs.meta`

**Interfaces:**
- Consumes: `PrototypeRuntimeOptions.Parse(Environment.GetCommandLineArgs())`.
- Produces: `PrototypePerformanceAccumulator.AddFrame(float)`, `TryCompleteWindow(float, out PrototypeFrameWindow)`, and log lines beginning `LANXI_METRICS`.

- [ ] **Step 1: Write the failing accumulator test**

```csharp
[Test]
public void AccumulatorCompletesOneSecondWindowWithoutLosingFrames()
{
    var accumulator = new PrototypePerformanceAccumulator();
    for (var index = 0; index < 30; index++)
    {
        accumulator.AddFrame(1f / 30f);
    }

    Assert.That(
        accumulator.TryCompleteWindow(1f, out var window),
        Is.True);
    Assert.That(window.FrameCount, Is.EqualTo(30));
    Assert.That(window.AverageFps, Is.EqualTo(30f).Within(0.01f));
    Assert.That(window.MaximumFrameMilliseconds, Is.EqualTo(1000f / 30f).Within(0.01f));
}
```

- [ ] **Step 2: Run EditMode and verify RED**

Expected: compilation fails because the accumulator and frame-window types do not exist.

- [ ] **Step 3: Implement accumulator and MonoBehaviour probe**

```csharp
public readonly struct PrototypeFrameWindow
{
    public int FrameCount { get; }
    public float AverageFps { get; }
    public float MaximumFrameMilliseconds { get; }
}

public sealed class PrototypePerformanceProbe : MonoBehaviour
{
    private readonly PrototypePerformanceAccumulator accumulator = new();

    private void Update()
    {
        accumulator.AddFrame(Time.unscaledDeltaTime);
        if (accumulator.TryCompleteWindow(Time.unscaledTime, out var window))
        {
            Debug.Log(
                $"LANXI_METRICS elapsed={Time.unscaledTime:F3} " +
                $"frames={window.FrameCount} fps={window.AverageFps:F3} " +
                $"maxFrameMs={window.MaximumFrameMilliseconds:F3}");
        }
    }
}
```

- [ ] **Step 4: Wire bootstrap options**

In `Awake()`, parse once after camera validation and before any Win32 adapter is constructed:

```csharp
var options = PrototypeRuntimeOptions.Parse(Environment.GetCommandLineArgs());
interactionMode = options.InteractionMode;
allowedProcesses = options.TargetProcessNames;
overlayWindow.Apply(interactionMode, false);
if (options.EnableMetrics)
{
    gameObject.AddComponent<PrototypePerformanceProbe>();
}
```

Replace the static process array and both hard-coded `Smart` uses with the parsed fields. Invalid options must throw before changing a window style.

- [ ] **Step 5: Run EditMode and PlayMode to verify GREEN**

Expected: all tests pass; default PlayMode still finds one model and active bootstrap.

- [ ] **Step 6: Build and run a 10-second telemetry canary**

Build with the documented one-worker Unity 6.5 command. Start the exact artifact with `--lanxi-target-process=LanxiPhase1Target --lanxi-mode=FullClickThrough --lanxi-metrics`, stop its exact PID after 10 seconds, and require at least eight well-formed `LANXI_METRICS` lines.

- [ ] **Step 7: Commit**

```powershell
git add src/LanxiDesktop/Assets/Lanxi/Prototype `
  src/LanxiDesktop/Assets/Lanxi/Tests/EditMode
git commit -m "feat: expose safe runtime verification telemetry"
```

---

### Task 3: Automate the safe manual matrix

**Files:**
- Create: `scripts/verification/helpers/LanxiPhase1Target.cs`
- Create: `scripts/verification/Test-LanxiPhase1ManualMatrix.ps1`
- Create: `tests/verification/Test-LanxiPhase1ManualMatrixContract.ps1`

**Interfaces:**
- Consumes: `LanxiPrototype.exe`, `--lanxi-target-process`, and `--lanxi-mode`.
- Produces: `.local/evidence/phase-1-manual.json` and safe PNG captures under `.local/evidence`.

- [ ] **Step 1: Write the failing PowerShell contract test**

The test parses the script AST and source text, then requires:

```powershell
$required = @(
  'phase-1-manual.json',
  'SetThreadDpiAwarenessContext',
  'LanxiPhase1Target',
  '--lanxi-target-process=LanxiPhase1Target',
  '--lanxi-mode=Interactive',
  '--lanxi-mode=FullClickThrough',
  '--lanxi-mode=Smart',
  'finally',
  'Unavailable'
)
foreach ($value in $required) {
    if ($source -notlike "*$value*") { throw "Missing contract: $value" }
}
if ($source -match 'MainWindowTitle|CopyFromScreen.*ChatGPT|CopyFromScreen.*Codex') {
    throw 'The matrix must not read titles or capture real target content.'
}
```

- [ ] **Step 2: Run the contract and verify RED**

Run `powershell -NoProfile -ExecutionPolicy Bypass -File tests/verification/Test-LanxiPhase1ManualMatrixContract.ps1`.

Expected: fail because the matrix script does not exist.

- [ ] **Step 3: Create the uniquely named safe target**

`LanxiPhase1Target.cs` is a Windows Forms executable with this public behavior:

```csharp
[STAThread]
public static void Main(string[] args)
{
    Application.EnableVisualStyles();
    Application.Run(new SafeTargetForm(ParseLogPath(args)));
}
```

The form uses a fixed checkerboard/cyan background, shows the text `LANXI SAFE TARGET`, appends `READY <pid>` and `CLICK <utc>` to its own `.local` log, and contains no external content.

- [ ] **Step 4: Implement fail-closed process ownership helpers**

The PowerShell script must:

1. resolve repository, artifact, `.local/tools`, `.local/logs`, and `.local/evidence` paths;
2. compile the helper to `.local/tools/LanxiPhase1Target.exe` when its source SHA changes;
3. return `{ Process, Id, Path, MainWindowHandle }` from each start helper;
4. verify the executable path and PID before every mutation;
5. stop only stored PIDs in `finally`;
6. save and restore the cursor;
7. call `SetThreadDpiAwarenessContext(new IntPtr(-4))` around every coordinate, hit-test, and capture operation.

- [ ] **Step 5: Implement three-mode hit testing**

For each mode, start a fresh prototype with a deliberately missing target override, place the safe target directly behind it, and verify:

```text
Interactive:        WS_EX_TRANSPARENT clear; model-center hit PID = Unity PID
FullClickThrough:   WS_EX_TRANSPARENT set; model-center hit PID = safe-target PID; click count +1
Smart outside:      WS_EX_TRANSPARENT set; corner hit PID = safe-target PID; click count +1
Smart model center: WS_EX_TRANSPARENT clear; center hit PID = Unity PID; safe click count unchanged
```

Capture each mode using only the verified rectangle occupied by the safe target and prototype. Require the screenshot bounds to be positive and no larger than 1600 x 1600.

- [ ] **Step 6: Implement target lifecycle and monitor checks**

Start Smart mode with `--lanxi-target-process=LanxiPhase1Target`, then record explicit results for:

- initial visible docking;
- move by at least 160 physical pixels and follower convergence within 3 seconds;
- resize while keeping the prototype alive and on a valid work area;
- minimize, wait through detach grace, and keep Unity alive;
- restore at a new position and observe renewed movement;
- stop safe target, start a new PID at a new position, and observe recovery;
- primary monitor DPI;
- each additional monitor returned by `EnumDisplayMonitors`;
- target missing at startup;
- Unity exit leaves the safe target alive, then the harness stops it explicitly.

- [ ] **Step 7: Write bounded evidence**

Write UTF-8 without BOM to `.local/evidence/phase-1-manual.json`:

```json
{
  "result": "Passed",
  "checks": [
    { "name": "interactive-hit", "status": "Passed", "evidence": {} },
    { "name": "secondary-monitor", "status": "Unavailable", "evidence": { "monitorCount": 1 } }
  ],
  "privacy": {
    "titlesRead": false,
    "realTargetsMutated": false,
    "captureSource": "safe-target-only"
  }
}
```

Overall result is `Failed` if any check is `Failed`; `Unavailable` is preserved but does not become `Passed`.

- [ ] **Step 8: Run contract and manual matrix**

Expected: contract passes; every available matrix item passes; no owned process remains; ChatGPT/Codex are not enumerated by the harness.

- [ ] **Step 9: Commit**

```powershell
git add scripts/verification/Test-LanxiPhase1ManualMatrix.ps1 `
  scripts/verification/helpers/LanxiPhase1Target.cs `
  tests/verification/Test-LanxiPhase1ManualMatrixContract.ps1
git commit -m "test: automate safe desktop interaction matrix"
```

---

### Task 4: Run the 10-minute performance gate

**Files:**
- Create: `scripts/verification/Test-LanxiPhase1Performance.ps1`
- Create: `tests/verification/Test-LanxiPhase1PerformanceContract.ps1`

**Interfaces:**
- Consumes: `LanxiPrototype.exe`, safe target helper, and `LANXI_METRICS` player-log lines.
- Produces: `.local/evidence/phase-1-performance.json`.

- [ ] **Step 1: Write the failing performance-script contract**

Require exact duration and thresholds:

```powershell
$required = @(
  '[int] $DurationSeconds = 600',
  '600MB',
  '5',
  '29',
  'LANXI_METRICS',
  'phase-1-performance.json',
  'finally'
)
foreach ($value in $required) {
    if ($source -notlike "*$value*") { throw "Missing contract: $value" }
}
```

- [ ] **Step 2: Run contract and verify RED**

Expected: fail because the performance script does not exist.

- [ ] **Step 3: Implement one-second process sampling**

Start the safe target and prototype in FullClickThrough mode with metrics enabled. Once per second, sample exact process PID:

```powershell
$cpuPercent = 100.0 * (
    ($current.TotalProcessorTime - $previous.TotalProcessorTime).TotalSeconds /
    $elapsed.TotalSeconds /
    [Environment]::ProcessorCount)
$sample = [ordered]@{
    elapsedSeconds = $elapsedFromStart.TotalSeconds
    workingSetBytes = $current.WorkingSet64
    cpuPercent = $cpuPercent
    responding = $current.Responding
}
```

Run exactly `$DurationSeconds`, default `600`. A shorter value is permitted only for a canary and cannot close the gate.

- [ ] **Step 4: Parse frame telemetry and decide thresholds**

Discard the first 60 seconds for steady-state memory and CPU. Require:

- maximum steady-state working set `<= 629145600` bytes;
- average steady-state CPU `<= 5.0` percent;
- aggregate frame rate `>= 29.0` FPS;
- at least 95 percent of one-second frame windows `>= 27` frames;
- process remains responsive and alive for the full duration.

Write raw samples plus summary and threshold booleans to `.local/evidence/phase-1-performance.json`.

- [ ] **Step 5: Run a 15-second canary**

Expected: script ownership, log parsing, and cleanup pass; evidence explicitly says `Canary`, not `Passed`.

- [ ] **Step 6: Run the full 600-second gate**

Use the secondary display when available and FullClickThrough mode so the window never blocks input. Send progress updates at least once per minute without activating any test window.

Expected: `result=Passed`; no exact-owned process remains.

- [ ] **Step 7: Commit**

```powershell
git add scripts/verification/Test-LanxiPhase1Performance.ps1 `
  tests/verification/Test-LanxiPhase1PerformanceContract.ps1
git commit -m "test: measure prototype runtime budget"
```

---

### Task 5: Close or retain Gate 1 from current evidence

**Files:**
- Modify: `README.md`
- Modify: `CURRENT-DECISION-STATE.md`

**Interfaces:**
- Consumes: final EditMode, PlayMode, build, smoke, manual-matrix, screenshot, and performance evidence.
- Produces: one current Bayesian decision and a clean source commit.

- [ ] **Step 1: Run the complete final suite**

Run:

1. PowerShell verification contract tests;
2. Unity 6.5 EditMode;
3. Unity 6.5 PlayMode;
4. deterministic one-worker Windows x64 build;
5. bounded smoke test;
6. safe manual matrix;
7. 600-second performance gate.

Expected: every available check passes and every unavailable hardware item remains explicit.

- [ ] **Step 2: Update README**

Document the two temporary runtime options, safe matrix command, 600-second performance command, local-only evidence paths, one-worker build requirement, and privacy boundary.

- [ ] **Step 3: Replace the minimal decision state**

`CURRENT-DECISION-STATE.md` must contain only:

- active Unity/Cubism versions and compatibility patch identity;
- current source commit/base identity without a self-referential hash promise;
- exact final test counts and evidence files;
- build SHA-256;
- manual-matrix result including unavailable hardware;
- performance summary;
- remaining blockers;
- recomputed hypotheses and normalized posterior weights.

- [ ] **Step 4: Verify repository hygiene**

```powershell
git status --short
git diff --check
git ls-files | rg '(^|/)(Library|Temp|Logs|\.local|artifacts)(/|$)|^src/LanxiDesktop/Assets/Live2D/'
```

Expected: only intended source/docs changes are present; the tracked forbidden-path scan returns no matches.

- [ ] **Step 5: Commit**

```powershell
git add README.md CURRENT-DECISION-STATE.md
git commit -m "docs: record Phase 1 runtime gate"
```

- [ ] **Step 6: Gate decision**

Close Gate 1 only if automated tests, build, bounded smoke, every available manual-matrix item, and the full 600-second performance thresholds pass. Otherwise retain Phase 1 with the exact failing invariant and do not begin art or activate Cubism PRO.
