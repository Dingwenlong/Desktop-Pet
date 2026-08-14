[CmdletBinding()]
param()

$ErrorActionPreference = 'Stop'

$repositoryRoot = (Resolve-Path (Join-Path $PSScriptRoot '..\..')).Path
$scriptPath = Join-Path $repositoryRoot `
    'scripts\verification\Test-LanxiPhase1Prototype.ps1'
$source = [System.IO.File]::ReadAllText($scriptPath)
$tokens = $null
$parseErrors = $null
[System.Management.Automation.Language.Parser]::ParseFile(
    $scriptPath,
    [ref] $tokens,
    [ref] $parseErrors) | Out-Null
if ($parseErrors.Count -gt 0) {
    throw "Smoke script has parse errors: $($parseErrors.Message -join '; ')"
}

$required = @(
    "[string] `$RuntimeTargetProcessName = 'LanxiPhase1TargetMissing'",
    '--lanxi-target-process=$RuntimeTargetProcessName',
    '--lanxi-capture-frame=$firstFramePath',
    'finally'
)
foreach ($value in $required) {
    if (!$source.Contains($value)) {
        throw "Missing safe smoke contract: $value"
    }
}

if ($source -match 'MainWindowTitle') {
    throw 'The smoke check must not read window titles.'
}

[pscustomobject]@{
    Result = 'Passed'
    ScriptPath = $scriptPath
    RequiredContracts = $required.Count
}
