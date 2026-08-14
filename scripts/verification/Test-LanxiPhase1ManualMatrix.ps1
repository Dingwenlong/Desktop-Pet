[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)]
    [string] $ExecutablePath
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

Add-Type -AssemblyName System.Drawing

$nativeSource = @'
using System;
using System.Collections.Generic;
using System.ComponentModel;
using System.Runtime.InteropServices;

public static class LanxiPhase1MatrixNative
{
    public static readonly IntPtr HwndTop = IntPtr.Zero;
    public static readonly IntPtr HwndTopmost = new IntPtr(-1);
    public static readonly IntPtr HwndNotTopmost = new IntPtr(-2);
    public const int GwlExStyle = -20;
    public const long WsExTransparent = 0x00000020L;
    public const uint SwpNoActivate = 0x0010;
    public const uint SwpShowWindow = 0x0040;
    public const int SwMinimize = 6;
    public const int SwRestore = 9;
    public const uint InputMouse = 0;
    public const uint MouseEventLeftDown = 0x0002;
    public const uint MouseEventLeftUp = 0x0004;
    public const uint MonitorInfoPrimary = 0x00000001;

    [StructLayout(LayoutKind.Sequential)]
    public struct Point
    {
        public int X;
        public int Y;
    }

    [StructLayout(LayoutKind.Sequential)]
    public struct Rect
    {
        public int Left;
        public int Top;
        public int Right;
        public int Bottom;
    }

    [StructLayout(LayoutKind.Sequential)]
    private struct MonitorInfo
    {
        public int Size;
        public Rect Monitor;
        public Rect Work;
        public uint Flags;
    }

    public sealed class MonitorSnapshot
    {
        public Rect Bounds;
        public Rect WorkArea;
        public bool Primary;
    }

    [StructLayout(LayoutKind.Sequential)]
    public struct MouseInput
    {
        public int Dx;
        public int Dy;
        public uint MouseData;
        public uint Flags;
        public uint Time;
        public IntPtr ExtraInfo;
    }

    [StructLayout(LayoutKind.Explicit)]
    public struct InputUnion
    {
        [FieldOffset(0)] public MouseInput Mouse;
    }

    [StructLayout(LayoutKind.Sequential)]
    public struct Input
    {
        public uint Type;
        public InputUnion Data;
    }

    private delegate bool MonitorEnumCallback(
        IntPtr monitor,
        IntPtr deviceContext,
        IntPtr rectangle,
        IntPtr parameter);

    [DllImport("user32.dll", SetLastError = true)]
    public static extern IntPtr SetThreadDpiAwarenessContext(IntPtr context);

    [DllImport("user32.dll", SetLastError = true)]
    [return: MarshalAs(UnmanagedType.Bool)]
    public static extern bool GetCursorPos(out Point point);

    [DllImport("user32.dll", SetLastError = true)]
    [return: MarshalAs(UnmanagedType.Bool)]
    public static extern bool SetCursorPos(int x, int y);

    [DllImport("user32.dll", SetLastError = true)]
    [return: MarshalAs(UnmanagedType.Bool)]
    public static extern bool GetWindowRect(IntPtr handle, out Rect rect);

    [DllImport("user32.dll", SetLastError = true)]
    [return: MarshalAs(UnmanagedType.Bool)]
    public static extern bool SetWindowPos(
        IntPtr handle,
        IntPtr insertAfter,
        int x,
        int y,
        int width,
        int height,
        uint flags);

    [DllImport("user32.dll")]
    [return: MarshalAs(UnmanagedType.Bool)]
    public static extern bool ShowWindow(IntPtr handle, int command);

    [DllImport("user32.dll")]
    [return: MarshalAs(UnmanagedType.Bool)]
    public static extern bool IsWindowVisible(IntPtr handle);

    [DllImport("user32.dll")]
    [return: MarshalAs(UnmanagedType.Bool)]
    public static extern bool IsIconic(IntPtr handle);

    [DllImport("user32.dll")]
    public static extern uint GetDpiForWindow(IntPtr handle);

    [DllImport("user32.dll")]
    public static extern IntPtr WindowFromPoint(Point point);

    [DllImport("user32.dll")]
    public static extern uint GetWindowThreadProcessId(
        IntPtr handle,
        out uint processId);

    [DllImport("user32.dll", EntryPoint = "GetWindowLongW", SetLastError = true)]
    private static extern IntPtr GetWindowLong32(IntPtr handle, int index);

    [DllImport("user32.dll", EntryPoint = "GetWindowLongPtrW", SetLastError = true)]
    private static extern IntPtr GetWindowLongPtr64(IntPtr handle, int index);

    [DllImport("user32.dll", SetLastError = true)]
    private static extern uint SendInput(uint count, Input[] inputs, int size);

    [DllImport("user32.dll", SetLastError = true)]
    [return: MarshalAs(UnmanagedType.Bool)]
    private static extern bool EnumDisplayMonitors(
        IntPtr deviceContext,
        IntPtr clipRectangle,
        MonitorEnumCallback callback,
        IntPtr parameter);

    [DllImport("user32.dll", SetLastError = true)]
    [return: MarshalAs(UnmanagedType.Bool)]
    private static extern bool GetMonitorInfo(
        IntPtr monitor,
        ref MonitorInfo info);

    public static long GetExtendedStyle(IntPtr handle)
    {
        IntPtr value = IntPtr.Size == 8
            ? GetWindowLongPtr64(handle, GwlExStyle)
            : GetWindowLong32(handle, GwlExStyle);
        return unchecked((uint)value.ToInt64());
    }

    public static int GetProcessId(IntPtr handle)
    {
        uint processId;
        GetWindowThreadProcessId(handle, out processId);
        return checked((int)processId);
    }

    public static void ClickLeft()
    {
        Input[] inputs = new Input[2];
        inputs[0].Type = InputMouse;
        inputs[0].Data.Mouse.Flags = MouseEventLeftDown;
        inputs[1].Type = InputMouse;
        inputs[1].Data.Mouse.Flags = MouseEventLeftUp;
        uint sent = SendInput(
            (uint)inputs.Length,
            inputs,
            Marshal.SizeOf(typeof(Input)));
        if (sent != inputs.Length)
        {
            throw new Win32Exception(
                Marshal.GetLastWin32Error(),
                "SendInput did not inject both mouse events.");
        }
    }

    public static MonitorSnapshot[] GetMonitors()
    {
        List<MonitorSnapshot> monitors = new List<MonitorSnapshot>();
        MonitorEnumCallback callback = delegate(IntPtr handle, IntPtr dc, IntPtr rect, IntPtr data)
        {
            MonitorInfo info = new MonitorInfo();
            info.Size = Marshal.SizeOf(typeof(MonitorInfo));
            if (!GetMonitorInfo(handle, ref info))
            {
                throw new Win32Exception(Marshal.GetLastWin32Error());
            }

            MonitorSnapshot snapshot = new MonitorSnapshot();
            snapshot.Bounds = info.Monitor;
            snapshot.WorkArea = info.Work;
            snapshot.Primary = (info.Flags & MonitorInfoPrimary) != 0;
            monitors.Add(snapshot);
            return true;
        };

        if (!EnumDisplayMonitors(IntPtr.Zero, IntPtr.Zero, callback, IntPtr.Zero))
        {
            throw new Win32Exception(Marshal.GetLastWin32Error());
        }

        return monitors.ToArray();
    }
}
'@

