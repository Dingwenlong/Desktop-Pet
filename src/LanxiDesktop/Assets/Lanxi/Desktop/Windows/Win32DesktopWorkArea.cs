using System;
using System.ComponentModel;
using System.Runtime.InteropServices;
using Lanxi.Desktop.Geometry;

namespace Lanxi.Desktop.Windows
{
    public static class Win32DesktopWorkArea
    {
        private const uint MonitorDefaultToNearest = 2;

        public static DesktopRect GetFor(DesktopRect bounds)
        {
            var nativeBounds = new NativeRect
            {
                Left = bounds.Left,
                Top = bounds.Top,
                Right = bounds.Right,
                Bottom = bounds.Bottom
            };
            var monitor = MonitorFromRect(ref nativeBounds, MonitorDefaultToNearest);
            if (monitor == IntPtr.Zero)
            {
                throw new Win32Exception(Marshal.GetLastWin32Error());
            }

            var info = new MonitorInfo
            {
                Size = Marshal.SizeOf<MonitorInfo>()
            };
            if (!GetMonitorInfo(monitor, ref info))
            {
                throw new Win32Exception(Marshal.GetLastWin32Error());
            }

            return new DesktopRect(
                info.Work.Left,
                info.Work.Top,
                info.Work.Right - info.Work.Left,
                info.Work.Bottom - info.Work.Top);
        }

        [DllImport("user32.dll", SetLastError = true)]
        private static extern IntPtr MonitorFromRect(
            ref NativeRect rect,
            uint flags);

        [DllImport("user32.dll", CharSet = CharSet.Auto, SetLastError = true)]
        [return: MarshalAs(UnmanagedType.Bool)]
        private static extern bool GetMonitorInfo(
            IntPtr monitor,
            ref MonitorInfo info);

        [StructLayout(LayoutKind.Sequential)]
        private struct NativeRect
        {
            internal int Left;
            internal int Top;
            internal int Right;
            internal int Bottom;
        }

        [StructLayout(LayoutKind.Sequential, CharSet = CharSet.Auto)]
        private struct MonitorInfo
        {
            internal int Size;
            internal NativeRect Monitor;
            internal NativeRect Work;
            internal uint Flags;
        }
    }
}
