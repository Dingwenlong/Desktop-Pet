using System;
using System.Collections.Generic;

namespace Lanxi.Desktop.Windows
{
    public sealed class TargetWindowSelector
    {
        public WindowSnapshot Select(
            IReadOnlyList<WindowSnapshot> windows,
            IReadOnlyCollection<string> allowedProcessNames,
            IntPtr previousHandle)
        {
            if (windows == null)
            {
                throw new ArgumentNullException(nameof(windows));
            }

            if (allowedProcessNames == null)
            {
                throw new ArgumentNullException(nameof(allowedProcessNames));
            }

            var allowed = new HashSet<string>(StringComparer.OrdinalIgnoreCase);
            foreach (var processName in allowedProcessNames)
            {
                var normalized = NormalizeProcessName(processName);
                if (normalized.Length > 0)
                {
                    allowed.Add(normalized);
                }
            }

            WindowSnapshot firstEligible = null;
            WindowSnapshot previous = null;
            WindowSnapshot foreground = null;

            for (var index = 0; index < windows.Count; index++)
            {
                var window = windows[index];
                if (window == null ||
                    !window.IsVisible ||
                    window.IsMinimized ||
                    !allowed.Contains(NormalizeProcessName(window.ProcessName)))
                {
                    continue;
                }

                if (firstEligible == null)
                {
                    firstEligible = window;
                }

                if (window.Handle == previousHandle)
                {
                    previous = window;
                }

                if (foreground == null && window.IsForeground)
                {
                    foreground = window;
                }
            }

            return foreground ?? previous ?? firstEligible;
        }

        public static string NormalizeProcessName(string processName)
        {
            if (string.IsNullOrWhiteSpace(processName))
            {
                return string.Empty;
            }

            var normalized = processName.Trim();
            return normalized.EndsWith(".exe", StringComparison.OrdinalIgnoreCase)
                ? normalized.Substring(0, normalized.Length - 4)
                : normalized;
        }
    }
}
