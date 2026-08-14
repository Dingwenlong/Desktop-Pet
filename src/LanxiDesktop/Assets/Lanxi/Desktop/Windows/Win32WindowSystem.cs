using System;
using System.Collections.Generic;
using System.ComponentModel;
using System.Diagnostics;
using System.Runtime.InteropServices;
using Lanxi.Desktop.Geometry;

namespace Lanxi.Desktop.Windows
{
    public sealed class Win32WindowSystem : IWindowSystem
    {
        private const uint DefaultDpi = 96;

        public IReadOnlyList<WindowSnapshot> GetWindows()
        {
            if (!RuntimeInformation.IsOSPlatform(OSPlatform.Windows))
            {
                throw new PlatformNotSupportedException(
                    "Win32 window enumeration is available only on Windows.");
            }

            var windows = new List<WindowSnapshot>();
            var foregroundWindow = NativeMethods.GetForegroundWindow();
            NativeMethods.EnumWindows(
                (handle, _) =>
                {
                    TryAddWindow(windows, handle, foregroundWindow);
                    return true;
                },
                IntPtr.Zero);

            return windows.AsReadOnly();
        }

        private static void TryAddWindow(
            ICollection<WindowSnapshot> windows,
            IntPtr handle,
            IntPtr foregroundWindow)
        {
            NativeMethods.GetWindowThreadProcessId(handle, out var processIdValue);
            if (processIdValue == 0 || processIdValue > int.MaxValue)
            {
                return;
            }

            if (!NativeMethods.GetWindowRect(handle, out var rect) ||
                rect.Right < rect.Left ||
                rect.Bottom < rect.Top)
            {
                return;
            }

            string processName;
            try
            {
                using (var process = Process.GetProcessById((int)processIdValue))
                {
                    processName = process.ProcessName;
                }
            }
            catch (ArgumentException)
            {
                return;
            }
            catch (InvalidOperationException)
            {
                return;
            }
            catch (Win32Exception)
            {
                return;
            }
            catch (NotSupportedException)
            {
                return;
            }

            windows.Add(new WindowSnapshot(
                handle,
                (int)processIdValue,
                processName,
                new DesktopRect(
                    rect.Left,
                    rect.Top,
                    checked(rect.Right - rect.Left),
                    checked(rect.Bottom - rect.Top)),
                NativeMethods.IsWindowVisible(handle),
                NativeMethods.IsIconic(handle),
                handle == foregroundWindow,
                GetDpiOrDefault(handle)));
        }

        private static uint GetDpiOrDefault(IntPtr handle)
        {
            try
            {
                var dpi = NativeMethods.GetDpiForWindow(handle);
                return dpi == 0 ? DefaultDpi : dpi;
            }
            catch (EntryPointNotFoundException)
            {
                return DefaultDpi;
            }
        }

        private static class NativeMethods
        {
            internal delegate bool EnumWindowsCallback(IntPtr handle, IntPtr parameter);

            [DllImport("user32.dll")]
            [return: MarshalAs(UnmanagedType.Bool)]
            internal static extern bool EnumWindows(
                EnumWindowsCallback callback,
                IntPtr parameter);

            [DllImport("user32.dll")]
            [return: MarshalAs(UnmanagedType.Bool)]
            internal static extern bool IsWindowVisible(IntPtr handle);

            [DllImport("user32.dll")]
            [return: MarshalAs(UnmanagedType.Bool)]
            internal static extern bool IsIconic(IntPtr handle);

            [DllImport("user32.dll", SetLastError = true)]
            [return: MarshalAs(UnmanagedType.Bool)]
            internal static extern bool GetWindowRect(IntPtr handle, out NativeRect rect);

            [DllImport("user32.dll")]
            internal static extern IntPtr GetForegroundWindow();

            [DllImport("user32.dll")]
            internal static extern uint GetWindowThreadProcessId(
                IntPtr handle,
                out uint processId);

            [DllImport("user32.dll")]
            internal static extern uint GetDpiForWindow(IntPtr handle);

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
