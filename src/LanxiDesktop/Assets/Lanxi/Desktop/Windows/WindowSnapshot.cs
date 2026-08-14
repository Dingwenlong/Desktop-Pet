using System;
using Lanxi.Desktop.Geometry;

namespace Lanxi.Desktop.Windows
{
    public sealed class WindowSnapshot
    {
        public WindowSnapshot(
            IntPtr handle,
            int processId,
            string processName,
            DesktopRect bounds,
            bool isVisible,
            bool isMinimized,
            bool isForeground,
            uint dpi)
        {
            if (string.IsNullOrWhiteSpace(processName))
            {
                throw new ArgumentException(
                    "A process name is required.",
                    nameof(processName));
            }

            Handle = handle;
            ProcessId = processId;
            ProcessName = processName;
            Bounds = bounds;
            IsVisible = isVisible;
            IsMinimized = isMinimized;
            IsForeground = isForeground;
            Dpi = dpi;
        }

        public IntPtr Handle { get; }

        public int ProcessId { get; }

        public string ProcessName { get; }

        public DesktopRect Bounds { get; }

        public bool IsVisible { get; }

        public bool IsMinimized { get; }

        public bool IsForeground { get; }

        public uint Dpi { get; }
    }
}
