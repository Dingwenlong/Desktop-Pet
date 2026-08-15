[CmdletBinding()]
param()

$ErrorActionPreference = 'Stop'

$repositoryRoot = (Resolve-Path (Join-Path $PSScriptRoot '..\..')).Path
$scriptPath = Join-Path $repositoryRoot `
    'scripts\verification\Test-LanxiPhase1Performance.ps1'
if (!(Test-Path -LiteralPath $scriptPath -PathType Leaf)) {
    throw "Performance script does not exist: $scriptPath"
}

$source = [System.IO.File]::ReadAllText($scriptPath)
$tokens = $null
$parseErrors = $null
[System.Management.Automation.Language.Parser]::ParseFile(
    $scriptPath,
    [ref] $tokens,
    [ref] $parseErrors) | Out-Null
if ($parseErrors.Count -gt 0) {
    throw "Performance script has parse errors: $($parseErrors.Message -join '; ')"
}

$required = @(
    '[int] $DurationSeconds = 600',
    '600MB',
    '5.0',
    '29.0',
    '27',
    '0.95',
    'LANXI_METRICS',
    '[System.IO.FileShare]::ReadWrite',
    '$sample = [pscustomobject][ordered]@{',
    '$windows.Add([pscustomobject][ordered]@{',
    'phase-1-performance.json',
    '--lanxi-target-process=LanxiPhase1Target',
    '--lanxi-mode=FullClickThrough',
    'SetThreadDpiAwarenessContext',
    'Canary',
    'finally',
    '[Nullable[int]] $VSyncCount',
    '[Nullable[int]] $TargetFrameRate',
    '[string] $EvidenceFileName = ''phase-1-performance.json''',
    '--lanxi-vsync=',
    '--lanxi-target-fps=',
    'LANXI_CONFIG',
    'DurationSeconds -eq 600'
)
foreach ($value in $required) {
    if (!$source.Contains($value)) {
        throw "Missing contract: $value"
    }
}

if ($source -match 'MainWindowTitle|ChatGPT|Codex') {
    throw 'The performance gate must operate only on the safe target.'
}
if ($source -notmatch 'VSyncCount\.HasValue\s+-ne\s+TargetFrameRate\.HasValue') {
    throw 'Pacing values must be paired.'
}
if ($source -notmatch "\^phase-1-[A-Za-z0-9.-]+\\.json\$") {
    throw 'Evidence filename must be constrained to the local evidence namespace.'
}

[pscustomobject]@{
    Result = 'Passed'
    ScriptPath = $scriptPath
    RequiredContracts = $required.Count
}
