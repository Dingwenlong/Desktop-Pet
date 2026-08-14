# Lanxi Phase 1 Runtime Prototype Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Establish a reproducible Unity/Cubism toolchain and prove that a legal sample model can run in a transparent, topmost, controllable Windows overlay that detects and follows ChatGPT/Codex windows on the target computer.

**Architecture:** Keep platform-independent placement, selection, interaction-policy, and habitat-state logic in small C# units covered by EditMode tests. Put all Win32 calls behind adapters, restore the proprietary Cubism SDK from a user-approved local package, and use a generated prototype scene only after toolchain and license gates pass.

**Tech Stack:** PowerShell 5.1, Git, Unity 6.3 LTS `6000.3.11f1`, Universal Render Pipeline, C#, Unity Test Framework, Live2D Cubism 5 SDK for Unity R5, Win32 User32/DWM APIs.

## Active Execution Override (2026-08-14)

The user explicitly chose to trial the already installed Unity `6000.5.8f1` before installing `6000.3.11f1`. For this trial, use `C:\Program Files\Unity\Hub\Editor\6000.5.8f1\Editor\Unity.exe` as an exact provisional runtime. Keep `6000.3.11f1` as the immediate fallback if URP creation, Cubism R5 import/sample rendering, D3D11 transparency, Windows x64 build, or bounded smoke tests fail for a version-sensitive reason. This override controls current execution but does not amend the approved design baseline until Gate 1 compatibility evidence passes.

## Global Constraints

- Project root is exactly `D:\Devs\Live2D`; Unity project root is `D:\Devs\Live2D\src\LanxiDesktop`.
- The approved design source is `C:\Users\jimmy\Documents\Codex\2026-08-14\project-delivery-hub-plugin-project-delivery\outputs\2026-08-14-lanxi-live2d-unity-design.md`, SHA-256 `4EB7B83FCED7701AFD68DF4561B36C43A349128B0A5848C267FB347B0AA3F28E`.
- Use Unity 6.3 LTS `6000.3.11f1`, URP, Windows x64, D3D11, windowed mode, linear color space, and run-in-background.
- Phase 1 uses an official Live2D sample model only; it does not create or rig the formal Lanxi model.
- Do not activate the Cubism PRO trial during Phase 1.
- Do not modify ChatGPT/Codex, read titles/content, capture UI, intercept traffic, or listen on non-loopback interfaces.
- Identify target windows by configured process name and Win32 metadata, never by chat text.
- Camera, microphone, WASAPI, MotionSync, formal status bridge, and production smart Hit Areas are outside Phase 1.
- Phase 1 may prove full-window click-through and model-bounds smart toggling; production Cubism Hit Area precision remains a Phase 4 deliverable.
- System installers require official origin, valid Authenticode signature, recorded SHA-256, recoverable uninstall path, authoritative post-install reread, and user-performed EULA/sign-in/license actions.
- Keep installers, SDK packages, Unity `Library`, logs, builds, screenshots, and local evidence under `.local` or `artifacts`; never commit them.
- Use TDD for all deterministic code. Every task ends in a reviewable commit after its tests pass.

---

## File Map

### Project governance

- `CURRENT-DECISION-STATE.md`: replace-in-place minimal current decision state.
- `README.md`: build, restore, test, run, privacy, and license entry points.
- `.gitignore`: Unity and local-evidence exclusions.
- `docs/superpowers/specs/2026-08-14-lanxi-live2d-unity-design.md`: approved UTF-8 design snapshot, verified by normalized content hash while retaining the authoritative raw-source hash.
- `docs/third-party/live2d.md`: accepted package identity, hashes, notices, and restore instructions without redistributing installers.

### Toolchain

- `config/toolchain.requirements.json`: machine-readable expected versions and paths.
- `scripts/toolchain/Lanxi.Toolchain.psm1`: discovery and signature-validation functions.
- `scripts/toolchain/Export-LanxiToolchainState.ps1`: emits local JSON evidence.
- `tests/toolchain/Run-ToolchainTests.ps1`: dependency-free PowerShell test runner.
- `.local/installers/`: official signed installers; ignored.
- `.local/sdk/`: accepted Cubism SDK package; ignored.
- `.local/evidence/`: machine-local validation output; ignored.

### Unity source

- `src/LanxiDesktop/Assets/Lanxi/Runtime/Lanxi.Runtime.asmdef`: runtime assembly.
- `src/LanxiDesktop/Assets/Lanxi/Editor/Lanxi.Editor.asmdef`: editor/build assembly.
- `src/LanxiDesktop/Assets/Lanxi/Tests/EditMode/Lanxi.Tests.EditMode.asmdef`: EditMode tests.
- `src/LanxiDesktop/Assets/Lanxi/Tests/PlayMode/Lanxi.Tests.PlayMode.asmdef`: PlayMode tests.
- `src/LanxiDesktop/Assets/Lanxi/Desktop/Geometry/DesktopRect.cs`: immutable desktop rectangle value.
- `src/LanxiDesktop/Assets/Lanxi/Desktop/Geometry/DesktopPoint.cs`: immutable screen point value.
- `src/LanxiDesktop/Assets/Lanxi/Desktop/Placement/DockAnchor.cs`: allowed prototype anchors.
- `src/LanxiDesktop/Assets/Lanxi/Desktop/Placement/DockPlacementSolver.cs`: safe anchor placement.
- `src/LanxiDesktop/Assets/Lanxi/Desktop/Windows/WindowSnapshot.cs`: content-free target-window state.
- `src/LanxiDesktop/Assets/Lanxi/Desktop/Windows/IWindowSystem.cs`: platform boundary.
- `src/LanxiDesktop/Assets/Lanxi/Desktop/Windows/TargetWindowSelector.cs`: deterministic target selection.
- `src/LanxiDesktop/Assets/Lanxi/Desktop/Windows/Win32WindowSystem.cs`: Win32 enumeration and DPI adapter.
- `src/LanxiDesktop/Assets/Lanxi/Desktop/Overlay/OverlayInteractionMode.cs`: interaction modes.
- `src/LanxiDesktop/Assets/Lanxi/Desktop/Overlay/WindowStylePolicy.cs`: pure extended-style calculation.
- `src/LanxiDesktop/Assets/Lanxi/Desktop/Overlay/Win32OverlayWindow.cs`: Unity window style/DWM adapter.
- `src/LanxiDesktop/Assets/Lanxi/Desktop/Overlay/IHitRegionProvider.cs`: prototype screen-space hit boundary.
- `src/LanxiDesktop/Assets/Lanxi/Desktop/Overlay/SmartClickThroughController.cs`: dynamic click-through switch.
- `src/LanxiDesktop/Assets/Lanxi/Desktop/Habitat/HabitatMode.cs`: dock/free lifecycle states.
- `src/LanxiDesktop/Assets/Lanxi/Desktop/Habitat/HabitatStateMachine.cs`: deterministic transitions.
- `src/LanxiDesktop/Assets/Lanxi/Desktop/Habitat/CriticallyDampedFollower.cs`: elastic position follower.
- `src/LanxiDesktop/Assets/Lanxi/Prototype/PrototypeBootstrap.cs`: scene composition root.
- `src/LanxiDesktop/Assets/Lanxi/Editor/LanxiProjectSetup.cs`: reproducible Unity settings.
- `src/LanxiDesktop/Assets/Lanxi/Editor/PrototypeSceneBuilder.cs`: sample-model scene generation.
- `src/LanxiDesktop/Assets/Lanxi/Editor/WindowsPrototypeBuilder.cs`: deterministic Windows x64 build.

