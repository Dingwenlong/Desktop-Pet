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

        if ($detected) {
            $requiredDigits = [regex]::Match([string]$tool.requiredVersion, '\d+(\.\d+){1,3}').Value
            $detectedDigits = [regex]::Match([string]$detected, '\d+(\.\d+){1,3}').Value
            if ($requiredDigits -and $detectedDigits) {
                $meets = [version]$detectedDigits -ge [version]$requiredDigits
            }
        }

        [pscustomobject]@{
            Id = [string]$tool.id
            RequiredVersion = [string]$tool.requiredVersion
            DetectedVersion = $detected
            Path = $path
            Installed = [bool]$path
            MeetsRequirement = $meets
        }
    }
}

Export-ModuleMember -Function Get-LanxiToolchainState
