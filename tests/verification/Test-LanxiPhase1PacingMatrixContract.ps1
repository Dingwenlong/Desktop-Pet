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