Add-Type -TypeDefinition $nativeSource

function Invoke-PerMonitorDpi {
    param([Parameter(Mandatory = $true)][scriptblock] $Action)

    $previous = [LanxiPhase1MatrixNative]::SetThreadDpiAwarenessContext(
        [IntPtr]::new(-4))
    if ($previous -eq [IntPtr]::Zero) {
        throw "SetThreadDpiAwarenessContext failed with Win32 error $([Runtime.InteropServices.Marshal]::GetLastWin32Error())."
    }

    try {
        & $Action
    }
    finally {
        $restoreResult = [LanxiPhase1MatrixNative]::SetThreadDpiAwarenessContext(
            $previous)
        if ($restoreResult -eq [IntPtr]::Zero) {
            throw "DPI awareness restoration failed with Win32 error $([Runtime.InteropServices.Marshal]::GetLastWin32Error())."
        }
    }
}

function Convert-NativeRect {
    param([Parameter(Mandatory = $true)] $Rect)

    [pscustomobject]@{
        Left = [int] $Rect.Left
        Top = [int] $Rect.Top
        Right = [int] $Rect.Right
        Bottom = [int] $Rect.Bottom
        Width = [int] ($Rect.Right - $Rect.Left)
        Height = [int] ($Rect.Bottom - $Rect.Top)
    }
}

function Get-MonitorSnapshots {
    $nativeMonitors = Invoke-PerMonitorDpi {
        [LanxiPhase1MatrixNative]::GetMonitors()
    }

    @($nativeMonitors | ForEach-Object {
        [pscustomobject]@{
            Primary = [bool] $_.Primary
            Bounds = Convert-NativeRect $_.Bounds
            WorkArea = Convert-NativeRect $_.WorkArea
        }
    })
}

function Get-ProcessExecutablePath {
    param([Parameter(Mandatory = $true)][System.Diagnostics.Process] $Process)

    $value = $Process.Path
    if ([string]::IsNullOrWhiteSpace($value)) {
        $value = $Process.MainModule.FileName
    }
    [System.IO.Path]::GetFullPath($value)
}

function Assert-OwnedProcess {
    param([Parameter(Mandatory = $true)] $Owned)

    $current = Get-Process -Id $Owned.Id -ErrorAction SilentlyContinue
    if (!$current) {
        throw "$($Owned.Kind) process $($Owned.Id) is no longer running."
    }

    $currentPath = Get-ProcessExecutablePath $current
    if (![string]::Equals(
            $currentPath,
            $Owned.Path,
            [StringComparison]::OrdinalIgnoreCase)) {
        throw "PID $($Owned.Id) path changed from $($Owned.Path) to $currentPath."
    }

    $current.Refresh()
    if ($current.MainWindowHandle -ne [IntPtr]::Zero) {
        $Owned.MainWindowHandle = $current.MainWindowHandle
    }
    $current
}

function Stop-OwnedProcess {
    param($Owned)

    if (!$Owned -or $Owned.Stopped) {
        return
    }

    $current = Get-Process -Id $Owned.Id -ErrorAction SilentlyContinue
    if (!$current) {
        $Owned.Stopped = $true
        return
    }

    Assert-OwnedProcess $Owned | Out-Null
    Stop-Process -Id $Owned.Id -Force
    Wait-Process -Id $Owned.Id -ErrorAction SilentlyContinue
    $Owned.Stopped = $true
}

function Wait-ForOwnedWindow {
    param(
        [Parameter(Mandatory = $true)] $Owned,
        [int] $TimeoutSeconds = 10
    )

    $deadline = [DateTime]::UtcNow.AddSeconds($TimeoutSeconds)
    do {
        Start-Sleep -Milliseconds 50
        $current = Assert-OwnedProcess $Owned
    } while ($current.MainWindowHandle -eq [IntPtr]::Zero -and
             [DateTime]::UtcNow -lt $deadline)

    if ($current.MainWindowHandle -eq [IntPtr]::Zero) {
        throw "$($Owned.Kind) process $($Owned.Id) did not expose a window."
    }

    $Owned.MainWindowHandle = $current.MainWindowHandle
    $windowProcessId = Invoke-PerMonitorDpi {
        [LanxiPhase1MatrixNative]::GetProcessId($Owned.MainWindowHandle)
    }
    if ($windowProcessId -ne $Owned.Id) {
        throw "$($Owned.Kind) window belongs to unexpected PID $windowProcessId."
    }
}

function Wait-ForLogText {
    param(
        [Parameter(Mandatory = $true)][string] $Path,
        [Parameter(Mandatory = $true)][string] $Text,
        [Parameter(Mandatory = $true)] $Owned,
        [int] $TimeoutSeconds = 20
    )

    $deadline = [DateTime]::UtcNow.AddSeconds($TimeoutSeconds)
    do {
        Start-Sleep -Milliseconds 50
        Assert-OwnedProcess $Owned | Out-Null
        $ready = (Test-Path -LiteralPath $Path -PathType Leaf) -and
            [bool](Select-String -LiteralPath $Path -SimpleMatch $Text -Quiet)
    } while (!$ready -and [DateTime]::UtcNow -lt $deadline)

    if (!$ready) {
        throw "$($Owned.Kind) did not write expected log text '$Text'. Log=$Path"
    }
}

function New-OwnedProcessRecord {
    param(
        [Parameter(Mandatory = $true)][System.Diagnostics.Process] $Process,
        [Parameter(Mandatory = $true)][string] $Path,
        [Parameter(Mandatory = $true)][string] $Kind,
        [Parameter(Mandatory = $true)][string] $LogPath
    )

    $record = [pscustomobject]@{
        Process = $Process
        Id = $Process.Id
        Path = [System.IO.Path]::GetFullPath($Path)
        Kind = $Kind
        LogPath = $LogPath
        MainWindowHandle = [IntPtr]::Zero
        Stopped = $false
    }
    $script:ownedProcesses.Add($record) | Out-Null
    $record
}

