using System;
using System.ComponentModel;
using System.Diagnostics;
using System.Runtime.InteropServices;
using System.Threading;
using Lanxi.Desktop.Geometry;

namespace Lanxi.Desktop.Overlay
{
    public sealed class Win32OverlayWindow
    {
        private const int GwlStyle = -16;
        private const int GwlExStyle = -20;
        private const uint SwpNoSize = 0x0001;
        private const uint SwpNoMove = 0x0002;
        private const uint SwpNoActivate = 0x0010;
        private const uint SwpFrameChanged = 0x0020;
        private static readonly IntPtr HwndTopmost = new IntPtr(-1);

        private readonly int handleAttempts;
        private readonly int handleRetryDelayMilliseconds;

        public Win32OverlayWindow(
            int handleAttempts = 40,
            int handleRetryDelayMilliseconds = 25)
        {
            if (handleAttempts <= 0)
            {
                throw new ArgumentOutOfRangeException(nameof(handleAttempts));
            }

            if (handleRetryDelayMilliseconds < 0)
            {
                throw new ArgumentOutOfRangeException(
                    nameof(handleRetryDelayMilliseconds));
            }

            this.handleAttempts = handleAttempts;
            this.handleRetryDelayMilliseconds = handleRetryDelayMilliseconds;
        }

        public void Apply(
            OverlayInteractionMode mode,
            bool pointerInsideHitRegion)
        {
            EnsureWindows();
            var handle = GetMainWindowHandle();
            var baseWindowStyle = ReadWindowStyle(handle, GwlStyle, "GWL_STYLE");
            var baseExtendedStyle = ReadWindowStyle(
                handle,
                GwlExStyle,
                "GWL_EXSTYLE");
            var desiredWindowStyle = WindowStylePolicy.GetFramelessStyle(
                baseWindowStyle);
            var desiredExtendedStyle = WindowStylePolicy.GetExtendedStyle(
                baseExtendedStyle,
                mode,
                pointerInsideHitRegion);

            WriteWindowStyle(handle, GwlStyle, "GWL_STYLE", desiredWindowStyle);
            WriteWindowStyle(
                handle,
                GwlExStyle,
                "GWL_EXSTYLE",
                desiredExtendedStyle);
            if (!NativeMethods.SetWindowPos(
                    handle,
                    HwndTopmost,
                    0,
                    0,
                    0,
                    0,
                    SwpNoSize | SwpNoMove | SwpNoActivate | SwpFrameChanged))
            {
                ThrowLastError("SetWindowPos");
            }

            var margins = new NativeMethods.Margins(-1);
            NativeMethods.SetLastError(0);
            var result = NativeMethods.DwmExtendFrameIntoClientArea(
                handle,
                ref margins);
            if (result != 0)
            {
                var lastError = Marshal.GetLastWin32Error();
                var errorCode = lastError == 0 ? result : lastError;
                throw new Win32Exception(
                    errorCode,
                    $"DwmExtendFrameIntoClientArea failed; " +
                    $"LastWin32Error={lastError}; HRESULT=0x{result:X8}.");
            }
        }

        public long ReadExtendedStyle()
        {
            EnsureWindows();
            return ReadWindowStyle(
                GetMainWindowHandle(),
                GwlExStyle,
                "GWL_EXSTYLE");
        }

        public long ReadStandardStyle()
        {
            EnsureWindows();
            return ReadWindowStyle(
                GetMainWindowHandle(),
                GwlStyle,
                "GWL_STYLE");
        }

        public DesktopRect GetBounds()
        {
            EnsureWindows();
            var handle = GetMainWindowHandle();
            if (!NativeMethods.GetWindowRect(handle, out var rect))
            {
                ThrowLastError("GetWindowRect");
            }

            return new DesktopRect(
                rect.Left,
                rect.Top,
                checked(rect.Right - rect.Left),
                checked(rect.Bottom - rect.Top));
        }

        public void MoveTo(DesktopPoint topLeft)
        {
            EnsureWindows();
            if (!NativeMethods.SetWindowPos(
                    GetMainWindowHandle(),
                    HwndTopmost,
                    topLeft.X,
                    topLeft.Y,
                    0,
                    0,
                    SwpNoSize | SwpNoActivate))
            {
                ThrowLastError("SetWindowPos");
            }
        }

