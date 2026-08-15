[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)]
    [string] $ExecutablePath,

    [ValidateRange(15, 600)]
    [int] $DurationSeconds = 600,

    [Nullable[int]] $VSyncCount,
    [Nullable[int]] $TargetFrameRate,

    [ValidatePattern('^phase-1-[A-Za-z0-9.-]+\.json$')]
    [string] $EvidenceFileName = 'phase-1-performance.json'
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$hasVSyncCount = $null -ne $VSyncCount
$hasTargetFrameRate = $null -ne $TargetFrameRate
if ($hasVSyncCount -ne $hasTargetFrameRate) {
    throw 'VSyncCount and TargetFrameRate must be supplied together.'
}
$script:HasPacingOverride = $hasVSyncCount -and $hasTargetFrameRate
if ($hasVSyncCount -and
    ($VSyncCount -lt 0 -or $VSyncCount -gt 4)) {
    throw 'VSyncCount must be in the range 0 through 4.'
}
if ($hasTargetFrameRate -and
    ($TargetFrameRate -lt 30 -or $TargetFrameRate -gt 120)) {
    throw 'TargetFrameRate must be in the range 30 through 120.'
}
if ($DurationSeconds -eq 600 -and $script:HasPacingOverride) {
    throw 'The full gate must use production frame-pacing defaults.'
}

Add-Type -AssemblyName System.Windows.Forms

$nativeSource = @'
using System;
using System.Runtime.InteropServices;

public static class LanxiPhase1PerformanceNative
{
    public static readonly IntPtr HwndNotTopmost = new IntPtr(-2);
    public const uint SwpNoActivate = 0x0010;
    public const uint SwpShowWindow = 0x0040;

    [DllImport("user32.dll", SetLastError = true)]
    public static extern IntPtr SetThreadDpiAwarenessContext(IntPtr context);

    [DllImport("user32.dll", SetLastError = true)]
    [return: MarshalAs(UnmanagedType.Bool)]
    public static extern bool SetWindowPos(
        IntPtr handle,
        IntPtr insertAfter,
        int x,
        int y,
        int width,
        int height,
        uint flags);

    [DllImport("user32.dll")]
    public static extern uint GetWindowThreadProcessId(
        IntPtr handle,
        out uint processId);
}
'@

Add-Type -TypeDefinition $nativeSource

$maximumWorkingSetBytes = 600MB
$maximumAverageCpuPercent = 5.0
$minimumAggregateFps = 29.0
$minimumFramesPerWindow = 27
$minimumWindowPassRatio = 0.95

function Invoke-PerMonitorDpi {
    param([Parameter(Mandatory = $true)][scriptblock] $Action)

    $previous = [LanxiPhase1PerformanceNative]::SetThreadDpiAwarenessContext(
        [IntPtr]::new(-4))
    if ($previous -eq [IntPtr]::Zero) {
        throw "SetThreadDpiAwarenessContext failed with Win32 error $([Runtime.InteropServices.Marshal]::GetLastWin32Error())."
    }

    try {
        & $Action
    }
    finally {
        $restoreResult = [LanxiPhase1PerformanceNative]::SetThreadDpiAwarenessContext(
            $previous)
        if ($restoreResult -eq [IntPtr]::Zero) {
            throw "DPI awareness restoration failed with Win32 error $([Runtime.InteropServices.Marshal]::GetLastWin32Error())."
        }
    }
}

function Get-ProcessExecutablePath {
    param([Parameter(Mandatory = $true)][System.Diagnostics.Process] $Process)

    $value = $Process.Path
    if ([string]::IsNullOrWhiteSpace($value)) {
        $value = $Process.MainModule.FileName
    }
    [System.IO.Path]::GetFullPath($value)
}

function New-OwnedProcessRecord {
    param(
        [Parameter(Mandatory = $true)][System.Diagnostics.Process] $Process,
        [Parameter(Mandatory = $true)][string] $Path,
        [Parameter(Mandatory = $true)][string] $Kind,
        [Parameter(Mandatory = $true)][string] $LogPath
    )

    [pscustomobject]@{
        Process = $Process
        Id = $Process.Id
        Path = [System.IO.Path]::GetFullPath($Path)
        Kind = $Kind
        LogPath = $LogPath
        MainWindowHandle = [IntPtr]::Zero
        Stopped = $false
    }
}