function Start-SafeTarget {
    param([Parameter(Mandatory = $true)][string] $LogPath)

    if (Test-Path -LiteralPath $LogPath -PathType Leaf) {
        [System.IO.File]::Delete($LogPath)
    }

    $process = Start-Process -FilePath $script:safeTargetExe -ArgumentList @(
        "--log=$LogPath"
    ) -PassThru
    $owned = New-OwnedProcessRecord `
        -Process $process `
        -Path $script:safeTargetExe `
        -Kind 'safe-target' `
        -LogPath $LogPath
    Wait-ForOwnedWindow $owned
    Wait-ForLogText `
        -Path $LogPath `
        -Text "READY $($owned.Id)" `
        -Owned $owned
    $owned
}

function Start-Prototype {
    param(
        [Parameter(Mandatory = $true)][string] $Mode,
        [Parameter(Mandatory = $true)][string] $TargetProcessName
    )

    $runId = [DateTime]::UtcNow.ToString('yyyyMMdd-HHmmssfff')
    $logPath = Join-Path $script:logDirectory `
        "phase-1-manual-$($Mode.ToLowerInvariant())-$runId.log"
    $modeArgument = switch ($Mode) {
        'Interactive' { '--lanxi-mode=Interactive' }
        'FullClickThrough' { '--lanxi-mode=FullClickThrough' }
        'Smart' { '--lanxi-mode=Smart' }
        default { throw "Unsupported mode: $Mode" }
    }
    $targetArgument = if ($TargetProcessName -eq 'LanxiPhase1Target') {
        '--lanxi-target-process=LanxiPhase1Target'
    }
    else {
        "--lanxi-target-process=$TargetProcessName"
    }
    $process = Start-Process -FilePath $script:resolvedExecutable -ArgumentList @(
        '-force-d3d11',
        $targetArgument,
        $modeArgument,
        '-logFile',
        $logPath
    ) -PassThru
    $owned = New-OwnedProcessRecord `
        -Process $process `
        -Path $script:resolvedExecutable `
        -Kind "prototype-$Mode" `
        -LogPath $logPath
    Wait-ForOwnedWindow $owned
    Wait-ForLogText `
        -Path $logPath `
        -Text 'Phase 1 runtime ready:' `
        -Owned $owned
    $owned
}

function Get-OwnedWindowBounds {
    param([Parameter(Mandatory = $true)] $Owned)

    Assert-OwnedProcess $Owned | Out-Null
    Invoke-PerMonitorDpi {
        $rect = [LanxiPhase1MatrixNative+Rect]::new()
        if (![LanxiPhase1MatrixNative]::GetWindowRect(
                $Owned.MainWindowHandle,
                [ref] $rect)) {
            throw "GetWindowRect failed with Win32 error $([Runtime.InteropServices.Marshal]::GetLastWin32Error())."
        }
        Convert-NativeRect $rect
    }
}

function Set-OwnedWindowBounds {
    param(
        [Parameter(Mandatory = $true)] $Owned,
        [Parameter(Mandatory = $true)] $Bounds,
        [switch] $Topmost
    )

    Assert-OwnedProcess $Owned | Out-Null
    if ($Bounds.Width -le 0 -or $Bounds.Height -le 0) {
        throw 'Window bounds must be positive.'
    }
    Invoke-PerMonitorDpi {
        $insertAfter = if ($Topmost) {
            [LanxiPhase1MatrixNative]::HwndTopmost
        }
        else {
            [LanxiPhase1MatrixNative]::HwndNotTopmost
        }
        if (![LanxiPhase1MatrixNative]::SetWindowPos(
                $Owned.MainWindowHandle,
                $insertAfter,
                $Bounds.Left,
                $Bounds.Top,
                $Bounds.Width,
                $Bounds.Height,
                [LanxiPhase1MatrixNative]::SwpNoActivate -bor
                    [LanxiPhase1MatrixNative]::SwpShowWindow)) {
            throw "SetWindowPos failed with Win32 error $([Runtime.InteropServices.Marshal]::GetLastWin32Error())."
        }
    }
}

function Show-OwnedWindow {
    param(
        [Parameter(Mandatory = $true)] $Owned,
        [Parameter(Mandatory = $true)][int] $Command
    )

    Assert-OwnedProcess $Owned | Out-Null
    Invoke-PerMonitorDpi {
        [LanxiPhase1MatrixNative]::ShowWindow(
            $Owned.MainWindowHandle,
            $Command) | Out-Null
    }
}

function Get-OwnedWindowDpi {
    param([Parameter(Mandatory = $true)] $Owned)

    Assert-OwnedProcess $Owned | Out-Null
    Invoke-PerMonitorDpi {
        [LanxiPhase1MatrixNative]::GetDpiForWindow($Owned.MainWindowHandle)
    }
}

function Get-TargetClickCount {
    param([Parameter(Mandatory = $true)] $Target)

    if (!(Test-Path -LiteralPath $Target.LogPath -PathType Leaf)) {
        return 0
    }
    @(
        Select-String -LiteralPath $Target.LogPath -Pattern '^CLICK ' |
            ForEach-Object { $_.Line }
    ).Count
}

function Invoke-HitProbe {
    param(
        [Parameter(Mandatory = $true)] $Prototype,
        [Parameter(Mandatory = $true)][int] $X,
        [Parameter(Mandatory = $true)][int] $Y,
        [Parameter(Mandatory = $true)][bool] $ExpectedTransparent,
        [switch] $Click
    )

    Assert-OwnedProcess $Prototype | Out-Null
    Invoke-PerMonitorDpi {
        try {
            if (![LanxiPhase1MatrixNative]::SetCursorPos($X, $Y)) {
                throw "SetCursorPos failed with Win32 error $([Runtime.InteropServices.Marshal]::GetLastWin32Error())."
            }

            $deadline = [DateTime]::UtcNow.AddSeconds(2)
            do {
                Start-Sleep -Milliseconds 25
                $style = [LanxiPhase1MatrixNative]::GetExtendedStyle(
                    $Prototype.MainWindowHandle)
                $transparent = ($style -band
                    [LanxiPhase1MatrixNative]::WsExTransparent) -ne 0
            } while ($transparent -ne $ExpectedTransparent -and
                     [DateTime]::UtcNow -lt $deadline)
            if ($transparent -ne $ExpectedTransparent) {
                throw "Expected WS_EX_TRANSPARENT=$ExpectedTransparent; style=0x$($style.ToString('X8'))."
            }

            $point = [LanxiPhase1MatrixNative+Point]::new()
            $point.X = $X
            $point.Y = $Y
            $hitHandle = [LanxiPhase1MatrixNative]::WindowFromPoint($point)
            $hitProcessId = [LanxiPhase1MatrixNative]::GetProcessId($hitHandle)
            if ($Click) {
                [LanxiPhase1MatrixNative]::ClickLeft()
                Start-Sleep -Milliseconds 250
            }

            [pscustomobject]@{
                X = $X
                Y = $Y
                ExtendedStyle = "0x$($style.ToString('X8'))"
                Transparent = $transparent
                HitProcessId = $hitProcessId
                ClickSent = [bool] $Click
            }
        }
        finally {
            if ($script:cursorCaptured) {
                [LanxiPhase1MatrixNative]::SetCursorPos(
                    $script:originalCursor.X,
                    $script:originalCursor.Y) | Out-Null
            }
        }
    }
}

function Save-ScreenRectangle {
    param(
        [Parameter(Mandatory = $true)] $Bounds,
        [Parameter(Mandatory = $true)][string] $Path
    )

    if (Test-Path -LiteralPath $Path -PathType Leaf) {
        [System.IO.File]::Delete($Path)
    }
    Invoke-PerMonitorDpi {
        $bitmap = New-Object System.Drawing.Bitmap(
            $Bounds.Width,
            $Bounds.Height)
        try {
            $graphics = [System.Drawing.Graphics]::FromImage($bitmap)
            try {
                $graphics.CopyFromScreen(
                    $Bounds.Left,
                    $Bounds.Top,
                    0,
                    0,
                    $bitmap.Size,
                    [System.Drawing.CopyPixelOperation]::SourceCopy)
            }
            finally {
                $graphics.Dispose()
            }
            $bitmap.Save($Path, [System.Drawing.Imaging.ImageFormat]::Png)
        }
        finally {
            $bitmap.Dispose()
        }
    }
}

function Measure-SafeComposite {
    param(
        [Parameter(Mandatory = $true)][string] $BaselinePath,
        [Parameter(Mandatory = $true)][string] $CandidatePath
    )

    $baseline = [System.Drawing.Bitmap]::FromFile($BaselinePath)
    try {
        $candidate = [System.Drawing.Bitmap]::FromFile($CandidatePath)
        try {
            if ($baseline.Width -ne $candidate.Width -or
                $baseline.Height -ne $candidate.Height) {
                throw 'Baseline and candidate capture sizes differ.'
            }

            $total = 0
            $safeCheckerPixels = 0
            $differentPixels = 0
            for ($y = 4; $y -lt $candidate.Height; $y += 8) {
                for ($x = 4; $x -lt $candidate.Width; $x += 8) {
                    $before = $baseline.GetPixel($x, $y)
                    $after = $candidate.GetPixel($x, $y)
                    $isCyan = [Math]::Abs($after.R - 21) -le 8 -and
                        [Math]::Abs($after.G - 196) -le 8 -and
                        [Math]::Abs($after.B - 214) -le 8
                    $isPale = [Math]::Abs($after.R - 232) -le 8 -and
                        [Math]::Abs($after.G - 250) -le 8 -and
                        [Math]::Abs($after.B - 252) -le 8
                    if ($isCyan -or $isPale) {
                        $safeCheckerPixels++
                    }

                    $difference = [Math]::Abs($after.R - $before.R) +
                        [Math]::Abs($after.G - $before.G) +
                        [Math]::Abs($after.B - $before.B)
                    if ($difference -ge 60) {
                        $differentPixels++
                    }
                    $total++
                }
            }

            [pscustomobject]@{
                safeCheckerRatio = $safeCheckerPixels / [double] $total
                differenceRatio = $differentPixels / [double] $total
                sampledPixels = $total
            }
        }
        finally {
            $candidate.Dispose()
        }
    }
    finally {
        $baseline.Dispose()
    }
}

function Wait-ForStableSafeComposite {
    param(
        [Parameter(Mandatory = $true)] $Bounds,
        [Parameter(Mandatory = $true)][string] $BaselinePath,
        [Parameter(Mandatory = $true)][string] $CandidatePath,
        [int] $TimeoutSeconds = 8
    )

    $deadline = [DateTime]::UtcNow.AddSeconds($TimeoutSeconds)
    $measurement = $null
    do {
        Save-ScreenRectangle -Bounds $Bounds -Path $CandidatePath
        $measurement = Measure-SafeComposite `
            -BaselinePath $BaselinePath `
            -CandidatePath $CandidatePath
        $stable = $measurement.safeCheckerRatio -ge 0.20 -and
            $measurement.differenceRatio -ge 0.03
        if (!$stable) {
            Start-Sleep -Milliseconds 150
        }
    } while (!$stable -and [DateTime]::UtcNow -lt $deadline)

    if (!$stable) {
        throw "Stable safe composite was not observed. safeCheckerRatio=$($measurement.safeCheckerRatio); differenceRatio=$($measurement.differenceRatio)."
    }
    $measurement
}

function Capture-SafeComposite {
    param(
        [Parameter(Mandatory = $true)] $Target,
        [Parameter(Mandatory = $true)] $Prototype,
        [Parameter(Mandatory = $true)][string] $Path,
        [Parameter(Mandatory = $true)][string] $BaselinePath
    )

    Assert-OwnedProcess $Target | Out-Null
    Assert-OwnedProcess $Prototype | Out-Null
    $targetBounds = Get-OwnedWindowBounds $Target
    $prototypeBounds = Get-OwnedWindowBounds $Prototype
    foreach ($property in @('Left', 'Top', 'Width', 'Height')) {
        if ([Math]::Abs($targetBounds.$property - $prototypeBounds.$property) -gt 2) {
            throw "Capture bounds are not fully backed by the safe target: $property."
        }
    }
    if ($prototypeBounds.Width -le 0 -or $prototypeBounds.Height -le 0 -or
        $prototypeBounds.Width -gt 1600 -or $prototypeBounds.Height -gt 1600) {
        throw "Capture bounds are outside the safe limit: $($prototypeBounds.Width) x $($prototypeBounds.Height)."
    }

    $measurement = Wait-ForStableSafeComposite `
        -Bounds $prototypeBounds `
        -BaselinePath $BaselinePath `
        -CandidatePath $Path

    $file = Get-Item -LiteralPath $Path
    if ($file.Length -le 0) {
        throw "Safe composite capture is empty: $Path"
    }
    [pscustomobject]@{
        Path = $file.FullName
        Width = $prototypeBounds.Width
        Height = $prototypeBounds.Height
        Sha256 = (Get-FileHash -LiteralPath $file.FullName -Algorithm SHA256).Hash
        safeCheckerRatio = $measurement.safeCheckerRatio
        differenceRatio = $measurement.differenceRatio
        sampledPixels = $measurement.sampledPixels
    }
}

