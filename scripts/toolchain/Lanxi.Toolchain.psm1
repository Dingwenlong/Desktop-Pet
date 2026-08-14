Set-StrictMode -Version Latest

function Get-ExecutableVersion {
    param([Parameter(Mandatory)][string]$Path)

    $item = Get-Item -LiteralPath $Path -ErrorAction Stop
    $version = $item.VersionInfo.ProductVersion
    if ([string]::IsNullOrWhiteSpace($version)) {
        $version = $item.VersionInfo.FileVersion
    }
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
        if ($command -and $command.Source) {
            return $command.Source
        }
    }

    return $null
}

function Test-LanxiVersionRequirement {
    param(
        [Parameter(Mandatory)][string]$RequiredVersion,
        [Parameter(Mandatory)][string]$DetectedVersion,
        [ValidateSet('minimum', 'exact')][string]$Policy = 'minimum'
    )

    $versionPattern = '\d+(?:\.\d+){1,3}(?:[a-z]\d+)?'
    $requiredToken = [regex]::Match($RequiredVersion, $versionPattern, [Text.RegularExpressions.RegexOptions]::IgnoreCase).Value
    $detectedToken = [regex]::Match($DetectedVersion, $versionPattern, [Text.RegularExpressions.RegexOptions]::IgnoreCase).Value

    if (-not $requiredToken -or -not $detectedToken) {
        return $false
    }

    if ($Policy -eq 'exact') {
        return $detectedToken.Equals($requiredToken, [StringComparison]::OrdinalIgnoreCase)
    }

    $requiredDigits = [regex]::Match($requiredToken, '^\d+(?:\.\d+){1,3}').Value
    $detectedDigits = [regex]::Match($detectedToken, '^\d+(?:\.\d+){1,3}').Value
    return [version]$detectedDigits -ge [version]$requiredDigits
}

function Get-LanxiToolchainState {
    [CmdletBinding()]
    param([Parameter(Mandatory)][string]$RequirementsPath)

    $requirements = Get-Content -LiteralPath $RequirementsPath -Raw -Encoding UTF8 | ConvertFrom-Json
    if ($requirements.schemaVersion -ne 1) {
        throw "Unsupported schemaVersion: $($requirements.schemaVersion)"
    }

    foreach ($tool in $requirements.tools) {
        $path = Resolve-ToolExecutable -Commands $tool.commands -Paths $tool.paths
        $detected = if ($path) { Get-ExecutableVersion -Path $path } else { $null }
        $meets = $false
        $versionPolicy = if ($tool.PSObject.Properties.Name -contains 'versionPolicy') {
            [string]$tool.versionPolicy
        }
        else {
            'minimum'
        }

        if ($detected) {
            $meets = Test-LanxiVersionRequirement -RequiredVersion ([string]$tool.requiredVersion) -DetectedVersion $detected -Policy $versionPolicy
        }

        [pscustomobject]@{
            Id = [string]$tool.id
            RequiredVersion = [string]$tool.requiredVersion
            VersionPolicy = $versionPolicy
            DetectedVersion = $detected
            Path = $path
            Installed = [bool]$path
            MeetsRequirement = $meets
        }
    }
}

function Test-LanxiPublisher {
    param(
        [Parameter(Mandatory)][string]$Subject,
        [Parameter(Mandatory)][string]$PublisherPattern
    )

    return $Subject -match $PublisherPattern
}

function Test-LanxiInstaller {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][string]$Path,
        [Parameter(Mandatory)][string]$PublisherPattern
    )

    if (-not (Test-Path -LiteralPath $Path -PathType Leaf)) {
        return [pscustomobject]@{
            Exists = $false
            SignatureValid = $false
            PublisherAccepted = $false
            SignerSubject = $null
            Sha256 = $null
        }
    }

    $resolved = (Resolve-Path -LiteralPath $Path).Path
    $signature = Get-AuthenticodeSignature -LiteralPath $resolved
    $subject = if ($signature.SignerCertificate) { $signature.SignerCertificate.Subject } else { $null }

    return [pscustomobject]@{
        Exists = $true
        SignatureValid = $signature.Status -eq 'Valid'
        PublisherAccepted = [bool]($subject -and (Test-LanxiPublisher -Subject $subject -PublisherPattern $PublisherPattern))
        SignerSubject = $subject
        Sha256 = (Get-FileHash -Algorithm SHA256 -LiteralPath $resolved).Hash
    }
}

Export-ModuleMember -Function Get-LanxiToolchainState, Test-LanxiVersionRequirement, Test-LanxiPublisher, Test-LanxiInstaller
