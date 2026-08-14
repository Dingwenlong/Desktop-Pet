[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)]
    [string] $ExecutablePath,

    [string[]] $TargetProcessNames = @('LanxiPhase1TargetMissing'),

    [ValidatePattern('^[A-Za-z0-9._-]+$')]
    [string] $RuntimeTargetProcessName = 'LanxiPhase1TargetMissing'
)

$ErrorActionPreference = 'Stop'

$nativeSource = @'
using System;
using System.Runtime.InteropServices;

public static class LanxiPhase1SmokeNative
{
    public const int GwlExStyle = -20;
    public const long WsExTopmost = 0x00000008L;
    public const long WsExToolWindow = 0x00000080L;
    public const long WsExLayered = 0x00080000L;

    [StructLayout(LayoutKind.Sequential)]
    public struct Rect
    {
        public int Left;
        public int Top;
        public int Right;
        public int Bottom;
    }

    [DllImport("user32.dll", SetLastError = true)]
    [return: MarshalAs(UnmanagedType.Bool)]
    public static extern bool GetWindowRect(IntPtr handle, out Rect rect);

    [DllImport("user32.dll")]
    [return: MarshalAs(UnmanagedType.Bool)]
    public static extern bool IsWindowVisible(IntPtr handle);

    [DllImport("user32.dll")]
    [return: MarshalAs(UnmanagedType.Bool)]
    public static extern bool IsIconic(IntPtr handle);

    [DllImport("user32.dll")]
    public static extern uint GetDpiForWindow(IntPtr handle);

    [DllImport("user32.dll", EntryPoint = "GetWindowLongW", SetLastError = true)]
    private static extern IntPtr GetWindowLong32(IntPtr handle, int index);

    [DllImport("user32.dll", EntryPoint = "GetWindowLongPtrW", SetLastError = true)]
    private static extern IntPtr GetWindowLongPtr64(IntPtr handle, int index);

    public static long GetExtendedStyle(IntPtr handle)
    {
        var value = IntPtr.Size == 8
            ? GetWindowLongPtr64(handle, GwlExStyle)
            : GetWindowLong32(handle, GwlExStyle);
        return unchecked((uint)value.ToInt64());
    }
}
'@

Add-Type -TypeDefinition $nativeSource

function Get-WindowRectValue([IntPtr] $Handle) {
    $rect = [LanxiPhase1SmokeNative+Rect]::new()
    if (![LanxiPhase1SmokeNative]::GetWindowRect($Handle, [ref] $rect)) {
        throw "GetWindowRect failed with Win32 error $([Runtime.InteropServices.Marshal]::GetLastWin32Error())."
    }

    return [ordered]@{
        left = $rect.Left
        top = $rect.Top
        width = $rect.Right - $rect.Left
        height = $rect.Bottom - $rect.Top
    }
}

$repositoryRoot = (Resolve-Path (Join-Path $PSScriptRoot '..\..')).Path
$allowedRoot = [System.IO.Path]::GetFullPath(
    (Join-Path $repositoryRoot 'artifacts\phase-1'))
$resolvedExecutable = [System.IO.Path]::GetFullPath(
    (Resolve-Path -LiteralPath $ExecutablePath).Path)
