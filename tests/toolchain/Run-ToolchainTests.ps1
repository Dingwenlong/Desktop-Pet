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

    Assert-True (Test-LanxiVersionRequirement -RequiredVersion '6000.3.11f1' -DetectedVersion '6000.3.11f1' -Policy 'exact') 'exact policy accepts the pinned Unity editor'
    Assert-True (-not (Test-LanxiVersionRequirement -RequiredVersion '6000.3.11f1' -DetectedVersion '6000.5.8f1' -Policy 'exact')) 'exact policy rejects a different newer Unity editor'
    Assert-True (Test-LanxiVersionRequirement -RequiredVersion '5.3.0' -DetectedVersion '5.3.03' -Policy 'minimum') 'minimum policy accepts a newer stable Cubism editor'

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

    Assert-True (Test-LanxiPublisher -Subject 'CN=Unity Technologies ApS, O=Unity Technologies ApS' -PublisherPattern 'Unity Technologies') 'Unity signer is accepted'
    Assert-True (Test-LanxiPublisher -Subject 'CN=Live2D Inc., O=Live2D Inc.' -PublisherPattern 'Live2D') 'Live2D signer is accepted'
    Assert-True (-not (Test-LanxiPublisher -Subject 'CN=Unknown Publisher' -PublisherPattern 'Live2D')) 'unknown signer is rejected'

    $signedSystemExecutable = Join-Path $env:WINDIR 'System32\WindowsPowerShell\v1.0\powershell.exe'
    $trustedInstaller = Test-LanxiInstaller -Path $signedSystemExecutable -PublisherPattern 'Microsoft'
    Assert-True $trustedInstaller.Exists 'existing signed executable is found'
    Assert-True $trustedInstaller.SignatureValid 'valid Authenticode signature is required'
    Assert-True $trustedInstaller.PublisherAccepted 'matching signer publisher is accepted'
    Assert-Equal 64 $trustedInstaller.Sha256.Length 'SHA-256 is emitted as 64 hexadecimal characters'

    $wrongPublisher = Test-LanxiInstaller -Path $signedSystemExecutable -PublisherPattern 'Live2D'
    Assert-True $wrongPublisher.SignatureValid 'publisher rejection does not hide valid signature state'
    Assert-True (-not $wrongPublisher.PublisherAccepted) 'valid file from the wrong publisher is rejected'

    $missingInstaller = Test-LanxiInstaller -Path (Join-Path $testRoot 'missing-installer.exe') -PublisherPattern 'Live2D'
    Assert-True (-not $missingInstaller.Exists) 'missing installer is reported without execution'
    Assert-True (-not $missingInstaller.SignatureValid) 'missing installer cannot have a valid signature'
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