function Add-Check {
    param(
        [Parameter(Mandatory = $true)][string] $Name,
        [Parameter(Mandatory = $true)][ValidateSet('Passed', 'Failed', 'Unavailable')]
        [string] $Status,
        [Parameter(Mandatory = $true)] $Evidence
    )

    $script:checks.Add([ordered]@{
        name = $Name
        status = $Status
        evidence = $Evidence
    }) | Out-Null
}

function Add-FailedCheckIfMissing {
    param(
        [Parameter(Mandatory = $true)][string] $Name,
        [Parameter(Mandatory = $true)][string] $Message
    )

    $exists = @($script:checks | Where-Object { $_.name -eq $Name }).Count -gt 0
    if (!$exists) {
        Add-Check -Name $Name -Status Failed -Evidence ([ordered]@{
            error = $Message
        })
    }
}

function New-ModeBounds {
    param(
        [Parameter(Mandatory = $true)] $Monitor,
        [Parameter(Mandatory = $true)] $CurrentBounds
    )

    $width = [Math]::Min(
        [Math]::Max(360, $CurrentBounds.Width),
        [Math]::Min(900, $Monitor.WorkArea.Width - 40))
    $height = [Math]::Min(
        [Math]::Max(560, $CurrentBounds.Height),
        [Math]::Min(1000, $Monitor.WorkArea.Height - 40))
    [pscustomobject]@{
        Left = $Monitor.WorkArea.Right - $width - 20
        Top = $Monitor.WorkArea.Bottom - $height - 20
        Width = $width
        Height = $height
    }
}