---

### Task 1: Establish the repository and approved-source baseline

**Files:**
- Create: `.gitignore`
- Create: `.gitattributes`
- Create: `README.md`
- Create: `docs/superpowers/specs/2026-08-14-lanxi-live2d-unity-design.md`
- Modify: `CURRENT-DECISION-STATE.md`

**Interfaces:**
- Consumes: approved design file and SHA-256 from Global Constraints.
- Produces: a Git repository whose canonical in-project spec has normalized UTF-8 SHA-256 `2B8BB543DE93FD7EC7B8A9F9930312A5E75134BD7B4BFC31C3BED255D67952A6` and whose generated/local paths are excluded. The external authority retains raw SHA-256 `4EB7B83FCED7701AFD68DF4561B36C43A349128B0A5848C267FB347B0AA3F28E`.

- [ ] **Step 1: Initialize Git and verify the starting tree**

Run:

```powershell
Set-Location -LiteralPath 'D:\Devs\Live2D'
git init -b main
git status --short --branch
```

Expected: a new repository with only the planning and decision-state files shown as untracked; no Unity-generated directories exist.

- [ ] **Step 2: Add the approved specification with normalized UTF-8 identity**

Read the approved source file, then use `apply_patch` to create `docs/superpowers/specs/2026-08-14-lanxi-live2d-unity-design.md` with identical UTF-8 text. Do not use `Copy-Item` or leave a backup copy. Normalize only trailing CR/LF for the project-copy comparison; do not normalize internal whitespace or line endings.

Run:

```powershell
$source = 'C:\Users\jimmy\Documents\Codex\2026-08-14\project-delivery-hub-plugin-project-delivery\outputs\2026-08-14-lanxi-live2d-unity-design.md'
$target = 'D:\Devs\Live2D\docs\superpowers\specs\2026-08-14-lanxi-live2d-unity-design.md'
$utf8 = [Text.UTF8Encoding]::new($false)
$sourceText = [IO.File]::ReadAllText($source, $utf8).TrimEnd([char[]]@("`r","`n"))
$targetText = [IO.File]::ReadAllText($target, $utf8).TrimEnd([char[]]@("`r","`n"))
$sha = [Security.Cryptography.SHA256]::Create()
$sourceNormalized = ([BitConverter]::ToString($sha.ComputeHash($utf8.GetBytes($sourceText)))).Replace('-','')
$targetNormalized = ([BitConverter]::ToString($sha.ComputeHash($utf8.GetBytes($targetText)))).Replace('-','')
[pscustomobject]@{
    SourceRaw = (Get-FileHash -Algorithm SHA256 -LiteralPath $source).Hash
    SourceNormalized = $sourceNormalized
    TargetNormalized = $targetNormalized
    Match = $sourceNormalized -eq $targetNormalized
} | Format-List
```

Expected: `SourceRaw` is `4EB7B83FCED7701AFD68DF4561B36C43A349128B0A5848C267FB347B0AA3F28E`; both normalized hashes are `2B8BB543DE93FD7EC7B8A9F9930312A5E75134BD7B4BFC31C3BED255D67952A6`; `Match` is `True`.

- [ ] **Step 3: Add exact line-ending and Unity/local exclusions**

Create `.gitattributes` with project text normalized to LF and common art/runtime package extensions marked binary. This repository-level rule overrides the machine's `core.autocrlf=true` without changing global Git configuration.

Create `.gitignore` with:

```gitignore
.local/
artifacts/
src/LanxiDesktop/[Ll]ibrary/
src/LanxiDesktop/[Tt]emp/
src/LanxiDesktop/[Oo]bj/
src/LanxiDesktop/[Ll]ogs/
src/LanxiDesktop/[Uu]ser[Ss]ettings/
src/LanxiDesktop/[Mm]emoryCaptures/
src/LanxiDesktop/Build/
src/LanxiDesktop/Builds/
src/LanxiDesktop/*.csproj
src/LanxiDesktop/*.sln
src/LanxiDesktop/.vs/
src/LanxiDesktop/Assets/Live2D/
*.user
*.pidb
*.booproj
*.svd
*.pdb
*.mdb
*.opendb
*.VC.db
```

- [ ] **Step 4: Add the repository entry point**

Create `README.md` with these exact sections: `Purpose`, `Privacy Boundary`, `Prerequisites`, `Restore Toolchain`, `Restore Cubism SDK`, `Run Tests`, `Build Prototype`, `Local Evidence`, and `Licenses`. State that `.local/sdk` and `Assets/Live2D` are intentionally untracked and must be restored only after the user accepts Live2D terms.

- [ ] **Step 5: Verify delivery hygiene**

Run:

```powershell
rg --files -g '*.bak' -g '*.before_*' -g '*backup*' -g '!CURRENT-DECISION-STATE.md' .
git status --short
```

Expected: the first command returns no files; status contains only intended governance, spec, plan, README, and ignore files.

- [ ] **Step 6: Commit the baseline**

```powershell
git add .gitattributes .gitignore README.md CURRENT-DECISION-STATE.md docs
git commit -m "chore: establish Lanxi project baseline"
git switch -c feature/lanxi-phase1
git status --short --branch
```