function Assert-OwnedProcess {
    param([Parameter(Mandatory = $true)] $Owned)

    $current = Get-Process -Id $Owned.Id -ErrorAction SilentlyContinue
    if (!$current) {
        throw "$($Owned.Kind) process $($Owned.Id) is no longer running."
    }

    $currentPath = Get-ProcessExecutablePath $current
    if (![string]::Equals(
            $currentPath,
            $Owned.Path,
            [StringComparison]::OrdinalIgnoreCase)) {
        throw "PID $($Owned.Id) path changed from $($Owned.Path) to $currentPath."
    }

    $current.Refresh()
    if ($current.MainWindowHandle -ne [IntPtr]::Zero) {
        $Owned.MainWindowHandle = $current.MainWindowHandle
    }
    $current
}

function Stop-OwnedProcess {
    param($Owned)

    if (!$Owned -or $Owned.Stopped) {
        return
    }
    $current = Get-Process -Id $Owned.Id -ErrorAction SilentlyContinue
    if (!$current) {
        $Owned.Stopped = $true
        return
    }

    Assert-OwnedProcess $Owned | Out-Null
    Stop-Process -Id $Owned.Id -Force
    Wait-Process -Id $Owned.Id -ErrorAction SilentlyContinue
    $Owned.Stopped = $true
}

function Wait-ForOwnedWindow {
    param(
        [Parameter(Mandatory = $true)] $Owned,
        [int] $TimeoutSeconds = 10
    )

    $deadline = [DateTime]::UtcNow.AddSeconds($TimeoutSeconds)
    do {
        Start-Sleep -Milliseconds 50
        $current = Assert-OwnedProcess $Owned
    } while ($current.MainWindowHandle -eq [IntPtr]::Zero -and
             [DateTime]::UtcNow -lt $deadline)
    if ($current.MainWindowHandle -eq [IntPtr]::Zero) {
        throw "$($Owned.Kind) did not expose a window."
    }

    $Owned.MainWindowHandle = $current.MainWindowHandle
    $windowProcessId = Invoke-PerMonitorDpi {
        [uint32] $processId = 0
        [LanxiPhase1PerformanceNative]::GetWindowThreadProcessId(
            $Owned.MainWindowHandle,
            [ref] $processId) | Out-Null
        [int] $processId
    }
    if ($windowProcessId -ne $Owned.Id) {
        throw "$($Owned.Kind) window belongs to unexpected PID $windowProcessId."
    }
}

