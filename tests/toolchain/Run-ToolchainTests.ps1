$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest

$repositoryRoot = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
$modulePath = Join-Path $repositoryRoot 'scripts\toolchain\Lanxi.Toolchain.psm1'
$tempRoot = [IO.Path]::GetFullPath([IO.Path]::GetTempPath())
$testRoot = Join-Path $tempRoot ("lanxi-toolchain-tests-{0}-{1}" -f $PID, [guid]::NewGuid().ToString('N'))
$testRoot = [IO.Path]::GetFullPath($testRoot)

if (-not $testRoot.StartsWith($tempRoot, [StringComparison]::OrdinalIgnoreCase)) {
    throw "Refusing test directory outside OS temp root: $testRoot"
}

function Assert-True {
    param([bool]$Value, [string]$Message)
    if (-not $Value) { throw "ASSERT TRUE FAILED: $Message" }
}

function Assert-Equal {
    param($Expected, $Actual, [string]$Message)
    if ($Expected -ne $Actual) {
        throw "ASSERT EQUAL FAILED: $Message expected=$Expected actual=$Actual"
    }
}

New-Item -ItemType Directory -Path $testRoot -ErrorAction Stop | Out-Null

try {
    Import-Module $modulePath -Force -ErrorAction Stop

    $fixture = Join-Path $testRoot 'requirements.json'
    @'
{"schemaVersion":1,"tools":[{"id":"git","requiredVersion":"2.54.0","commands":["git"],"paths":[]}]}
'@ | Set-Content -LiteralPath $fixture -Encoding UTF8

    $state = @(Get-LanxiToolchainState -RequirementsPath $fixture)

    Assert-Equal 1 $state.Count 'one requirement returns one state row'
    Assert-Equal 'git' $state[0].Id 'tool id is preserved'
    Assert-True $state[0].Installed 'installed git is detected'
    Assert-True ($state[0].Path -like '*git.exe') 'resolved path is the git executable'
    Assert-True $state[0].MeetsRequirement 'detected git meets the configured floor'

    $exporter = Join-Path $repositoryRoot 'scripts\toolchain\Export-LanxiToolchainState.ps1'
    & $exporter -RepositoryRoot $testRoot -RequirementsPath $fixture
    $evidencePath = Join-Path $testRoot '.local\evidence\toolchain-state.json'
    Assert-True (Test-Path -LiteralPath $evidencePath -PathType Leaf) 'exporter writes the expected local evidence file'

    $evidence = Get-Content -LiteralPath $evidencePath -Raw -Encoding UTF8 | ConvertFrom-Json
    Assert-Equal 1 $evidence.schemaVersion 'export schema is versioned'
    Assert-Equal 1 @($evidence.tools).Count 'export contains one tool state'
    Assert-Equal 'git' $evidence.tools[0].Id 'export preserves tool identity'
    Assert-True $evidence.tools[0].Installed 'export contains the real installed state'

    $defaultEvidencePath = Join-Path $repositoryRoot '.local\evidence\toolchain-state.json'
    $childOutput = @(& powershell -NoProfile -ExecutionPolicy Bypass -File $exporter 2>&1)
    $childExitCode = $LASTEXITCODE
    Assert-Equal 0 $childExitCode ('fresh PowerShell default invocation succeeds: ' + ($childOutput -join ' | '))
    Assert-Equal $defaultEvidencePath ([string]$childOutput[-1]) 'default invocation resolves the repository from the script path'
    Assert-True (Test-Path -LiteralPath $defaultEvidencePath -PathType Leaf) 'default invocation writes local repository evidence'
    Write-Host 'PASS Run-ToolchainTests'
}
finally {
    if (Test-Path -LiteralPath $testRoot) {
        $resolved = [IO.Path]::GetFullPath((Resolve-Path -LiteralPath $testRoot).Path)
        if (-not $resolved.StartsWith($tempRoot, [StringComparison]::OrdinalIgnoreCase)) {
            throw "Refusing cleanup outside OS temp root: $resolved"
        }
        Remove-Item -LiteralPath $resolved -Recurse -Force
    }
}