Expected: the baseline commit is on `main`, then all implementation after Task 1 proceeds on `feature/lanxi-phase1` in the user-designated project directory.

---

### Task 2: Build a deterministic, read-only toolchain audit

**Files:**
- Create: `config/toolchain.requirements.json`
- Create: `scripts/toolchain/Lanxi.Toolchain.psm1`
- Create: `scripts/toolchain/Export-LanxiToolchainState.ps1`
- Create: `tests/toolchain/Run-ToolchainTests.ps1`

**Interfaces:**
- Consumes: `config/toolchain.requirements.json` and the local machine.
- Produces: `Get-LanxiToolchainState -RequirementsPath <path>` returning objects with `Id`, `RequiredVersion`, `DetectedVersion`, `Path`, `Installed`, and `MeetsRequirement`; export writes only `.local/evidence/toolchain-state.json`.

- [ ] **Step 1: Write the failing PowerShell tests**

Create `tests/toolchain/Run-ToolchainTests.ps1` with dependency-free assertions:

```powershell
$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
Import-Module (Join-Path $root 'scripts\toolchain\Lanxi.Toolchain.psm1') -Force

function Assert-True([bool]$Value, [string]$Message) {
    if (-not $Value) { throw "ASSERT TRUE FAILED: $Message" }
}

function Assert-Equal($Expected, $Actual, [string]$Message) {
    if ($Expected -ne $Actual) { throw "ASSERT EQUAL FAILED: $Message expected=$Expected actual=$Actual" }
}

$fixture = Join-Path $TestDrive 'requirements.json'
@'
{"schemaVersion":1,"tools":[{"id":"git","requiredVersion":"2.54.0","commands":["git"],"paths":[]}]}
'@ | Set-Content -LiteralPath $fixture -Encoding UTF8

$state = @(Get-LanxiToolchainState -RequirementsPath $fixture)
Assert-Equal 1 $state.Count 'one requirement returns one state row'
Assert-Equal 'git' $state[0].Id 'tool id is preserved'
Assert-True $state[0].Installed 'installed git is detected'
Assert-True ($state[0].Path -like '*git.exe') 'resolved path is executable'
Write-Host 'PASS Run-ToolchainTests'
```

Because PowerShell 5.1 has no built-in `$TestDrive`, initialize it at the top of the final file as a unique directory under `$env:TEMP`, validate it is under the OS temp root, and remove only that exact directory in `finally`.

- [ ] **Step 2: Run the test to verify it fails**

Run:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\tests\toolchain\Run-ToolchainTests.ps1
```

Expected: FAIL because `Lanxi.Toolchain.psm1` does not exist.

- [ ] **Step 3: Define the required toolchain**

Create `config/toolchain.requirements.json`:

```json
{
  "schemaVersion": 1,
  "tools": [
    {
      "id": "git",
      "requiredVersion": "2.54.0",
      "commands": ["git"],
      "paths": ["C:\\Program Files\\Git\\cmd\\git.exe"]
    },
    {
      "id": "unity-hub",
      "requiredVersion": "3.0.0",
      "commands": ["UnityHub"],
      "paths": ["C:\\Program Files\\Unity Hub\\Unity Hub.exe"]
    },
    {
      "id": "unity-editor",
      "requiredVersion": "6000.3.11f1",
      "commands": ["Unity"],
      "paths": ["D:\\Tools\\Unity\\Hub\\Editor\\6000.3.11f1\\Editor\\Unity.exe"]
    },
    {
      "id": "cubism-editor",
      "requiredVersion": "5.3.0",
      "commands": ["CubismEditor"],
      "paths": ["C:\\Program Files\\Live2D Cubism 5.0\\CubismEditor5.exe"]
    }
  ],
  "policy": {
    "cubismChannel": "stable",
    "cubismTrialMustRemainInactive": true,
    "unityInstallRoot": "D:\\Tools\\Unity\\Hub\\Editor",
    "localEvidenceRoot": ".local\\evidence"
  }
}
```

The Cubism version is a minimum compatibility floor. At installation time record the exact stable version offered by the official download page; do not install alpha/beta merely because it is newer.

- [ ] **Step 4: Implement discovery without changing PATH or registry**

Create `scripts/toolchain/Lanxi.Toolchain.psm1` with:

```powershell
Set-StrictMode -Version Latest

function Get-ExecutableVersion {
    param([Parameter(Mandatory)][string]$Path)
    $item = Get-Item -LiteralPath $Path -ErrorAction Stop
    $version = $item.VersionInfo.ProductVersion
    if ([string]::IsNullOrWhiteSpace($version)) { $version = $item.VersionInfo.FileVersion }
    return [string]$version
}

function Resolve-ToolExecutable {
    param([string[]]$Commands, [string[]]$Paths)
    foreach ($path in @($Paths)) {
        if ($path -and (Test-Path -LiteralPath $path -PathType Leaf)) {
            return (Resolve-Path -LiteralPath $path).Path
        }
    }
    foreach ($name in @($Commands)) {
        $command = Get-Command $name -ErrorAction SilentlyContinue | Select-Object -First 1
        if ($command -and $command.Source) { return $command.Source }
    }
    return $null
}

function Get-LanxiToolchainState {
    [CmdletBinding()]
    param([Parameter(Mandatory)][string]$RequirementsPath)
    $requirements = Get-Content -LiteralPath $RequirementsPath -Raw -Encoding UTF8 | ConvertFrom-Json
    if ($requirements.schemaVersion -ne 1) { throw "Unsupported schemaVersion: $($requirements.schemaVersion)" }
    foreach ($tool in $requirements.tools) {
        $path = Resolve-ToolExecutable -Commands $tool.commands -Paths $tool.paths
        $detected = if ($path) { Get-ExecutableVersion -Path $path } else { $null }
        $meets = $false
        if ($detected) {
            $requiredDigits = [regex]::Match([string]$tool.requiredVersion, '\d+(\.\d+){1,3}').Value
            $detectedDigits = [regex]::Match([string]$detected, '\d+(\.\d+){1,3}').Value
            if ($requiredDigits -and $detectedDigits) { $meets = [version]$detectedDigits -ge [version]$requiredDigits }
        }
        [pscustomobject]@{
            Id = [string]$tool.id
            RequiredVersion = [string]$tool.requiredVersion
            DetectedVersion = $detected
            Path = $path
            Installed = [bool]$path
            MeetsRequirement = $meets
        }
    }
}