$allowedPrefix = $allowedRoot.TrimEnd('\') + '\'
if (!$resolvedExecutable.StartsWith(
        $allowedPrefix,
        [StringComparison]::OrdinalIgnoreCase)) {
    throw "Executable must be under $allowedRoot."
}

$evidenceDirectory = Join-Path $repositoryRoot '.local\evidence'
$logDirectory = Join-Path $repositoryRoot '.local\logs'
[System.IO.Directory]::CreateDirectory($evidenceDirectory) | Out-Null
[System.IO.Directory]::CreateDirectory($logDirectory) | Out-Null
$evidencePath = Join-Path $evidenceDirectory 'phase-1-smoke.json'
$firstFramePath = Join-Path $evidenceDirectory 'phase-1-first-frame.png'
if (Test-Path -LiteralPath $firstFramePath -PathType Leaf) {
    [System.IO.File]::Delete($firstFramePath)
}
$runId = [DateTime]::UtcNow.ToString('yyyyMMdd-HHmmssfff')
$playerLogPath = Join-Path $logDirectory "phase-1-smoke-$runId.log"

$startedAt = [DateTime]::UtcNow
$process = $null
$result = $null
try {
    $process = Start-Process -FilePath $resolvedExecutable -ArgumentList @(
        '-force-d3d11',
        "--lanxi-target-process=$RuntimeTargetProcessName",
        "--lanxi-capture-frame=$firstFramePath",
        '-logFile',
        $playerLogPath) -PassThru

    $deadline = $startedAt.AddSeconds(8)
    do {
        Start-Sleep -Milliseconds 50
        $process.Refresh()
    } while ($process.MainWindowHandle -eq [IntPtr]::Zero -and
             !$process.HasExited -and
             [DateTime]::UtcNow -lt $deadline)

    if ($process.HasExited) {
        throw "Prototype exited before exposing a window. ExitCode=$($process.ExitCode)."
    }
    if ($process.MainWindowHandle -eq [IntPtr]::Zero) {
        throw 'Prototype did not expose a main window within 8 seconds.'
    }

    $handle = $process.MainWindowHandle
    do {
        Start-Sleep -Milliseconds 25
        $extendedStyle = [LanxiPhase1SmokeNative]::GetExtendedStyle($handle)
        $requiredStyle = [LanxiPhase1SmokeNative]::WsExLayered -bor
            [LanxiPhase1SmokeNative]::WsExToolWindow -bor
            [LanxiPhase1SmokeNative]::WsExTopmost
        $styleReady = ($extendedStyle -band $requiredStyle) -eq $requiredStyle
    } while (!$styleReady -and [DateTime]::UtcNow -lt $deadline)

    $process.Refresh()
    $bounds = Get-WindowRectValue $handle
    $captureDeadline = [DateTime]::UtcNow.AddSeconds(5)
    do {
        Start-Sleep -Milliseconds 50
        $captureReady = (Test-Path -LiteralPath $firstFramePath -PathType Leaf) -and
            (Get-Item -LiteralPath $firstFramePath).Length -gt 0
    } while (!$captureReady -and !$process.HasExited -and
             [DateTime]::UtcNow -lt $captureDeadline)
    if (!$captureReady) {
        throw "Unity did not write its rendered first frame within 5 seconds."
    }

    $targetMetadata = @()
    foreach ($targetName in $TargetProcessNames) {
        foreach ($target in @(Get-Process -Name $targetName -ErrorAction SilentlyContinue)) {
            $target.Refresh()
            if ($target.MainWindowHandle -eq [IntPtr]::Zero) {
                continue
            }

            $targetBounds = Get-WindowRectValue $target.MainWindowHandle
            $targetMetadata += [ordered]@{
                processName = $target.ProcessName
                processId = $target.Id
                visible = [LanxiPhase1SmokeNative]::IsWindowVisible($target.MainWindowHandle)
                minimized = [LanxiPhase1SmokeNative]::IsIconic($target.MainWindowHandle)
                dpi = [LanxiPhase1SmokeNative]::GetDpiForWindow($target.MainWindowHandle)
                bounds = $targetBounds
            }
        }
    }

    $startupMilliseconds = [int]([DateTime]::UtcNow - $startedAt).TotalMilliseconds
    $result = [ordered]@{
        result = if ($styleReady) { 'Passed' } else { 'Failed' }
        executablePath = $resolvedExecutable
        processId = $process.Id
        startupMilliseconds = $startupMilliseconds
        workingSetBytes = $process.WorkingSet64
        bounds = $bounds
        extendedStyle = "0x$($extendedStyle.ToString('X8'))"
        layered = ($extendedStyle -band [LanxiPhase1SmokeNative]::WsExLayered) -ne 0
        toolWindow = ($extendedStyle -band [LanxiPhase1SmokeNative]::WsExToolWindow) -ne 0
        topmost = ($extendedStyle -band [LanxiPhase1SmokeNative]::WsExTopmost) -ne 0
        targetWindows = $targetMetadata
        firstFramePath = $firstFramePath
        playerLogPath = $playerLogPath
        runtimeTargetProcessName = $RuntimeTargetProcessName
    }

    $json = $result | ConvertTo-Json -Depth 6
    [System.IO.File]::WriteAllText(
        $evidencePath,
        $json,
        [System.Text.UTF8Encoding]::new($false))

    if (!$styleReady) {
        throw "Prototype never reached the required extended styles; observed $($result.extendedStyle)."
    }

    [pscustomobject] $result
}
finally {
    if ($process) {
        $ownedProcess = Get-Process -Id $process.Id -ErrorAction SilentlyContinue
        if ($ownedProcess) {
            $ownedProcess.CloseMainWindow() | Out-Null
            if (!$ownedProcess.WaitForExit(2000)) {
                Stop-Process -Id $process.Id -Force
                Wait-Process -Id $process.Id -ErrorAction SilentlyContinue
            }
        }
    }
}
