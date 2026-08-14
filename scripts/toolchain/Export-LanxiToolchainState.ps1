[CmdletBinding()]
param(
    [string]$RepositoryRoot,
    [string]$RequirementsPath
)

$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest

if ([string]::IsNullOrWhiteSpace($RepositoryRoot)) {
    $RepositoryRoot = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
}

$repositoryFullPath = [IO.Path]::GetFullPath($RepositoryRoot).TrimEnd([IO.Path]::DirectorySeparatorChar)
if ([string]::IsNullOrWhiteSpace($RequirementsPath)) {
    $RequirementsPath = Join-Path $repositoryFullPath 'config\toolchain.requirements.json'
}
$requirementsFullPath = [IO.Path]::GetFullPath($RequirementsPath)
$evidenceDirectory = [IO.Path]::GetFullPath((Join-Path $repositoryFullPath '.local\evidence'))
$repositoryPrefix = $repositoryFullPath + [IO.Path]::DirectorySeparatorChar

if (-not $evidenceDirectory.StartsWith($repositoryPrefix, [StringComparison]::OrdinalIgnoreCase)) {
    throw "Refusing evidence path outside repository root: $evidenceDirectory"
}

$modulePath = Join-Path $PSScriptRoot 'Lanxi.Toolchain.psm1'
Import-Module $modulePath -Force -ErrorAction Stop
$tools = @(Get-LanxiToolchainState -RequirementsPath $requirementsFullPath)

New-Item -ItemType Directory -Path $evidenceDirectory -Force -ErrorAction Stop | Out-Null
$outputPath = Join-Path $evidenceDirectory 'toolchain-state.json'
$payload = [ordered]@{
    schemaVersion = 1
    generatedAtUtc = [DateTime]::UtcNow.ToString('o')
    requirementsSha256 = (Get-FileHash -Algorithm SHA256 -LiteralPath $requirementsFullPath).Hash
    tools = $tools
}

$payload | ConvertTo-Json -Depth 5 | Set-Content -LiteralPath $outputPath -Encoding UTF8
Write-Output $outputPath