Export-ModuleMember -Function Get-LanxiToolchainState
```

- [ ] **Step 5: Run the test and inspect the real audit**

Run:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\tests\toolchain\Run-ToolchainTests.ps1
Import-Module .\scripts\toolchain\Lanxi.Toolchain.psm1 -Force
Get-LanxiToolchainState -RequirementsPath .\config\toolchain.requirements.json | Format-Table -AutoSize
```

Expected: tests PASS; Git passes; Unity Hub, Unity Editor, and Cubism Editor report absent before installation.

- [ ] **Step 6: Add the local evidence exporter**

Create `scripts/toolchain/Export-LanxiToolchainState.ps1` so it resolves the repository root from `$PSScriptRoot`, validates `.local\evidence` stays under that root, creates it, and writes UTF-8 JSON from `Get-LanxiToolchainState`. It must not modify PATH, registry, services, startup entries, or installers.

- [ ] **Step 7: Commit the audit**

```powershell
git add config scripts/toolchain tests/toolchain
git commit -m "test: add deterministic toolchain audit"
```

---

### Task 3: Stage and verify installers, then stop for user license actions

**Files:**
- Modify: `scripts/toolchain/Lanxi.Toolchain.psm1`
- Modify: `tests/toolchain/Run-ToolchainTests.ps1`
- Create: `docs/third-party/live2d.md`
- Create locally only: `.local/installers/UnityHubSetup.exe`
- Create locally only: `.local/installers/CubismEditorSetup.exe`

**Interfaces:**
- Consumes: a downloaded installer path and allowed publisher pattern.
- Produces: `Test-LanxiInstaller -Path <path> -PublisherPattern <regex>` with `Exists`, `SignatureValid`, `PublisherAccepted`, `SignerSubject`, and `Sha256`; it never starts the installer.

- [ ] **Step 1: Write failing pure-policy tests**

Add tests for a new exported function:

```powershell
Assert-True (Test-LanxiPublisher -Subject 'CN=Unity Technologies ApS, O=Unity Technologies ApS' -PublisherPattern 'Unity Technologies') 'Unity signer accepted'
Assert-True (Test-LanxiPublisher -Subject 'CN=Live2D Inc., O=Live2D Inc.' -PublisherPattern 'Live2D') 'Live2D signer accepted'
Assert-True (-not (Test-LanxiPublisher -Subject 'CN=Unknown Publisher' -PublisherPattern 'Live2D')) 'unknown signer rejected'
```

- [ ] **Step 2: Run the test to verify it fails**

Expected: FAIL because `Test-LanxiPublisher` is undefined.

- [ ] **Step 3: Implement signature and publisher validation**

Add to the module:

```powershell
function Test-LanxiPublisher {
    param([Parameter(Mandatory)][string]$Subject, [Parameter(Mandatory)][string]$PublisherPattern)
    return $Subject -match $PublisherPattern
}

function Test-LanxiInstaller {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][string]$Path,
        [Parameter(Mandatory)][string]$PublisherPattern
    )
    if (-not (Test-Path -LiteralPath $Path -PathType Leaf)) {
        return [pscustomobject]@{ Exists=$false; SignatureValid=$false; PublisherAccepted=$false; SignerSubject=$null; Sha256=$null }
    }
    $resolved = (Resolve-Path -LiteralPath $Path).Path
    $signature = Get-AuthenticodeSignature -LiteralPath $resolved
    $subject = if ($signature.SignerCertificate) { $signature.SignerCertificate.Subject } else { $null }
    [pscustomobject]@{
        Exists = $true
        SignatureValid = $signature.Status -eq 'Valid'
        PublisherAccepted = [bool]($subject -and (Test-LanxiPublisher -Subject $subject -PublisherPattern $PublisherPattern))
        SignerSubject = $subject
        Sha256 = (Get-FileHash -Algorithm SHA256 -LiteralPath $resolved).Hash
    }
}

Export-ModuleMember -Function Get-LanxiToolchainState,Test-LanxiPublisher,Test-LanxiInstaller
```

- [ ] **Step 4: Run tests and download only from official pages**

Expected: tests PASS.

Download Unity Hub from `https://unity.com/download` and Cubism Editor stable from `https://www.live2d.com/en/cubism/download/editor/` into the exact `.local\installers` names. Do not accept agreements or launch either installer during download.

- [ ] **Step 5: Verify both staged installers before execution**

Run:

```powershell
Import-Module .\scripts\toolchain\Lanxi.Toolchain.psm1 -Force
$unity = Test-LanxiInstaller -Path .\.local\installers\UnityHubSetup.exe -PublisherPattern 'Unity Technologies'
$cubism = Test-LanxiInstaller -Path .\.local\installers\CubismEditorSetup.exe -PublisherPattern 'Live2D'
$unity | Format-List
$cubism | Format-List
if (-not ($unity.SignatureValid -and $unity.PublisherAccepted -and $cubism.SignatureValid -and $cubism.PublisherAccepted)) { throw 'Installer verification failed' }
```

Expected: both signatures are `Valid`, publishers match, and non-empty SHA-256 values are recorded under `.local\evidence`.

- [ ] **Step 6: Stop for the user-controlled installation checkpoint**

The user must personally:

1. Review and accept Unity terms and choose an eligible Unity plan.
2. Install Unity Hub.
3. Through Unity Hub, install editor `6000.3.11f1` under `D:\Tools\Unity\Hub\Editor` with Windows Build Support (Mono) and English language support.
4. Review and accept Live2D terms, then install the latest stable Cubism 5 Editor.
5. Close Cubism Editor without activating the 42-day PRO trial.

Do not automate clicks, credentials, license selection, payment, or trial activation.

- [ ] **Step 7: Reread authoritative installed state**

Run the audit exporter in a fresh PowerShell process and verify exact executable paths and versions. Launch Unity Hub and Unity Editor once under the user's session, then close them normally. Launch Cubism only far enough to prove the stable editor starts; if it presents trial activation, decline/close and record `trial not activated` as user-confirmed evidence.

- [ ] **Step 8: Record Live2D package policy and commit source-only changes**

In `docs/third-party/live2d.md`, record official download URLs, exact installed versions, installer/package SHA-256, local restore locations, license filenames, and the rule that installers/SDK/Core/sample assets remain untracked. Do not paste license text or credentials.