function Invoke-ModeCheck {
    param(
        [Parameter(Mandatory = $true)][string] $Mode,
        [Parameter(Mandatory = $true)] $Target,
        [Parameter(Mandatory = $true)] $Monitor
    )

    $prototype = $null
    $baselinePath = $null
    $expectedChecks = switch ($Mode) {
        'Interactive' { @('interactive-hit') }
        'FullClickThrough' { @('full-click-through-hit') }
        'Smart' { @('smart-outside-hit', 'smart-model-hit') }
    }
    try {
        $prototype = Start-Prototype `
            -Mode $Mode `
            -TargetProcessName 'LanxiPhase1TargetMissing'
        $modeBounds = New-ModeBounds `
            -Monitor $Monitor `
            -CurrentBounds (Get-OwnedWindowBounds $prototype)
        Set-OwnedWindowBounds -Owned $Target -Bounds $modeBounds -Topmost
        Start-Sleep -Milliseconds 300
        $baselinePath = Join-Path $script:toolDirectory `
            "phase-1-manual-$($Mode.ToLowerInvariant())-baseline.png"
        Save-ScreenRectangle -Bounds $modeBounds -Path $baselinePath
        Set-OwnedWindowBounds -Owned $prototype -Bounds $modeBounds -Topmost

        $capturePath = Join-Path $script:evidenceDirectory `
            "phase-1-manual-$($Mode.ToLowerInvariant()).png"
        if (Test-Path -LiteralPath $capturePath -PathType Leaf) {
            [System.IO.File]::Delete($capturePath)
        }
        $capture = Capture-SafeComposite `
            -Target $Target `
            -Prototype $prototype `
            -Path $capturePath `
            -BaselinePath $baselinePath
        $centerX = $modeBounds.Left + [int]($modeBounds.Width / 2)
        $centerY = $modeBounds.Top + [int]($modeBounds.Height / 2)

        if ($Mode -eq 'Interactive') {
            $hit = Invoke-HitProbe `
                -Prototype $prototype `
                -X $centerX `
                -Y $centerY `
                -ExpectedTransparent $false
            if ($hit.HitProcessId -ne $prototype.Id) {
                throw "Interactive center resolved to PID $($hit.HitProcessId), expected $($prototype.Id)."
            }
            Add-Check -Name 'interactive-hit' -Status Passed -Evidence ([ordered]@{
                prototypeProcessId = $prototype.Id
                hit = $hit
                capture = $capture
            })
        }
        elseif ($Mode -eq 'FullClickThrough') {
            $beforeClicks = Get-TargetClickCount $Target
            $hit = Invoke-HitProbe `
                -Prototype $prototype `
                -X $centerX `
                -Y $centerY `
                -ExpectedTransparent $true `
                -Click
            $afterClicks = Get-TargetClickCount $Target
            if ($hit.HitProcessId -ne $Target.Id -or
                $afterClicks -ne ($beforeClicks + 1)) {
                throw "Full click-through did not reach only the safe target. HitPID=$($hit.HitProcessId); clicks=$beforeClicks->$afterClicks."
            }
            Add-Check -Name 'full-click-through-hit' -Status Passed -Evidence ([ordered]@{
                prototypeProcessId = $prototype.Id
                safeTargetProcessId = $Target.Id
                clicksBefore = $beforeClicks
                clicksAfter = $afterClicks
                hit = $hit
                capture = $capture
            })
        }
        else {
            $outsideX = $modeBounds.Left + 20
            $outsideY = $modeBounds.Top + 50
            $beforeOutside = Get-TargetClickCount $Target
            $outsideHit = Invoke-HitProbe `
                -Prototype $prototype `
                -X $outsideX `
                -Y $outsideY `
                -ExpectedTransparent $true `
                -Click
            $afterOutside = Get-TargetClickCount $Target
            if ($outsideHit.HitProcessId -ne $Target.Id -or
                $afterOutside -ne ($beforeOutside + 1)) {
                throw "Smart outside did not reach only the safe target. HitPID=$($outsideHit.HitProcessId); clicks=$beforeOutside->$afterOutside."
            }
            Add-Check -Name 'smart-outside-hit' -Status Passed -Evidence ([ordered]@{
                prototypeProcessId = $prototype.Id
                safeTargetProcessId = $Target.Id
                clicksBefore = $beforeOutside
                clicksAfter = $afterOutside
                hit = $outsideHit
                capture = $capture
            })

            $beforeCenter = Get-TargetClickCount $Target
            $centerHit = Invoke-HitProbe `
                -Prototype $prototype `
                -X $centerX `
                -Y $centerY `
                -ExpectedTransparent $false `
                -Click
            $afterCenter = Get-TargetClickCount $Target
            if ($centerHit.HitProcessId -ne $prototype.Id -or
                $afterCenter -ne $beforeCenter) {
                throw "Smart center did not stay with Unity. HitPID=$($centerHit.HitProcessId); clicks=$beforeCenter->$afterCenter."
            }
            Add-Check -Name 'smart-model-hit' -Status Passed -Evidence ([ordered]@{
                prototypeProcessId = $prototype.Id
                clicksBefore = $beforeCenter
                clicksAfter = $afterCenter
                hit = $centerHit
                capture = $capture
            })
        }
    }
    catch {
        foreach ($name in $expectedChecks) {
            Add-FailedCheckIfMissing -Name $name -Message $_.Exception.Message
        }
    }
    finally {
        Stop-OwnedProcess $prototype
        if ($baselinePath -and
            (Test-Path -LiteralPath $baselinePath -PathType Leaf)) {
            [System.IO.File]::Delete($baselinePath)
        }
    }
}

function Get-ExpectedRightBottomDock {
    param(
        [Parameter(Mandatory = $true)] $TargetBounds,
        [Parameter(Mandatory = $true)] $PetBounds,
        [Parameter(Mandatory = $true)] $WorkArea
    )

    $targetRight = $TargetBounds.Left + $TargetBounds.Width
    $targetBottom = $TargetBounds.Top + $TargetBounds.Height
    $left = $targetRight + 12
    $top = $targetBottom - $PetBounds.Height
    $left = [Math]::Max(
        $WorkArea.Left,
        [Math]::Min($left, $WorkArea.Right - $PetBounds.Width))
    $top = [Math]::Max(
        $WorkArea.Top,
        [Math]::Min($top, $WorkArea.Bottom - $PetBounds.Height))
    [pscustomobject]@{ Left = $left; Top = $top }
}

function Wait-ForDockConvergence {
    param(
        [Parameter(Mandatory = $true)] $Prototype,
        [Parameter(Mandatory = $true)] $Expected,
        [int] $TimeoutMilliseconds = 3000,
        [int] $Tolerance = 35
    )

    $deadline = [DateTime]::UtcNow.AddMilliseconds($TimeoutMilliseconds)
    do {
        Start-Sleep -Milliseconds 75
        $observed = Get-OwnedWindowBounds $Prototype
        $converged = [Math]::Abs($observed.Left - $Expected.Left) -le $Tolerance -and
            [Math]::Abs($observed.Top - $Expected.Top) -le $Tolerance
    } while (!$converged -and [DateTime]::UtcNow -lt $deadline)

    [pscustomobject]@{
        Converged = $converged
        Expected = $Expected
        Observed = $observed
    }
}

function New-LifecycleTargetBounds {
    param(
        [Parameter(Mandatory = $true)] $Monitor,
        [Parameter(Mandatory = $true)] $PetBounds,
        [int] $HorizontalOffset = 40
    )

    $width = [Math]::Min(
        520,
        $Monitor.WorkArea.Width - $PetBounds.Width - 100)
    $width = [Math]::Max(320, $width)
    $height = [Math]::Min(420, $Monitor.WorkArea.Height - 80)
    [pscustomobject]@{
        Left = $Monitor.WorkArea.Left + $HorizontalOffset
        Top = $Monitor.WorkArea.Bottom - $height - 20
        Width = $width
        Height = $height
    }
}

function Test-WithinWorkArea {
    param(
        [Parameter(Mandatory = $true)] $Bounds,
        [Parameter(Mandatory = $true)] $WorkArea
    )

    $Bounds.Left -ge $WorkArea.Left -and
        $Bounds.Top -ge $WorkArea.Top -and
        $Bounds.Right -le $WorkArea.Right -and
        $Bounds.Bottom -le $WorkArea.Bottom
}

function Invoke-LifecycleMatrix {
    param([Parameter(Mandatory = $true)] [object[]] $Monitors)

    $target = $null
    $replacementTarget = $null
    $prototype = $null
    $preferred = @($Monitors | Where-Object { !$_.Primary } | Select-Object -First 1)
    if ($preferred.Count -eq 0) {
        $preferred = @($Monitors | Where-Object { $_.Primary } | Select-Object -First 1)
    }
    $monitor = $preferred[0]

    try {
        $targetLog = Join-Path $script:logDirectory `
            "phase-1-target-lifecycle-$([DateTime]::UtcNow.ToString('yyyyMMdd-HHmmssfff')).log"
        $target = Start-SafeTarget -LogPath $targetLog
        $prototype = Start-Prototype `
            -Mode Smart `
            -TargetProcessName 'LanxiPhase1Target'

        $initialPet = Get-OwnedWindowBounds $prototype
        $petSize = [pscustomobject]@{
            Left = $initialPet.Left
            Top = $initialPet.Top
            Right = $initialPet.Left + [Math]::Min(480, $monitor.WorkArea.Width - 80)
            Bottom = $initialPet.Top + [Math]::Min(760, $monitor.WorkArea.Height - 40)
            Width = [Math]::Min(480, $monitor.WorkArea.Width - 80)
            Height = [Math]::Min(760, $monitor.WorkArea.Height - 40)
        }
        $targetBounds = New-LifecycleTargetBounds `
            -Monitor $monitor `
            -PetBounds $petSize
        Set-OwnedWindowBounds -Owned $target -Bounds $targetBounds
        Set-OwnedWindowBounds -Owned $prototype -Bounds $petSize -Topmost
        $expected = Get-ExpectedRightBottomDock `
            -TargetBounds $targetBounds `
            -PetBounds $petSize `
            -WorkArea $monitor.WorkArea
        $initialDock = Wait-ForDockConvergence `
            -Prototype $prototype `
            -Expected $expected
        if (!$initialDock.Converged) {
            throw 'Initial safe-target docking did not converge.'
        }
        $targetVisible = Invoke-PerMonitorDpi {
            [LanxiPhase1MatrixNative]::IsWindowVisible($target.MainWindowHandle)
        }
        Add-Check -Name 'initial-docking' -Status Passed -Evidence ([ordered]@{
            safeTargetProcessId = $target.Id
            prototypeProcessId = $prototype.Id
            targetVisible = $targetVisible
            monitorPrimary = $monitor.Primary
            convergence = $initialDock
        })

        $beforeMove = Get-OwnedWindowBounds $prototype
        $movedTargetBounds = [pscustomobject]@{
            Left = $targetBounds.Left + 220
            Top = $targetBounds.Top
            Width = $targetBounds.Width
            Height = $targetBounds.Height
        }
        Set-OwnedWindowBounds -Owned $target -Bounds $movedTargetBounds
        $expected = Get-ExpectedRightBottomDock `
            -TargetBounds $movedTargetBounds `
            -PetBounds $petSize `
            -WorkArea $monitor.WorkArea
        $moveDock = Wait-ForDockConvergence `
            -Prototype $prototype `
            -Expected $expected
        $afterMove = $moveDock.Observed
        $targetDisplacement = [Math]::Abs(
            $movedTargetBounds.Left - $targetBounds.Left)
        $petDisplacement = [Math]::Sqrt(
            [Math]::Pow($afterMove.Left - $beforeMove.Left, 2) +
            [Math]::Pow($afterMove.Top - $beforeMove.Top, 2))
        if (!$moveDock.Converged -or $targetDisplacement -lt 160 -or
            $petDisplacement -lt 120) {
            throw "Move/follow check failed. target=$targetDisplacement pet=$petDisplacement."
        }
        Add-Check -Name 'target-move-follow' -Status Passed -Evidence ([ordered]@{
            targetDisplacementPixels = $targetDisplacement
            prototypeDisplacementPixels = $petDisplacement
            convergence = $moveDock
        })

        $resizedTargetBounds = [pscustomobject]@{
            Left = $movedTargetBounds.Left
            Top = $movedTargetBounds.Top - 60
            Width = $movedTargetBounds.Width + 120
            Height = $movedTargetBounds.Height + 60
        }
        Set-OwnedWindowBounds -Owned $target -Bounds $resizedTargetBounds
        $expected = Get-ExpectedRightBottomDock `
            -TargetBounds $resizedTargetBounds `
            -PetBounds $petSize `
            -WorkArea $monitor.WorkArea
        $resizeDock = Wait-ForDockConvergence `
            -Prototype $prototype `
            -Expected $expected
        if (!$resizeDock.Converged -or
            !(Test-WithinWorkArea $resizeDock.Observed $monitor.WorkArea)) {
            throw 'Resize check left the prototype outside the valid work area.'
        }
        Add-Check -Name 'target-resize' -Status Passed -Evidence ([ordered]@{
            targetBounds = $resizedTargetBounds
            convergence = $resizeDock
        })

        Show-OwnedWindow `
            -Owned $target `
            -Command ([LanxiPhase1MatrixNative]::SwMinimize)
        Start-Sleep -Milliseconds 1500
        $targetMinimized = Invoke-PerMonitorDpi {
            [LanxiPhase1MatrixNative]::IsIconic($target.MainWindowHandle)
        }
        $livePrototype = Assert-OwnedProcess $prototype
        if (!$targetMinimized -or !$livePrototype.Responding) {
            throw 'Minimize/detach check failed.'
        }
        Add-Check -Name 'target-minimize' -Status Passed -Evidence ([ordered]@{
            targetMinimized = $targetMinimized
            prototypeAlive = $true
            prototypeResponding = $livePrototype.Responding
            waitMilliseconds = 1500
        })

        $beforeRestore = Get-OwnedWindowBounds $prototype
        Show-OwnedWindow `
            -Owned $target `
            -Command ([LanxiPhase1MatrixNative]::SwRestore)
        $restoredBounds = [pscustomobject]@{
            Left = $monitor.WorkArea.Left + 80
            Top = $resizedTargetBounds.Top
            Width = $resizedTargetBounds.Width
            Height = $resizedTargetBounds.Height
        }
        Set-OwnedWindowBounds -Owned $target -Bounds $restoredBounds
        $expected = Get-ExpectedRightBottomDock `
            -TargetBounds $restoredBounds `
            -PetBounds $petSize `
            -WorkArea $monitor.WorkArea
        $restoreDock = Wait-ForDockConvergence `
            -Prototype $prototype `
            -Expected $expected
        $restoreMovement = [Math]::Abs(
            $restoreDock.Observed.Left - $beforeRestore.Left)
        if (!$restoreDock.Converged -or $restoreMovement -lt 80) {
            throw "Restore/recovery did not renew follower movement. movement=$restoreMovement."
        }
        Add-Check -Name 'target-restore' -Status Passed -Evidence ([ordered]@{
            movementPixels = $restoreMovement
            convergence = $restoreDock
        })

        $oldTargetId = $target.Id
        Stop-OwnedProcess $target
        Start-Sleep -Milliseconds 500
        $replacementLog = Join-Path $script:logDirectory `
            "phase-1-target-replacement-$([DateTime]::UtcNow.ToString('yyyyMMdd-HHmmssfff')).log"
        $replacementTarget = Start-SafeTarget -LogPath $replacementLog
        $replacementBounds = [pscustomobject]@{
            Left = $monitor.WorkArea.Left + 420
            Top = $targetBounds.Top
            Width = $targetBounds.Width
            Height = $targetBounds.Height
        }
        Set-OwnedWindowBounds -Owned $replacementTarget -Bounds $replacementBounds
        $expected = Get-ExpectedRightBottomDock `
            -TargetBounds $replacementBounds `
            -PetBounds $petSize `
            -WorkArea $monitor.WorkArea
        $restartDock = Wait-ForDockConvergence `
            -Prototype $prototype `
            -Expected $expected
        if ($replacementTarget.Id -eq $oldTargetId -or !$restartDock.Converged) {
            throw 'Replacement target PID recovery failed.'
        }
        Add-Check -Name 'target-restart' -Status Passed -Evidence ([ordered]@{
            previousProcessId = $oldTargetId
            replacementProcessId = $replacementTarget.Id
            convergence = $restartDock
        })

        $primary = @($Monitors | Where-Object { $_.Primary })[0]
        $primaryTargetBounds = New-LifecycleTargetBounds `
            -Monitor $primary `
            -PetBounds $petSize
        Set-OwnedWindowBounds -Owned $replacementTarget -Bounds $primaryTargetBounds
        $expected = Get-ExpectedRightBottomDock `
            -TargetBounds $primaryTargetBounds `
            -PetBounds $petSize `
            -WorkArea $primary.WorkArea
        $primaryDock = Wait-ForDockConvergence `
            -Prototype $prototype `
            -Expected $expected
        $primaryDpi = Get-OwnedWindowDpi $replacementTarget
        if (!$primaryDock.Converged -or $primaryDpi -le 0) {
            throw 'Primary-monitor DPI/follower check failed.'
        }
        Add-Check -Name 'primary-monitor' -Status Passed -Evidence ([ordered]@{
            dpi = $primaryDpi
            workArea = $primary.WorkArea
            convergence = $primaryDock
        })

        $secondaryEvidence = @()
        $secondaryMonitors = @($Monitors | Where-Object { !$_.Primary })
        if ($secondaryMonitors.Count -eq 0) {
            Add-Check -Name 'secondary-monitor' -Status Unavailable -Evidence ([ordered]@{
                monitorCount = $Monitors.Count
            })
        }
        else {
            foreach ($secondary in $secondaryMonitors) {
                $secondaryTargetBounds = New-LifecycleTargetBounds `
                    -Monitor $secondary `
                    -PetBounds $petSize
                Set-OwnedWindowBounds `
                    -Owned $replacementTarget `
                    -Bounds $secondaryTargetBounds
                $expected = Get-ExpectedRightBottomDock `
                    -TargetBounds $secondaryTargetBounds `
                    -PetBounds $petSize `
                    -WorkArea $secondary.WorkArea
                $secondaryDock = Wait-ForDockConvergence `
                    -Prototype $prototype `
                    -Expected $expected
                $secondaryDpi = Get-OwnedWindowDpi $replacementTarget
                if (!$secondaryDock.Converged -or $secondaryDpi -le 0) {
                    throw 'Secondary-monitor DPI/follower check failed.'
                }
                $secondaryEvidence += [ordered]@{
                    dpi = $secondaryDpi
                    workArea = $secondary.WorkArea
                    convergence = $secondaryDock
                }
            }
            Add-Check -Name 'secondary-monitor' -Status Passed -Evidence ([ordered]@{
                monitorCount = $Monitors.Count
                monitors = $secondaryEvidence
            })
        }

        Stop-OwnedProcess $prototype
        $targetAfterUnityExit = Assert-OwnedProcess $replacementTarget
        if (!$targetAfterUnityExit.Responding) {
            throw 'Safe target stopped responding after Unity exited.'
        }
        Add-Check -Name 'unity-exit-target-survives' -Status Passed -Evidence ([ordered]@{
            stoppedPrototypeProcessId = $prototype.Id
            safeTargetProcessId = $replacementTarget.Id
            safeTargetAlive = $true
            safeTargetResponding = $targetAfterUnityExit.Responding
        })

        $missingPrototype = $null
        try {
            $missingPrototype = Start-Prototype `
                -Mode Smart `
                -TargetProcessName 'LanxiPhase1TargetMissing'
            Start-Sleep -Milliseconds 1500
            $missingLive = Assert-OwnedProcess $missingPrototype
            Add-Check -Name 'target-missing-startup' -Status Passed -Evidence ([ordered]@{
                prototypeProcessId = $missingPrototype.Id
                alive = $true
                responding = $missingLive.Responding
                targetOverride = 'LanxiPhase1TargetMissing'
            })
        }
        finally {
            Stop-OwnedProcess $missingPrototype
        }

        Stop-OwnedProcess $replacementTarget
    }
    catch {
        $message = $_.Exception.Message
        foreach ($name in @(
            'initial-docking',
            'target-move-follow',
            'target-resize',
            'target-minimize',
            'target-restore',
            'target-restart',
            'primary-monitor',
            'secondary-monitor',
            'unity-exit-target-survives',
            'target-missing-startup')) {
            Add-FailedCheckIfMissing -Name $name -Message $message
        }
    }
    finally {
        Stop-OwnedProcess $prototype
        Stop-OwnedProcess $replacementTarget
        Stop-OwnedProcess $target
    }
}

