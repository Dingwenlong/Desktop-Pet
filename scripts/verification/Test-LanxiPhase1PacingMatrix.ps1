[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)]
    [string] $ExecutablePath,

    [ValidateRange(20, 60)]
    [int] $DurationSeconds = 20
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$repositoryRoot = (Resolve-Path (Join-Path $PSScriptRoot '..\..')).Path
$evidenceDirectory = Join-Path $repositoryRoot '.local\evidence'
[System.IO.Directory]::CreateDirectory($evidenceDirectory) | Out-Null
$matrixPath = Join-Path $evidenceDirectory 'phase-1-pacing-matrix.json'
if (Test-Path -LiteralPath $matrixPath -PathType Leaf) {
    Remove-Item -LiteralPath $matrixPath -Force
}
$performanceScript = Join-Path $repositoryRoot `
    'scripts\verification\Test-LanxiPhase1Performance.ps1'
if (!(Test-Path -LiteralPath $performanceScript -PathType Leaf)) {
    throw "Performance harness does not exist: $performanceScript"
}
$resolvedExecutable = [System.IO.Path]::GetFullPath(
    (Resolve-Path -LiteralPath $ExecutablePath).Path)
$executableSha256 = (Get-FileHash `
    -LiteralPath $resolvedExecutable `
    -Algorithm SHA256).Hash

$cases = New-Object System.Collections.ArrayList
$cases.Add([pscustomobject]@{ Name = 'default'; VSync = $null; Target = $null }) | Out-Null
$cases.Add([pscustomobject]@{ Name = 'v1-f30'; VSync = 1; Target = 30 }) | Out-Null
$cases.Add([pscustomobject]@{ Name = 'v0-f30'; VSync = 0; Target = 30 }) | Out-Null
$cases.Add([pscustomobject]@{ Name = 'v0-f45'; VSync = 0; Target = 45 }) | Out-Null
$cases.Add([pscustomobject]@{ Name = 'v0-f60'; VSync = 0; Target = 60 }) | Out-Null

$results = New-Object System.Collections.ArrayList

function Invoke-PacingCase {
    param([Parameter(Mandatory = $true)] $Case)

    $arguments = @(
        '-NoProfile',
        '-ExecutionPolicy', 'Bypass',
        '-File', $performanceScript,
        '-ExecutablePath', $resolvedExecutable,
        '-DurationSeconds', $DurationSeconds,
        '-EvidenceFileName', "phase-1-pacing-$($Case.Name).json"
    )
    if ($null -ne $Case.VSync) {
        $arguments += @(
            '-VSyncCount', $Case.VSync,
            '-TargetFrameRate', $Case.Target)
    }
    & powershell.exe @arguments
    if ($LASTEXITCODE -ne 0) {
        throw "Pacing case failed infrastructure checks: $($Case.Name)"
    }

    $caseEvidencePath = Join-Path $evidenceDirectory `
        "phase-1-pacing-$($Case.Name).json"
    if (!(Test-Path -LiteralPath $caseEvidencePath -PathType Leaf)) {
        throw "Pacing case did not create evidence: $($Case.Name)"
    }
    $caseEvidence = Get-Content -Raw -LiteralPath $caseEvidencePath |
        ConvertFrom-Json
    if (!$caseEvidence.PSObject.Properties['executableSha256'] -or
        ![string]::Equals(
            [string] $caseEvidence.executableSha256,
            $executableSha256,
            [System.StringComparison]::OrdinalIgnoreCase)) {
        throw "Executable SHA-256 mismatch for case $($Case.Name)."
    }
    if ([System.IO.Path]::GetFileName($caseEvidence.safeTargetPath) -ne
        'LanxiPhase1Target.exe') {
        throw "Unexpected safe target for case $($Case.Name)."
    }
    if ($caseEvidence.privacy.interactionMode -ne 'FullClickThrough' -or
        $caseEvidence.privacy.realTargetsMutated -ne $false -or
        $caseEvidence.privacy.titlesRead -ne $false) {
        throw "Privacy boundary failed for case $($Case.Name)."
    }
    $frameWindows = @($caseEvidence.frameWindows | Select-Object -Skip 3)
    $cpuSamples = @($caseEvidence.samples | Select-Object -Skip 3)
    if ($frameWindows.Count -eq 0 -or $cpuSamples.Count -eq 0) {
        throw "Pacing case has no post-warmup samples: $($Case.Name)"
    }
    $totalFrames = ($frameWindows | Measure-Object frames -Sum).Sum
    $elapsedSpan =
        $frameWindows[-1].elapsedSeconds -
        $frameWindows[0].elapsedSeconds + 1.0
    if ($elapsedSpan -le 0.0) {
        throw "Pacing case has an invalid post-warmup elapsed span: $($Case.Name)"
    }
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
        name = $Case.Name
        requestedVSyncCount = $Case.VSync
        requestedTargetFrameRate = $Case.Target
        effectiveVSyncCount = $caseEvidence.effectiveFramePacing.vSyncCount
        effectiveTargetFrameRate =
            $caseEvidence.effectiveFramePacing.targetFrameRate
        executableSha256 = $caseEvidence.executableSha256
        aggregateFps = [double] $aggregateFps
        averageCpuPercent = [double] $averageCpu
        windowPassRatio = [double] $windowRatio
        qualifies = [bool] $qualifies
        evidenceFile = "phase-1-pacing-$($Case.Name).json"
    }
    $results.Add($result) | Out-Null
}

foreach ($case in $cases) {
    Invoke-PacingCase -Case $case
}

if (@($results | Where-Object { $_.qualifies }).Count -eq 0) {
    $fallback = [pscustomobject]@{ Name = 'v0-f90'; VSync = 0; Target = 90 }
    Invoke-PacingCase -Case $fallback
}

$selected = @(
    $results |
        Where-Object { $_.qualifies } |
        Sort-Object averageCpuPercent,
            @{ Expression = 'aggregateFps'; Descending = $true } |
        Select-Object -First 1
)
$matrix = [ordered]@{
    result = 'Diagnostic'
    generatedAtUtc = [DateTime]::UtcNow.ToString('o')
    executableSha256 = $executableSha256
    cases = @($results)
    selectedCandidate = if ($selected.Count -eq 1) { $selected[0] } else { $null }
    privacy = [ordered]@{
        titlesRead = $false
        realTargetsMutated = $false
        targetKind = 'local-safe-checkerboard'
    }
}
[System.IO.File]::WriteAllText(
    $matrixPath,
    ($matrix | ConvertTo-Json -Depth 8),
    [System.Text.UTF8Encoding]::new($false))

[pscustomobject]@{
    Result = 'Diagnostic'
    Cases = $results.Count
    SelectedCandidate = if ($selected.Count -eq 1) { $selected[0].name } else { $null }
    EvidencePath = $matrixPath
}