```powershell
git add scripts/toolchain tests/toolchain docs/third-party/live2d.md
git commit -m "chore: verify Unity and Live2D installers"
```

---

### Task 4: Create the reproducible Unity URP project contract

**Files:**
- Create through Unity Hub: `src/LanxiDesktop/ProjectSettings/ProjectVersion.txt`
- Create through Unity Hub: `src/LanxiDesktop/Packages/manifest.json`
- Create: `src/LanxiDesktop/Assets/Lanxi/Runtime/Lanxi.Runtime.asmdef`
- Create: `src/LanxiDesktop/Assets/Lanxi/Editor/Lanxi.Editor.asmdef`
- Create: `src/LanxiDesktop/Assets/Lanxi/Editor/LanxiProjectSetup.cs`
- Create: `src/LanxiDesktop/Assets/Lanxi/Tests/EditMode/Lanxi.Tests.EditMode.asmdef`
- Create: `src/LanxiDesktop/Assets/Lanxi/Tests/EditMode/ProjectContractTests.cs`

**Interfaces:**
- Consumes: Unity editor `6000.3.11f1`.
- Produces: `Lanxi.Editor.LanxiProjectSetup.Apply()` and a URP project configured for transparent Windows prototype builds.

- [ ] **Step 1: Create the project without accepting cloud services**

In Unity Hub select editor `6000.3.11f1`, template `Universal 2D`, project name `LanxiDesktop`, and location `D:\Devs\Live2D\src`. Disable optional Unity Cloud connection. Close the editor after initial import.

- [ ] **Step 2: Add assembly definitions**

Create runtime, editor, and EditMode test assembly definitions. `Lanxi.Editor` references `Lanxi.Runtime`; `Lanxi.Tests.EditMode` references both and includes only the `Editor` platform with `optionalUnityReferences: ["TestAssemblies"]`.

- [ ] **Step 3: Write failing project-contract tests**

```csharp
using NUnit.Framework;
using UnityEditor;
using UnityEngine;
using UnityEngine.Rendering;

namespace Lanxi.Tests.EditMode
{
    public sealed class ProjectContractTests
    {
        [Test] public void UsesLinearColorSpace() => Assert.AreEqual(ColorSpace.Linear, PlayerSettings.colorSpace);
        [Test] public void RunsInBackground() => Assert.IsTrue(PlayerSettings.runInBackground);
        [Test] public void StartsWindowed() => Assert.AreEqual(FullScreenMode.Windowed, PlayerSettings.fullScreenMode);
        [Test] public void TargetsWindows64() => Assert.AreEqual(BuildTarget.StandaloneWindows64, EditorUserBuildSettings.activeBuildTarget);
        [Test] public void UsesD3D11Only() => CollectionAssert.AreEqual(
            new[] { GraphicsDeviceType.Direct3D11 },
            PlayerSettings.GetGraphicsAPIs(BuildTarget.StandaloneWindows64));
        [Test] public void UsesBitBltSwapchain() => Assert.IsFalse(PlayerSettings.useFlipModelSwapchain);
    }
}
```

- [ ] **Step 4: Run EditMode tests and verify failure**

```powershell
$unity = 'D:\Tools\Unity\Hub\Editor\6000.3.11f1\Editor\Unity.exe'
& $unity -batchmode -projectPath 'D:\Devs\Live2D\src\LanxiDesktop' -runTests -testPlatform EditMode -testResults 'D:\Devs\Live2D\.local\evidence\project-contract-fail.xml' -logFile 'D:\Devs\Live2D\.local\logs\project-contract-fail.log' -quit
```

Expected: at least one contract test fails before setup is applied.

- [ ] **Step 5: Implement the setup command**

Create `LanxiProjectSetup.Apply()` to set:

```csharp
PlayerSettings.colorSpace = ColorSpace.Linear;
PlayerSettings.runInBackground = true;
PlayerSettings.fullScreenMode = FullScreenMode.Windowed;
PlayerSettings.defaultIsNativeResolution = false;
PlayerSettings.resizableWindow = true;
PlayerSettings.visibleInBackground = true;
PlayerSettings.useFlipModelSwapchain = false;
PlayerSettings.SetGraphicsAPIs(BuildTarget.StandaloneWindows64, new[] { GraphicsDeviceType.Direct3D11 });
PlayerSettings.SetScriptingBackend(NamedBuildTarget.Standalone, ScriptingImplementation.Mono2x);
EditorUserBuildSettings.SwitchActiveBuildTarget(BuildTargetGroup.Standalone, BuildTarget.StandaloneWindows64);
AssetDatabase.SaveAssets();
```

The method must throw on any failed invariant so batch mode exits non-zero.

- [ ] **Step 6: Apply setup and rerun tests**

Run Unity with `-executeMethod Lanxi.Editor.LanxiProjectSetup.Apply`, then rerun EditMode tests.

Expected: all project-contract tests PASS.

- [ ] **Step 7: Commit the project contract**

```powershell
git add src/LanxiDesktop/Assets/Lanxi src/LanxiDesktop/Packages src/LanxiDesktop/ProjectSettings
git commit -m "build: configure Unity desktop prototype"
```

---

### Task 5: Implement safe dock placement as pure tested logic

**Files:**
- Create: `src/LanxiDesktop/Assets/Lanxi/Desktop/Geometry/DesktopPoint.cs`
- Create: `src/LanxiDesktop/Assets/Lanxi/Desktop/Geometry/DesktopRect.cs`
- Create: `src/LanxiDesktop/Assets/Lanxi/Desktop/Placement/DockAnchor.cs`
- Create: `src/LanxiDesktop/Assets/Lanxi/Desktop/Placement/DockPlacementSolver.cs`
- Create: `src/LanxiDesktop/Assets/Lanxi/Tests/EditMode/DockPlacementSolverTests.cs`

**Interfaces:**
- Produces: `DockPlacementSolver.Solve(DesktopRect target, DesktopRect pet, DesktopRect workArea, int gap, IReadOnlyList<DockAnchor> preference) -> DockPlacement`.
- `DockPlacement` contains `DockAnchor Anchor`, `DesktopPoint TopLeft`, and `bool FullyVisible`.

- [ ] **Step 1: Write failing placement tests**

Cover these exact cases:

```csharp
[Test]
public void PrefersRightBottomWhenPetFits()
{
    var result = solver.Solve(new DesktopRect(100,100,800,600), new DesktopRect(0,0,240,320), new DesktopRect(0,0,1920,1040), 12,
        new[] { DockAnchor.RightBottom, DockAnchor.LeftBottom });
    Assert.AreEqual(DockAnchor.RightBottom, result.Anchor);
    Assert.AreEqual(new DesktopPoint(912, 380), result.TopLeft);
    Assert.IsTrue(result.FullyVisible);
}

[Test]
public void FallsBackLeftWhenRightWouldLeaveWorkArea()
{
    var result = solver.Solve(new DesktopRect(1000,100,800,600), new DesktopRect(0,0,240,320), new DesktopRect(0,0,1920,1040), 12,
        new[] { DockAnchor.RightBottom, DockAnchor.LeftBottom });
    Assert.AreEqual(DockAnchor.LeftBottom, result.Anchor);
    Assert.AreEqual(new DesktopPoint(748, 380), result.TopLeft);
}
```

- [ ] **Step 2: Run tests and verify failure**

Expected: compile failure because the geometry and solver types do not exist.

- [ ] **Step 3: Implement immutable value types and candidate placement**

Use integer physical pixels. Implement `RightBottom`, `LeftBottom`, `Top`, `Bottom`, and `Free`. A candidate fits only when its entire pet rectangle is inside `workArea`. If no candidate fits, clamp the first candidate into the work area and return `FullyVisible=false`.

- [ ] **Step 4: Run all EditMode tests**

Expected: placement and project-contract tests PASS.

- [ ] **Step 5: Commit placement logic**

```powershell
git add src/LanxiDesktop/Assets/Lanxi/Desktop src/LanxiDesktop/Assets/Lanxi/Tests/EditMode
git commit -m "feat: add safe desktop dock placement"
```

---

### Task 6: Detect and select target windows without reading content

**Files:**
- Create: `src/LanxiDesktop/Assets/Lanxi/Desktop/Windows/WindowSnapshot.cs`
- Create: `src/LanxiDesktop/Assets/Lanxi/Desktop/Windows/IWindowSystem.cs`
- Create: `src/LanxiDesktop/Assets/Lanxi/Desktop/Windows/TargetWindowSelector.cs`
- Create: `src/LanxiDesktop/Assets/Lanxi/Desktop/Windows/Win32WindowSystem.cs`
- Create: `src/LanxiDesktop/Assets/Lanxi/Tests/EditMode/TargetWindowSelectorTests.cs`

**Interfaces:**
- Produces: `IWindowSystem.GetWindows() -> IReadOnlyList<WindowSnapshot>` and `TargetWindowSelector.Select(windows, allowedProcessNames, previousHandle) -> WindowSnapshot`, returning `null` when no eligible target exists.
- `WindowSnapshot` contains only handle, process ID/name, bounds, visibility, minimized state, foreground state, and DPI.

- [ ] **Step 1: Write failing selector tests**

Test that invisible/minimized targets are excluded, the foreground allowed process wins, the previous allowed target is retained when no target is foreground, and unrelated process names are ignored.

- [ ] **Step 2: Run tests and verify failure**

Expected: compile failure because selector types do not exist.

- [ ] **Step 3: Implement the pure selector**

Normalize process names by removing `.exe` and comparing case-insensitively. Never use window title, class text, accessibility APIs, OCR, screenshots, or UI Automation.

- [ ] **Step 4: Implement the Win32 adapter**

Use `EnumWindows`, `IsWindowVisible`, `IsIconic`, `GetWindowRect`, `GetForegroundWindow`, `GetWindowThreadProcessId`, and `GetDpiForWindow`. Resolve process names with `System.Diagnostics.Process.GetProcessById`; skip windows whose process exits or denies access. Return an immutable snapshot list and do not retain process handles.

- [ ] **Step 5: Add a local process allowlist**

Create `src/LanxiDesktop/Assets/StreamingAssets/lanxi.prototype.json`:

```json
{
  "schemaVersion": 1,
  "targetProcessNames": ["ChatGPT", "Codex"],
  "preferredAnchors": ["RightBottom", "LeftBottom"],
  "gapPixels": 12
}
```

This file contains no titles, chat identifiers, content patterns, or private paths.

- [ ] **Step 6: Run tests and perform a read-only live enumeration**

Add an editor-only command that logs only matching process name, bounds, visibility, minimized state, foreground flag, and DPI to `.local\logs`. Inspect the log for absence of titles and content.

- [ ] **Step 7: Commit window detection**

```powershell
git add src/LanxiDesktop/Assets/Lanxi
git commit -m "feat: detect target app window bounds"
```

---

### Task 7: Prove transparent topmost overlay and interaction policies

**Files:**
- Create: `src/LanxiDesktop/Assets/Lanxi/Desktop/Overlay/OverlayInteractionMode.cs`
- Create: `src/LanxiDesktop/Assets/Lanxi/Desktop/Overlay/WindowStylePolicy.cs`
- Create: `src/LanxiDesktop/Assets/Lanxi/Desktop/Overlay/Win32OverlayWindow.cs`
- Create: `src/LanxiDesktop/Assets/Lanxi/Desktop/Overlay/IHitRegionProvider.cs`
- Create: `src/LanxiDesktop/Assets/Lanxi/Desktop/Overlay/SmartClickThroughController.cs`
- Create: `src/LanxiDesktop/Assets/Lanxi/Tests/EditMode/WindowStylePolicyTests.cs`

**Interfaces:**
- Produces: `WindowStylePolicy.GetExtendedStyle(baseStyle, mode, pointerInsideHitRegion) -> long` and `Win32OverlayWindow.Apply(mode, pointerInsideHitRegion)`; the Win32 adapter converts between `long` and `IntPtr` only at the P/Invoke boundary.
- `IHitRegionProvider.Contains(DesktopPoint screenPoint) -> bool` supplies prototype model-bounds hit testing.

- [ ] **Step 1: Write failing style-policy tests**

Verify `WS_EX_LAYERED`, `WS_EX_TOOLWINDOW`, and `WS_EX_TOPMOST` are always present; `WS_EX_TRANSPARENT` is present in `Passthrough`; in `Smart` it is present only when the pointer is outside the hit region; in `Interactive` it is absent.

- [ ] **Step 2: Run tests and verify failure**

Expected: compile failure because policy types do not exist.

- [ ] **Step 3: Implement pure policy and Win32 style application**

