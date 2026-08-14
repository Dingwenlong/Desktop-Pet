[CmdletBinding()]
param()

$ErrorActionPreference = 'Stop'

$repositoryRoot = (Resolve-Path (Join-Path $PSScriptRoot '..\..')).Path
$scriptPath = Join-Path $repositoryRoot `
    'scripts\verification\Test-LanxiPhase1ManualMatrix.ps1'
if (!(Test-Path -LiteralPath $scriptPath -PathType Leaf)) {
    throw "Manual matrix script does not exist: $scriptPath"
}

$source = [System.IO.File]::ReadAllText($scriptPath)
$tokens = $null
$parseErrors = $null
[System.Management.Automation.Language.Parser]::ParseFile(
    $scriptPath,
    [ref] $tokens,
    [ref] $parseErrors) | Out-Null
if ($parseErrors.Count -gt 0) {
    throw "Manual matrix script has parse errors: $($parseErrors.Message -join '; ')"
}

$required = @(
    'phase-1-manual.json',
    'SetThreadDpiAwarenessContext',
    'LanxiPhase1Target',
    '--lanxi-target-process=LanxiPhase1Target',
    '--lanxi-mode=Interactive',
    '--lanxi-mode=FullClickThrough',
    '--lanxi-mode=Smart',
    '$TargetBounds.Left + $TargetBounds.Width',
    '$TargetBounds.Top + $TargetBounds.Height',
    'Wait-ForStableSafeComposite',
    'safeCheckerRatio',
    'differenceRatio',
    'finally',
    'Unavailable'
)
foreach ($value in $required) {
    if ($source -notlike "*$value*") {
        throw "Missing contract: $value"
    }
}

if ($source -match 'MainWindowTitle|CopyFromScreen.*ChatGPT|CopyFromScreen.*Codex') {
    throw 'The matrix must not read titles or capture real target content.'
}

[pscustomobject]@{
    Result = 'Passed'
    ScriptPath = $scriptPath
    RequiredContracts = $required.Count
}
