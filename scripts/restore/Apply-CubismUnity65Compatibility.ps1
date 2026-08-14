[CmdletBinding()]
param(
    [string] $RepositoryRoot = (Resolve-Path (Join-Path $PSScriptRoot '..\..')).Path
)

$ErrorActionPreference = 'Stop'

$patchPath = Join-Path $RepositoryRoot 'third-party-patches\CubismSdkForUnity-5-r.5-unity-6.5.patch'
$sdkRoot = Join-Path $RepositoryRoot 'src\LanxiDesktop\Assets\Live2D\Cubism'
$changeLogPath = Join-Path $sdkRoot 'CHANGELOG.md'

if (-not (Test-Path -LiteralPath $patchPath -PathType Leaf)) {
    throw "Compatibility patch is missing: $patchPath"
}

if (-not (Test-Path -LiteralPath $changeLogPath -PathType Leaf)) {
    throw "Import the official Cubism SDK for Unity 5-r.5 package before applying compatibility."
}

$releaseEvidence = Select-String -LiteralPath $changeLogPath -Pattern '^## \[5-r\.5\]' -Quiet
if (-not $releaseEvidence) {
    throw "The imported Cubism SDK is not the verified 5-r.5 release."
}

Push-Location $RepositoryRoot
try {
    function Test-PatchState {
        param([switch] $Reverse)

        $previousPreference = $ErrorActionPreference
        try {
            $ErrorActionPreference = 'SilentlyContinue'
            $arguments = @('apply')
            if ($Reverse) {
                $arguments += '--reverse'
            }
            $arguments += @(
                '--check',
                '--ignore-space-change',
                '--ignore-whitespace',
                '--',
                $patchPath)
            & git @arguments 2>$null
            return $LASTEXITCODE -eq 0
        }
        finally {
            $ErrorActionPreference = $previousPreference
        }
    }

    if (Test-PatchState) {
        & git apply --ignore-space-change --ignore-whitespace -- $patchPath
        if ($LASTEXITCODE -ne 0) {
            throw "git apply failed with exit code $LASTEXITCODE."
        }

        Write-Output 'Applied Cubism SDK for Unity 5-r.5 compatibility for Unity 6.5.'
        return
    }

    if (Test-PatchState -Reverse) {
        Write-Output 'Cubism Unity 6.5 compatibility is already applied.'
        return
    }

    throw 'The imported SDK matches neither the verified original nor the patched state. Re-import the exact 5-r.5 package and retry.'
}
finally {
    Pop-Location
}