Keep constants in one class. `Win32OverlayWindow` obtains the current process main window handle with bounded retry, reads existing extended styles, applies only the policy-managed bits with `SetWindowLongPtr`, calls `SetWindowPos` with `HWND_TOPMOST`, and extends the DWM frame with margins `-1`.

Every P/Invoke failure must throw a `Win32Exception` containing the API name and `Marshal.GetLastWin32Error()`. Do not swallow errors or keep retrying indefinitely.

- [ ] **Step 4: Implement prototype smart click-through**

Poll `GetCursorPos`, evaluate `IHitRegionProvider`, and reapply style only when the desired transparent flag changes. The prototype hit region is the rendered model's conservative screen-space bounds; precise Cubism Hit Areas are deferred to Phase 4 and must remain documented as such.

- [ ] **Step 5: Configure the prototype camera and window**

Use a camera with transparent clear color `(0,0,0,0)`, orthographic projection, no opaque background plane, and D3D11 BitBlt swapchain. Start at `420×640` physical pixels, windowed, with no Unity resolution dialog.

- [ ] **Step 6: Run automated and manual checks**

Automated: all EditMode tests PASS.

Manual prototype checks:

1. A checkerboard or text editor behind the pet remains visible through the transparent background.
2. `Passthrough` allows clicking through the entire overlay.
3. `Interactive` receives clicks.
4. `Smart` receives clicks inside the conservative model bounds and passes clicks outside.
5. Alt-Tab does not show an unwanted task window when `WS_EX_TOOLWINDOW` is applied.

Store screenshots and window-style dumps only under `.local\evidence`.

- [ ] **Step 7: Stop on unresolved transparency failure**

If Unity 6.3 + URP + D3D11 BitBlt still produces an opaque black background after the documented DWM and camera settings, record the exact build, GPU driver, window styles, swapchain setting, screenshot, and log in `.local\evidence`; mark Gate 1 blocked instead of adding an unreviewed third-party window plugin.

- [ ] **Step 8: Commit the overlay prototype**

```powershell
git add src/LanxiDesktop/Assets/Lanxi
git commit -m "feat: add transparent desktop overlay policy"
```

---

### Task 8: Add elastic habitat lifecycle and recovery logic

**Files:**
- Create: `src/LanxiDesktop/Assets/Lanxi/Desktop/Habitat/HabitatMode.cs`
- Create: `src/LanxiDesktop/Assets/Lanxi/Desktop/Habitat/HabitatStateMachine.cs`
- Create: `src/LanxiDesktop/Assets/Lanxi/Desktop/Habitat/CriticallyDampedFollower.cs`
- Create: `src/LanxiDesktop/Assets/Lanxi/Tests/EditMode/HabitatStateMachineTests.cs`
- Create: `src/LanxiDesktop/Assets/Lanxi/Tests/EditMode/CriticallyDampedFollowerTests.cs`

**Interfaces:**
- Produces: `HabitatStateMachine.Update(bool targetAvailable, float deltaSeconds) -> HabitatMode`.
- Produces: `CriticallyDampedFollower.Step(DesktopPoint current, DesktopPoint target, float deltaSeconds) -> DesktopPoint` with internally retained velocity.

- [ ] **Step 1: Write failing state tests**

Cover:

- `Docked -> Detaching` immediately when the target disappears.
- `Detaching -> DesktopFree` only after the configured 0.35-second transition.
- `DesktopFree -> Notice` when the target reappears.
- `Notice -> Returning -> Docked` in order, with no direct teleport.
- Rapid target flicker shorter than 0.20 seconds does not repeatedly switch anchors.

- [ ] **Step 2: Write failing follower tests**

Verify monotonic approach without overshoot for the default damping, finite values after a 500ms frame stall, and snap-to-target when distance exceeds one full work-area diagonal during display recovery.

- [ ] **Step 3: Run tests and verify failure**

Expected: compile failure because habitat types do not exist.

- [ ] **Step 4: Implement the minimal deterministic state and follower logic**

Use explicit elapsed-time fields and clamped `deltaSeconds` in `[0, 0.05]`. Keep screen geometry in physical pixels. Do not reference Unity scene objects inside these pure classes.

- [ ] **Step 5: Run all EditMode tests**

Expected: all project, placement, selector, style, habitat, and follower tests PASS.

- [ ] **Step 6: Commit habitat logic**

```powershell
git add src/LanxiDesktop/Assets/Lanxi/Desktop src/LanxiDesktop/Assets/Lanxi/Tests/EditMode
git commit -m "feat: add elastic habitat lifecycle"
```

---

### Task 9: Restore Cubism R5 locally and generate the sample-model scene

**Files:**
- Create locally only: `.local/sdk/CubismSdkForUnity-5-r.5.unitypackage`
- Restore locally only: `src/LanxiDesktop/Assets/Live2D/`
- Create: `src/LanxiDesktop/Assets/Lanxi/Prototype/PrototypeBootstrap.cs`
- Create: `src/LanxiDesktop/Assets/Lanxi/Editor/PrototypeSceneBuilder.cs`
- Create: `src/LanxiDesktop/Assets/Lanxi/Tests/PlayMode/Lanxi.Tests.PlayMode.asmdef`
- Create: `src/LanxiDesktop/Assets/Lanxi/Tests/PlayMode/PrototypeSceneTests.cs`
- Generate: `src/LanxiDesktop/Assets/Lanxi/Prototype/Scenes/Phase1Prototype.unity`

**Interfaces:**
- Consumes: an official accepted Cubism R5 Unity package and its included legal sample model.
- Produces: `Lanxi.Editor.PrototypeSceneBuilder.Build()` and a scene containing one Cubism model plus the Phase 1 desktop bootstrap.

- [ ] **Step 1: Stop for SDK license acceptance**

The user reviews and accepts the official Cubism SDK licenses at `https://www.live2d.com/en/sdk/download/unity/`, then downloads the R5 package to `.local\sdk\CubismSdkForUnity-5-r.5.unitypackage`. This SDK action does not activate the Cubism Editor PRO trial.

- [ ] **Step 2: Verify package identity and record provenance**

Record SHA-256, download URL, package release, license filenames, and acceptance date in `docs/third-party/live2d.md`. Do not commit the package or imported `Assets/Live2D` directory.

- [ ] **Step 3: Import the local package**