function Ensure-SafeTargetExecutable {
    param(
        [Parameter(Mandatory = $true)][string] $SourcePath,
        [Parameter(Mandatory = $true)][string] $OutputPath,
        [Parameter(Mandatory = $true)][string] $HashPath
    )

    $sourceHash = (Get-FileHash -LiteralPath $SourcePath -Algorithm SHA256).Hash
    $storedHash = if (Test-Path -LiteralPath $HashPath -PathType Leaf) {
        [System.IO.File]::ReadAllText($HashPath).Trim()
    }
    else {
        ''
    }
    if ((Test-Path -LiteralPath $OutputPath -PathType Leaf) -and
        $storedHash -eq $sourceHash) {
        return
    }

    if (Test-Path -LiteralPath $OutputPath -PathType Leaf) {
        [System.IO.File]::Delete($OutputPath)
    }
    $source = [System.IO.File]::ReadAllText($SourcePath)
    Add-Type `
        -TypeDefinition $source `
        -Language CSharp `
        -OutputAssembly $OutputPath `
        -OutputType WindowsApplication `
        -ReferencedAssemblies @(
            'System.dll',
            'System.Drawing.dll',
            'System.Windows.Forms.dll'
        )
    if (!(Test-Path -LiteralPath $OutputPath -PathType Leaf)) {
        throw "Safe target compiler did not create $OutputPath."
    }
    [System.IO.File]::WriteAllText(
        $HashPath,
        $sourceHash,
        [System.Text.UTF8Encoding]::new($false))
}

$repositoryRoot = (Resolve-Path (Join-Path $PSScriptRoot '..\..')).Path
$artifactRoot = [System.IO.Path]::GetFullPath(
    (Join-Path $repositoryRoot 'artifacts\phase-1'))
$resolvedExecutable = [System.IO.Path]::GetFullPath(
    (Resolve-Path -LiteralPath $ExecutablePath).Path)
$artifactPrefix = $artifactRoot.TrimEnd('\') + '\'
if (!$resolvedExecutable.StartsWith(
        $artifactPrefix,
        [StringComparison]::OrdinalIgnoreCase)) {
    throw "Executable must be under $artifactRoot."
}

$toolDirectory = Join-Path $repositoryRoot '.local\tools'
$logDirectory = Join-Path $repositoryRoot '.local\logs'
$evidenceDirectory = Join-Path $repositoryRoot '.local\evidence'
foreach ($directory in @($toolDirectory, $logDirectory, $evidenceDirectory)) {
    [System.IO.Directory]::CreateDirectory($directory) | Out-Null
}
$safeTargetSource = Join-Path $repositoryRoot `
    'scripts\verification\helpers\LanxiPhase1Target.cs'
$safeTargetExe = Join-Path $toolDirectory 'LanxiPhase1Target.exe'
$safeTargetHash = Join-Path $toolDirectory 'LanxiPhase1Target.sha256'
$evidencePath = Join-Path $evidenceDirectory 'phase-1-manual.json'

$checks = New-Object System.Collections.ArrayList
$ownedProcesses = New-Object System.Collections.ArrayList
$cursorCaptured = $false
$originalCursor = [LanxiPhase1MatrixNative+Point]::new()
$fatalError = $null

try {
    Ensure-SafeTargetExecutable `
        -SourcePath $safeTargetSource `
        -OutputPath $safeTargetExe `
        -HashPath $safeTargetHash

    $cursorCaptured = Invoke-PerMonitorDpi {
        [LanxiPhase1MatrixNative]::GetCursorPos([ref] $script:originalCursor)
    }
    if (!$cursorCaptured) {
        throw "GetCursorPos failed with Win32 error $([Runtime.InteropServices.Marshal]::GetLastWin32Error())."
    }

    $monitors = @(Get-MonitorSnapshots)
    if ($monitors.Count -eq 0) {
        throw 'EnumDisplayMonitors returned no displays.'
    }
    $preferred = @($monitors | Where-Object { !$_.Primary } | Select-Object -First 1)
    if ($preferred.Count -eq 0) {
        $preferred = @($monitors | Where-Object { $_.Primary } | Select-Object -First 1)
    }

    $modeTargetLog = Join-Path $logDirectory `
        "phase-1-target-modes-$([DateTime]::UtcNow.ToString('yyyyMMdd-HHmmssfff')).log"
    $modeTarget = Start-SafeTarget -LogPath $modeTargetLog
    try {
        Invoke-ModeCheck -Mode Interactive -Target $modeTarget -Monitor $preferred[0]
        Invoke-ModeCheck -Mode FullClickThrough -Target $modeTarget -Monitor $preferred[0]
        Invoke-ModeCheck -Mode Smart -Target $modeTarget -Monitor $preferred[0]
    }
    finally {
        Stop-OwnedProcess $modeTarget
    }

    Invoke-LifecycleMatrix -Monitors $monitors
}
catch {
    $fatalError = $_
    Add-Check -Name 'matrix-infrastructure' -Status Failed -Evidence ([ordered]@{
        error = $_.Exception.Message
    })
}
finally {
    if ($cursorCaptured) {
        try {
            Invoke-PerMonitorDpi {
                [LanxiPhase1MatrixNative]::SetCursorPos(
                    $originalCursor.X,
                    $originalCursor.Y) | Out-Null
            }
        }
        catch {
            Add-Check -Name 'cursor-restore' -Status Failed -Evidence ([ordered]@{
                error = $_.Exception.Message
            })
        }
    }

    for ($index = $ownedProcesses.Count - 1; $index -ge 0; $index--) {
        try {
            Stop-OwnedProcess $ownedProcesses[$index]
        }
        catch {
            Add-Check -Name "cleanup-$index" -Status Failed -Evidence ([ordered]@{
                error = $_.Exception.Message
                processId = $ownedProcesses[$index].Id
            })
        }
    }

    $failedCount = @($checks | Where-Object { $_.status -eq 'Failed' }).Count
    $result = if ($failedCount -gt 0) { 'Failed' } else { 'Passed' }
    $evidence = [ordered]@{
        result = $result
        generatedAtUtc = [DateTime]::UtcNow.ToString('o')
        executablePath = $resolvedExecutable
        safeTargetPath = $safeTargetExe
        checks = @($checks)
        privacy = [ordered]@{
            titlesRead = $false
            realTargetsMutated = $false
            captureSource = 'safe-target-only'
        }
    }
    [System.IO.File]::WriteAllText(
        $evidencePath,
        ($evidence | ConvertTo-Json -Depth 12),
        [System.Text.UTF8Encoding]::new($false))
}

if ($result -eq 'Failed') {
    if ($fatalError) {
        throw $fatalError
    }
    throw "Phase 1 manual matrix failed. Evidence: $evidencePath"
}

[pscustomobject]@{
    Result = $result
    Checks = $checks.Count
    EvidencePath = $evidencePath
}