        private IntPtr GetMainWindowHandle()
        {
            for (var attempt = 0; attempt < handleAttempts; attempt++)
            {
                using (var process = Process.GetCurrentProcess())
                {
                    process.Refresh();
                    if (process.MainWindowHandle != IntPtr.Zero)
                    {
                        return process.MainWindowHandle;
                    }
                }

                if (attempt + 1 < handleAttempts &&
                    handleRetryDelayMilliseconds > 0)
                {
                    Thread.Sleep(handleRetryDelayMilliseconds);
                }
            }

            throw new TimeoutException(
                $"The Unity player main window handle remained zero after " +
                $"{handleAttempts} bounded attempts.");
        }

        private static long ReadWindowStyle(
            IntPtr handle,
            int index,
            string styleName)
        {
            NativeMethods.SetLastError(0);
            var value = IntPtr.Size == 8
                ? NativeMethods.GetWindowLongPtr64(handle, index)
                : NativeMethods.GetWindowLong32(handle, index);
            var error = Marshal.GetLastWin32Error();
            if (value == IntPtr.Zero && error != 0)
            {
                throw new Win32Exception(
                    error,
                    $"GetWindowLongPtr({styleName}) failed; " +
                    $"LastWin32Error={error}.");
            }

            return unchecked((uint)value.ToInt64());
        }

        private static void WriteWindowStyle(
            IntPtr handle,
            int index,
            string styleName,
            long style)
        {
            var nativeStyle = new IntPtr(unchecked((int)(uint)style));
            NativeMethods.SetLastError(0);
            var previous = IntPtr.Size == 8
                ? NativeMethods.SetWindowLongPtr64(handle, index, nativeStyle)
                : NativeMethods.SetWindowLong32(handle, index, nativeStyle);
            var error = Marshal.GetLastWin32Error();
            if (previous == IntPtr.Zero && error != 0)
            {
                throw new Win32Exception(
                    error,
                    $"SetWindowLongPtr({styleName}) failed; " +
                    $"LastWin32Error={error}.");
            }
        }

        private static void EnsureWindows()
        {
            if (!RuntimeInformation.IsOSPlatform(OSPlatform.Windows))
            {
                throw new PlatformNotSupportedException(
                    "The transparent overlay is available only on Windows.");
            }
        }

        private static void ThrowLastError(string apiName)
        {
            var error = Marshal.GetLastWin32Error();
            throw new Win32Exception(
                error,
                $"{apiName} failed; LastWin32Error={error}.");
        }

        private static class NativeMethods
        {
            [DllImport("user32.dll", EntryPoint = "GetWindowLongW", SetLastError = true)]
            internal static extern IntPtr GetWindowLong32(IntPtr handle, int index);

            [DllImport("user32.dll", EntryPoint = "GetWindowLongPtrW", SetLastError = true)]
            internal static extern IntPtr GetWindowLongPtr64(IntPtr handle, int index);

            [DllImport("user32.dll", EntryPoint = "SetWindowLongW", SetLastError = true)]
            internal static extern IntPtr SetWindowLong32(
                IntPtr handle,
                int index,
                IntPtr newValue);

            [DllImport("user32.dll", EntryPoint = "SetWindowLongPtrW", SetLastError = true)]
            internal static extern IntPtr SetWindowLongPtr64(
                IntPtr handle,
                int index,
                IntPtr newValue);

            [DllImport("user32.dll", SetLastError = true)]
            [return: MarshalAs(UnmanagedType.Bool)]
            internal static extern bool SetWindowPos(
                IntPtr handle,
                IntPtr insertAfter,
                int x,
                int y,
                int width,
                int height,
                uint flags);

            [DllImport("user32.dll", SetLastError = true)]
            [return: MarshalAs(UnmanagedType.Bool)]
            internal static extern bool GetWindowRect(
                IntPtr handle,
                out NativeRect rect);

            [DllImport("dwmapi.dll", SetLastError = true)]
            internal static extern int DwmExtendFrameIntoClientArea(
                IntPtr handle,
                ref Margins margins);

            [DllImport("kernel32.dll")]
            internal static extern void SetLastError(int errorCode);

            [StructLayout(LayoutKind.Sequential)]
            internal struct Margins
            {
                internal Margins(int value)
                {
                    Left = value;
                    Right = value;
                    Top = value;
                    Bottom = value;
                }

                internal int Left;
                internal int Right;
                internal int Top;
                internal int Bottom;
            }

            [StructLayout(LayoutKind.Sequential)]
            internal struct NativeRect
            {
                internal int Left;
                internal int Top;
                internal int Right;
                internal int Bottom;
            }
        }
    }
}