function Wait-ForLogText {
    param(
        [Parameter(Mandatory = $true)][string] $Path,
        [Parameter(Mandatory = $true)][string] $Text,
        [Parameter(Mandatory = $true)] $Owned,
        [int] $TimeoutSeconds = 20
    )

    $deadline = [DateTime]::UtcNow.AddSeconds($TimeoutSeconds)
    do {
        Start-Sleep -Milliseconds 50
        Assert-OwnedProcess $Owned | Out-Null
        $ready = (Test-Path -LiteralPath $Path -PathType Leaf) -and
            [bool](Select-String `
                -LiteralPath $Path `
                -SimpleMatch $Text `
                -Quiet)
    } while (!$ready -and [DateTime]::UtcNow -lt $deadline)
    if (!$ready) {
        throw "$($Owned.Kind) did not write '$Text'. Log=$Path"
    }
}

function Ensure-SafeTargetExecutable {
    param(
        [Parameter(Mandatory = $true)][string] $SourcePath,
        [Parameter(Mandatory = $true)][string] $OutputPath,
        [Parameter(Mandatory = $true)][string] $HashPath
    )

    $sourceHash = (Get-FileHash -LiteralPath $SourcePath -Algorithm SHA256).Hash
    $storedHash = if (Test-Path -LiteralPath $HashPath -PathType Leaf) {
        [System.IO.File]::ReadAllText($HashPath).Trim()
    }
    else {
        ''
    }
    if ((Test-Path -LiteralPath $OutputPath -PathType Leaf) -and
        $storedHash -eq $sourceHash) {
        return
    }

    if (Test-Path -LiteralPath $OutputPath -PathType Leaf) {
        [System.IO.File]::Delete($OutputPath)
    }
    $source = [System.IO.File]::ReadAllText($SourcePath)
    Add-Type `
        -TypeDefinition $source `
        -Language CSharp `
        -OutputAssembly $OutputPath `
        -OutputType WindowsApplication `
        -ReferencedAssemblies @(
            'System.dll',
            'System.Drawing.dll',
            'System.Windows.Forms.dll'
        )
    if (!(Test-Path -LiteralPath $OutputPath -PathType Leaf)) {
        throw "Safe target compiler did not create $OutputPath."
    }
    [System.IO.File]::WriteAllText(
        $HashPath,
        $sourceHash,
        [System.Text.UTF8Encoding]::new($false))
}

function Start-SafeTarget {
    param(
        [Parameter(Mandatory = $true)][string] $Executable,
        [Parameter(Mandatory = $true)][string] $LogPath
    )

    if (Test-Path -LiteralPath $LogPath -PathType Leaf) {
        [System.IO.File]::Delete($LogPath)
    }
    $process = Start-Process -FilePath $Executable -ArgumentList @(
        "--log=$LogPath"
    ) -PassThru
    $owned = New-OwnedProcessRecord `
        -Process $process `
        -Path $Executable `
        -Kind 'safe-target' `
        -LogPath $LogPath
    Wait-ForOwnedWindow $owned
    Wait-ForLogText `
        -Path $LogPath `
        -Text "READY $($owned.Id)" `
        -Owned $owned
    $owned
}

function Set-SafeTargetPlacement {
    param([Parameter(Mandatory = $true)] $Target)

    $workingArea = Invoke-PerMonitorDpi {
        $screens = @([System.Windows.Forms.Screen]::AllScreens)
        $screen = @($screens | Where-Object { !$_.Primary } | Select-Object -First 1)
        if ($screen.Count -eq 0) {
            $screen = @($screens | Where-Object { $_.Primary } | Select-Object -First 1)
        }
        $screen[0].WorkingArea
    }
    $bounds = [pscustomobject]@{
        Left = $workingArea.Left + 12
        Top = $workingArea.Bottom - 152
        Width = 200
        Height = 140
    }

    Assert-OwnedProcess $Target | Out-Null
    Invoke-PerMonitorDpi {
        if (![LanxiPhase1PerformanceNative]::SetWindowPos(
                $Target.MainWindowHandle,
                [LanxiPhase1PerformanceNative]::HwndNotTopmost,
                $bounds.Left,
                $bounds.Top,
                $bounds.Width,
                $bounds.Height,
                [LanxiPhase1PerformanceNative]::SwpNoActivate -bor
                    [LanxiPhase1PerformanceNative]::SwpShowWindow)) {
            throw "SetWindowPos failed with Win32 error $([Runtime.InteropServices.Marshal]::GetLastWin32Error())."
        }
    }
    $bounds
}

function Start-Prototype {
    param(
        [Parameter(Mandatory = $true)][string] $Executable,
        [Parameter(Mandatory = $true)][string] $LogPath
    )

    if (Test-Path -LiteralPath $LogPath -PathType Leaf) {
        [System.IO.File]::Delete($LogPath)
    }
    $arguments = New-Object System.Collections.Generic.List[string]
    @(
        '-force-d3d11',
        '--lanxi-target-process=LanxiPhase1Target',
        '--lanxi-mode=FullClickThrough',
        '--lanxi-metrics',
        '-logFile',
        $LogPath
    ) | ForEach-Object { $arguments.Add($_) }
    $arguments.Add('-screen-quality')
    $arguments.Add('Ultra')
    if ($script:HasPacingOverride) {
        $arguments.Add("--lanxi-vsync=$([int] $script:VSyncCount)")
        $arguments.Add("--lanxi-target-fps=$([int] $script:TargetFrameRate)")
    }
    $process = Start-Process `
        -FilePath $Executable `
        -ArgumentList $arguments.ToArray() `
        -PassThru
    $owned = New-OwnedProcessRecord `
        -Process $process `
        -Path $Executable `
        -Kind 'prototype' `
        -LogPath $LogPath
    Wait-ForOwnedWindow $owned
    Wait-ForLogText `
        -Path $LogPath `
        -Text 'Phase 1 runtime ready:' `
        -Owned $owned
    Wait-ForLogText `
        -Path $LogPath `
        -Text 'LANXI_METRICS' `
        -Owned $owned `
        -TimeoutSeconds 10
    Wait-ForLogText `
        -Path $LogPath `
        -Text 'LANXI_CONFIG' `
        -Owned $owned `
        -TimeoutSeconds 10
    $owned
}

function Get-EffectiveFramePacing {
    param([Parameter(Mandatory = $true)][string] $Path)

    $configurationPattern =
        '^LANXI_CONFIG quality=(?<quality>.+?) vsync=(?<vsync>[0-4]) ' +
        'targetFps=(?<target>[0-9]+) refreshHz=(?<refresh>[0-9]+\.[0-9]+)$'
    $culture = [System.Globalization.CultureInfo]::InvariantCulture
    $matches = New-Object System.Collections.ArrayList
    $stream = [System.IO.FileStream]::new(
        $Path,
        [System.IO.FileMode]::Open,
        [System.IO.FileAccess]::Read,
        [System.IO.FileShare]::ReadWrite)
    try {
        $reader = [System.IO.StreamReader]::new(
            $stream,
            [System.Text.Encoding]::UTF8,
            $true,
            4096,
            $false)
        try {
            while (($line = $reader.ReadLine()) -ne $null) {
                $match = [regex]::Match($line, $configurationPattern)
                if ($match.Success) {
                    $matches.Add($match) | Out-Null
                }
            }
        }
        finally {
            $reader.Dispose()
        }
    }
    finally {
        $stream.Dispose()
    }
    if ($matches.Count -ne 1) {
        throw "Expected exactly one LANXI_CONFIG line; found $($matches.Count)."
    }

    $match = $matches[0]
    $quality = $match.Groups['quality'].Value
    if (![string]::Equals(
            $quality,
            'Ultra',
            [System.StringComparison]::Ordinal)) {
        throw "Expected effective quality Ultra; found '$quality'."
    }
    [ordered]@{
        quality = $quality
        vSyncCount = [int]::Parse($match.Groups['vsync'].Value, $culture)
        targetFrameRate = [int]::Parse($match.Groups['target'].Value, $culture)
        refreshRateHz = [double]::Parse($match.Groups['refresh'].Value, $culture)
    }
}

function Convert-TelemetryLog {
    param([Parameter(Mandatory = $true)][string] $Path)

    $pattern = '^LANXI_METRICS elapsed=(?<elapsed>[0-9]+\.[0-9]+) frames=(?<frames>[0-9]+) fps=(?<fps>[0-9]+\.[0-9]+) maxFrameMs=(?<maxFrameMs>[0-9]+\.[0-9]+)$'
    $culture = [System.Globalization.CultureInfo]::InvariantCulture
    $windows = New-Object System.Collections.ArrayList
    $stream = [System.IO.FileStream]::new(
        $Path,
        [System.IO.FileMode]::Open,
        [System.IO.FileAccess]::Read,
        [System.IO.FileShare]::ReadWrite)
    try {
        $reader = [System.IO.StreamReader]::new(
            $stream,
            [System.Text.Encoding]::UTF8,
            $true,
            4096,
            $false)
        try {
            while (($line = $reader.ReadLine()) -ne $null) {
                $match = [regex]::Match($line, $pattern)
                if (!$match.Success) {
                    continue
                }
                $windows.Add([pscustomobject][ordered]@{
                    elapsedSeconds = [double]::Parse(
                        $match.Groups['elapsed'].Value,
                        $culture)
                    frames = [int]::Parse(
                        $match.Groups['frames'].Value,
                        $culture)
                    fps = [double]::Parse(
                        $match.Groups['fps'].Value,
                        $culture)
                    maxFrameMilliseconds = [double]::Parse(
                        $match.Groups['maxFrameMs'].Value,
                        $culture)
                }) | Out-Null
            }
        }
        finally {
            $reader.Dispose()
        }
    }
    finally {
        $stream.Dispose()
    }
    @($windows)
}

function Write-ProgressRecord {
    param(
        [Parameter(Mandatory = $true)][string] $Path,
        [Parameter(Mandatory = $true)][int] $CompletedSeconds,
        [Parameter(Mandatory = $true)][int] $TotalSeconds,
        [Parameter(Mandatory = $true)] $LatestSample,
        [Parameter(Mandatory = $true)][string] $PlayerLogPath
    )

    $metricsCount = @(
        Select-String `
            -LiteralPath $PlayerLogPath `
            -Pattern '^LANXI_METRICS ' `
            -ErrorAction SilentlyContinue
    ).Count
    $progress = [ordered]@{
        updatedAtUtc = [DateTime]::UtcNow.ToString('o')
        completedSeconds = $CompletedSeconds
        totalSeconds = $TotalSeconds
        workingSetBytes = $LatestSample.workingSetBytes
        cpuPercent = $LatestSample.cpuPercent
        responding = $LatestSample.responding
        telemetryLines = $metricsCount
    }
    [System.IO.File]::WriteAllText(
        $Path,
        ($progress | ConvertTo-Json -Depth 4),
        [System.Text.UTF8Encoding]::new($false))
}

function Get-PerformanceSummary {
    param(
        [Parameter(Mandatory = $true)] [object[]] $Samples,
        [Parameter(Mandatory = $true)] [object[]] $FrameWindows,
        [Parameter(Mandatory = $true)][int] $RequestedDurationSeconds
    )

    $steadySamples = if ($RequestedDurationSeconds -gt 60) {
        @($Samples | Where-Object { $_.elapsedSeconds -gt 60.0 })
    }
    else {
        @($Samples)
    }
    if ($steadySamples.Count -eq 0 -or $FrameWindows.Count -eq 0) {
        throw 'Performance summary requires process and frame samples.'
    }

    $maximumWorkingSet = ($steadySamples |
        Measure-Object -Property workingSetBytes -Maximum).Maximum
    $averageCpu = ($steadySamples |
        Measure-Object -Property cpuPercent -Average).Average
    $totalFrames = ($FrameWindows |
        Measure-Object -Property frames -Sum).Sum
    $lastElapsed = ($FrameWindows |
        Measure-Object -Property elapsedSeconds -Maximum).Maximum
    $aggregateFps = $totalFrames / [double] $lastElapsed
    $passingWindows = @(
        $FrameWindows | Where-Object {
            $_.frames -ge $script:minimumFramesPerWindow
        }
    ).Count
    $windowPassRatio = $passingWindows / [double] $FrameWindows.Count
    $respondingSamples = @(
        $Samples | Where-Object { $_.responding }
    ).Count
    $minimumTelemetryWindows = [Math]::Max(
        8,
        $RequestedDurationSeconds - 3)

    [ordered]@{
        sampleCount = $Samples.Count
        steadySampleCount = $steadySamples.Count
        frameWindowCount = $FrameWindows.Count
        maximumSteadyWorkingSetBytes = [long] $maximumWorkingSet
        averageSteadyCpuPercent = [double] $averageCpu
        aggregateFps = [double] $aggregateFps
        windowsAtOrAbove27Frames = $passingWindows
        windowPassRatio = [double] $windowPassRatio
        respondingSampleCount = $respondingSamples
        thresholds = [ordered]@{
            sampleCountPassed = $Samples.Count -eq $RequestedDurationSeconds
            telemetryCoveragePassed = $FrameWindows.Count -ge $minimumTelemetryWindows
            processResponsivePassed = $respondingSamples -eq $Samples.Count
            workingSetPassed = $maximumWorkingSet -le $script:maximumWorkingSetBytes
            cpuPassed = $averageCpu -le $script:maximumAverageCpuPercent
            aggregateFpsPassed = $aggregateFps -ge $script:minimumAggregateFps
            frameWindowRatioPassed = $windowPassRatio -ge $script:minimumWindowPassRatio
        }
    }
}

$repositoryRoot = (Resolve-Path (Join-Path $PSScriptRoot '..\..')).Path
$artifactRoot = [System.IO.Path]::GetFullPath(
    (Join-Path $repositoryRoot 'artifacts\phase-1'))
$resolvedExecutable = [System.IO.Path]::GetFullPath(
    (Resolve-Path -LiteralPath $ExecutablePath).Path)
$artifactPrefix = $artifactRoot.TrimEnd('\') + '\'
if (!$resolvedExecutable.StartsWith(
        $artifactPrefix,
        [StringComparison]::OrdinalIgnoreCase)) {
    throw "Executable must be under $artifactRoot."
}
$executableSha256 = (Get-FileHash `
    -LiteralPath $resolvedExecutable `
    -Algorithm SHA256).Hash

$toolDirectory = Join-Path $repositoryRoot '.local\tools'
$logDirectory = Join-Path $repositoryRoot '.local\logs'
$evidenceDirectory = Join-Path $repositoryRoot '.local\evidence'
foreach ($directory in @($toolDirectory, $logDirectory, $evidenceDirectory)) {
    [System.IO.Directory]::CreateDirectory($directory) | Out-Null
}
$safeTargetSource = Join-Path $repositoryRoot `
    'scripts\verification\helpers\LanxiPhase1Target.cs'
$safeTargetExe = Join-Path $toolDirectory 'LanxiPhase1Target.exe'
$safeTargetHash = Join-Path $toolDirectory 'LanxiPhase1Target.sha256'
$runId = [DateTime]::UtcNow.ToString('yyyyMMdd-HHmmssfff')
$targetLogPath = Join-Path $logDirectory "phase-1-performance-target-$runId.log"
$playerLogPath = Join-Path $logDirectory "phase-1-performance-player-$runId.log"
$evidencePath = Join-Path $evidenceDirectory $EvidenceFileName
$progressPath = Join-Path $evidenceDirectory 'phase-1-performance-progress.json'

$safeTarget = $null
$prototype = $null
$samples = New-Object System.Collections.ArrayList
$frameWindows = @()
$summary = $null
$effectiveFramePacing = $null
$targetBounds = $null
$failure = $null
$cleanupErrors = New-Object System.Collections.ArrayList
$result = 'Failed'

try {
    Ensure-SafeTargetExecutable `
        -SourcePath $safeTargetSource `
        -OutputPath $safeTargetExe `
        -HashPath $safeTargetHash
    $safeTarget = Start-SafeTarget `
        -Executable $safeTargetExe `
        -LogPath $targetLogPath
    $targetBounds = Set-SafeTargetPlacement $safeTarget
    $prototype = Start-Prototype `
        -Executable $resolvedExecutable `
        -LogPath $playerLogPath
    $effectiveFramePacing = Get-EffectiveFramePacing -Path $playerLogPath

    $samplingStartedAt = [DateTime]::UtcNow
    $previousProcess = Assert-OwnedProcess $prototype
    $previousCpu = $previousProcess.TotalProcessorTime
    $previousSampleAt = $samplingStartedAt
    for ($sampleNumber = 1; $sampleNumber -le $DurationSeconds; $sampleNumber++) {
        $targetSampleAt = $samplingStartedAt.AddSeconds($sampleNumber)
        do {
            $remaining = $targetSampleAt - [DateTime]::UtcNow
            if ($remaining.TotalMilliseconds -gt 0) {
                Start-Sleep -Milliseconds ([Math]::Min(
                    250,
                    [Math]::Max(1, [int] $remaining.TotalMilliseconds)))
            }
        } while ([DateTime]::UtcNow -lt $targetSampleAt)

        $sampledAt = [DateTime]::UtcNow
        $current = Assert-OwnedProcess $prototype
        $interval = $sampledAt - $previousSampleAt
        $cpuDelta = $current.TotalProcessorTime - $previousCpu
        $cpuPercent = 100.0 * (
            $cpuDelta.TotalSeconds /
            $interval.TotalSeconds /
            [Environment]::ProcessorCount)
        $sample = [pscustomobject][ordered]@{
            elapsedSeconds = ($sampledAt - $samplingStartedAt).TotalSeconds
            workingSetBytes = [long] $current.WorkingSet64
            cpuPercent = [double] $cpuPercent
            responding = [bool] $current.Responding
        }
        $samples.Add($sample) | Out-Null
        $previousCpu = $current.TotalProcessorTime
        $previousSampleAt = $sampledAt

        if ($sampleNumber -eq 1 -or
            $sampleNumber % 10 -eq 0 -or
            $sampleNumber -eq $DurationSeconds) {
            Write-ProgressRecord `
                -Path $progressPath `
                -CompletedSeconds $sampleNumber `
                -TotalSeconds $DurationSeconds `
                -LatestSample $sample `
                -PlayerLogPath $playerLogPath
        }
    }

    Assert-OwnedProcess $prototype | Out-Null
    $frameWindows = @(Convert-TelemetryLog $playerLogPath)
    $summary = Get-PerformanceSummary `
        -Samples @($samples) `
        -FrameWindows $frameWindows `
        -RequestedDurationSeconds $DurationSeconds
    $thresholdValues = @($summary.thresholds.Values)
    $infrastructurePassed = $summary.thresholds.sampleCountPassed -and
        $summary.thresholds.telemetryCoveragePassed -and
        $summary.thresholds.processResponsivePassed
    $allThresholdsPassed = @(
        $thresholdValues | Where-Object { !$_ }
    ).Count -eq 0
    if (!$infrastructurePassed) {
        $result = 'Failed'
    }
    elseif ($DurationSeconds -lt 600) {
        $result = 'Canary'
    }
    elseif ($allThresholdsPassed) {
        $result = 'Passed'
    }
    else {
        $result = 'Failed'
    }
}
catch {
    $failure = $_
    $result = 'Failed'
}
finally {
    foreach ($owned in @($prototype, $safeTarget)) {
        try {
            Stop-OwnedProcess $owned
        }
        catch {
            $cleanupErrors.Add([ordered]@{
                processId = if ($owned) { $owned.Id } else { $null }
                error = $_.Exception.Message
            }) | Out-Null
            $result = 'Failed'
        }
    }

    $evidence = [ordered]@{
        result = $result
        gateKind = if ($DurationSeconds -eq 600) { 'Full' } else { 'Canary' }
        generatedAtUtc = [DateTime]::UtcNow.ToString('o')
        requestedDurationSeconds = $DurationSeconds
        requestedVSyncCount = if ($hasVSyncCount) { [int] $VSyncCount } else { $null }
        requestedTargetFrameRate = if ($hasTargetFrameRate) { [int] $TargetFrameRate } else { $null }
        effectiveFramePacing = $effectiveFramePacing
        executablePath = $resolvedExecutable
        executableSha256 = $executableSha256
        safeTargetPath = $safeTargetExe
        safeTargetBounds = $targetBounds
        samples = @($samples)
        frameWindows = @($frameWindows)
        summary = $summary
        limits = [ordered]@{
            maximumWorkingSetBytes = [long] $maximumWorkingSetBytes
            maximumAverageCpuPercent = $maximumAverageCpuPercent
            minimumAggregateFps = $minimumAggregateFps
            minimumFramesPerWindow = $minimumFramesPerWindow
            minimumWindowPassRatio = $minimumWindowPassRatio
        }
        failure = if ($failure) { $failure.Exception.Message } else { $null }
        cleanupErrors = @($cleanupErrors)
        privacy = [ordered]@{
            titlesRead = $false
            realTargetsMutated = $false
            targetKind = 'local-safe-checkerboard'
            interactionMode = 'FullClickThrough'
        }
    }
    [System.IO.File]::WriteAllText(
        $evidencePath,
        ($evidence | ConvertTo-Json -Depth 12),
        [System.Text.UTF8Encoding]::new($false))
    if (Test-Path -LiteralPath $progressPath -PathType Leaf) {
        [System.IO.File]::Delete($progressPath)
    }
}

if ($result -eq 'Failed') {
    if ($failure) {
        throw $failure
    }
    throw "Phase 1 performance gate failed. Evidence: $evidencePath"
}

[pscustomobject]@{
    Result = $result
    GateKind = if ($DurationSeconds -eq 600) { 'Full' } else { 'Canary' }
    Samples = $samples.Count
    FrameWindows = $frameWindows.Count
    EvidencePath = $evidencePath
}