```powershell
$unity = 'D:\Tools\Unity\Hub\Editor\6000.3.11f1\Editor\Unity.exe'
& $unity -batchmode -projectPath 'D:\Devs\Live2D\src\LanxiDesktop' -importPackage 'D:\Devs\Live2D\.local\sdk\CubismSdkForUnity-5-r.5.unitypackage' -logFile 'D:\Devs\Live2D\.local\logs\cubism-import.log' -quit
```

Expected: exit code 0, `Assets\Live2D` exists locally, and the log contains no `DllNotFoundException` after reopening Unity once as required by the Cubism importer.

- [ ] **Step 4: Write the failing PlayMode test**

The test loads `Phase1Prototype`, yields one frame, finds exactly one `Live2D.Cubism.Core.CubismModel`, and asserts that `PrototypeBootstrap` is active. It must fail before the scene builder exists.

- [ ] **Step 5: Implement deterministic scene generation**

`PrototypeSceneBuilder.Build()` must:

1. Find an official sample prefab under `Assets/Live2D` whose path contains `/Koharu/` and fail if zero or multiple candidates remain.
2. Create a new empty scene.
3. Add an orthographic transparent camera.
4. Instantiate the sample model at origin.
5. Add `PrototypeBootstrap` with concrete window, selector, placement, style, follower, and conservative hit-region adapters.
6. Save exactly `Assets/Lanxi/Prototype/Scenes/Phase1Prototype.unity`.
7. Put that scene first in Editor build settings.

- [ ] **Step 6: Build the scene and run EditMode plus PlayMode tests**

Expected: all tests PASS. If the R5 package uses a different official sample name, update only the deterministic selector and `docs/third-party/live2d.md` with the exact package evidence; do not silently substitute an unlicensed model.

- [ ] **Step 7: Commit source and provenance only**

```powershell
git status --short
git check-ignore -v src/LanxiDesktop/Assets/Live2D
git add docs/third-party/live2d.md src/LanxiDesktop/Assets/Lanxi
git commit -m "feat: integrate local Cubism sample prototype"
```

Expected: Cubism SDK/Core/sample bytes remain ignored and absent from the commit.

---

### Task 10: Build, smoke-test, and close Phase 1 with evidence

**Files:**
- Create: `src/LanxiDesktop/Assets/Lanxi/Editor/WindowsPrototypeBuilder.cs`
- Create: `scripts/verification/Test-LanxiPhase1Prototype.ps1`
- Modify: `README.md`
- Modify: `CURRENT-DECISION-STATE.md`
- Create locally only: `artifacts/phase-1/LanxiPrototype.exe` and companion build files

**Interfaces:**
- Produces: `Lanxi.Editor.WindowsPrototypeBuilder.Build()` and `Test-LanxiPhase1Prototype.ps1 -ExecutablePath <path> -TargetProcessNames ChatGPT,Codex`.

- [ ] **Step 1: Write the failing builder contract test**

Add an EditMode test that asserts the builder uses `BuildTarget.StandaloneWindows64`, includes only `Phase1Prototype`, writes under `artifacts/phase-1`, and never writes under `Assets`, `Packages`, or `ProjectSettings`.

- [ ] **Step 2: Implement the Windows builder**

Use `BuildPipeline.BuildPlayer` with `BuildOptions.CleanBuildCache`, exact output `D:\Devs\Live2D\artifacts\phase-1\LanxiPrototype.exe`, and throw when `BuildReport.summary.result` is not `Succeeded`.

- [ ] **Step 3: Run the full automated suite**

Run EditMode and PlayMode tests into `.local\evidence`, then build in batch mode.

Expected: all tests PASS and the Windows build succeeds with no compiler errors.

- [ ] **Step 4: Add a bounded smoke-test script**

`Test-LanxiPhase1Prototype.ps1` must:

1. Validate the executable is under `D:\Devs\Live2D\artifacts\phase-1`.
2. Start it without elevation.
3. Wait at most 8 seconds for a non-zero main window handle.
4. Record startup time, process working set, window rectangle, extended styles, and target process metadata without titles.
5. Verify `WS_EX_LAYERED`, `WS_EX_TOOLWINDOW`, and topmost state.
6. Stop only the exact process it started in `finally`.
7. Write evidence only to `.local\evidence\phase-1-smoke.json`.

- [ ] **Step 5: Run the manual visual matrix**

Check:

- transparent background over a text editor;
- full click-through and interactive toggles;
- smart model-bounds toggle;
- target visible, minimized, restored, moved, and resized;
- target restart;
- main display DPI and any available secondary display;
- target missing at startup;
- Unity process exit leaves ChatGPT/Codex unaffected.

Record explicit PASS/FAIL for each item under `.local\evidence\phase-1-manual.json`; do not convert missing secondary hardware into PASS.

- [ ] **Step 6: Check preliminary performance**

At 30 FPS with the official sample model, measure startup, working set, CPU, and frame stability for 10 minutes. The final Lanxi budgets are not proven by a sample model, but Phase 1 fails if the sample already exceeds 600MB steady working set, averages above 5% CPU while idle, or cannot hold 30 FPS without a documented driver/renderer cause.

- [ ] **Step 7: Update the minimal decision state**

Replace stale tool-absence and pre-prototype beliefs in `CURRENT-DECISION-STATE.md` with exact installed versions, Git HEAD, test result files, build SHA-256, manual matrix, performance measurements, remaining blockers, and the recomputed Bayesian next-action posterior. Do not append a diary.

- [ ] **Step 8: Verify repository hygiene and commit**

```powershell
git status --short
git ls-files | rg '(Library|Temp|Logs|\.local|artifacts|Assets/Live2D|\.bak|before_)'
git diff --check
```

Expected: the tracked-file scan returns no generated, third-party, backup, or local-evidence paths; `git diff --check` is clean.

```powershell
git add README.md CURRENT-DECISION-STATE.md scripts/verification src/LanxiDesktop/Assets/Lanxi/Editor src/LanxiDesktop/Assets/Lanxi/Tests
git commit -m "test: verify Lanxi desktop runtime prototype"
```

- [ ] **Step 9: Gate decision**

Gate 1 passes only if signed toolchain evidence, Unity/Cubism sample loading, transparent overlay, interaction modes, target detection, placement/recovery, automated tests, and bounded smoke evidence all pass. Otherwise retain Phase 1 as active with the exact failing invariant; do not start layered art or activate Cubism PRO.
