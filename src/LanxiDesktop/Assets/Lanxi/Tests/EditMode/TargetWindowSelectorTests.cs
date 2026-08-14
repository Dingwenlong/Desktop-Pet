using System;
using Lanxi.Desktop.Geometry;
using Lanxi.Desktop.Windows;
using NUnit.Framework;

namespace Lanxi.Tests.EditMode
{
    public sealed class TargetWindowSelectorTests
    {
        private readonly TargetWindowSelector selector = new TargetWindowSelector();
        private readonly string[] allowedProcessNames = { "ChatGPT", "Codex" };

        [Test]
        public void ExcludesInvisibleAndMinimizedTargets()
        {
            var visible = Snapshot(3, "Codex", visible: true);
            var result = selector.Select(
                new[]
                {
                    Snapshot(1, "ChatGPT", visible: false),
                    Snapshot(2, "ChatGPT", minimized: true),
                    visible
                },
                allowedProcessNames,
                IntPtr.Zero);

            Assert.AreSame(visible, result);
        }

        [Test]
        public void ForegroundAllowedProcessWins()
        {
            var previous = Snapshot(1, "ChatGPT");
            var foreground = Snapshot(2, "Codex.exe", foreground: true);
            var result = selector.Select(
                new[] { previous, foreground },
                allowedProcessNames,
                previous.Handle);

            Assert.AreSame(foreground, result);
        }

        [Test]
        public void RetainsPreviousAllowedTargetWhenNoTargetIsForeground()
        {
            var first = Snapshot(1, "ChatGPT");
            var previous = Snapshot(2, "Codex");
            var result = selector.Select(
                new[] { first, previous },
                allowedProcessNames,
                previous.Handle);

            Assert.AreSame(previous, result);
        }

        [Test]
        public void IgnoresUnrelatedProcessNames()
        {
            var result = selector.Select(
                new[]
                {
                    Snapshot(1, "Notepad", foreground: true),
                    Snapshot(2, "Explorer")
                },
                allowedProcessNames,
                new IntPtr(1));

            Assert.IsNull(result);
        }

        [Test]
        public void NormalizesExeSuffixAndCaseWithoutInspectingWindowContent()
        {
            var allowed = Snapshot(1, "chatgpt.EXE");
            var result = selector.Select(
                new[] { allowed },
                new[] { "CHATGPT.exe" },
                IntPtr.Zero);

            Assert.AreSame(allowed, result);
        }

        private static WindowSnapshot Snapshot(
            int handle,
            string processName,
            bool visible = true,
            bool minimized = false,
            bool foreground = false)
        {
            return new WindowSnapshot(
                new IntPtr(handle),
                1000 + handle,
                processName,
                new DesktopRect(handle * 10, handle * 10, 800, 600),
                visible,
                minimized,
                foreground,
                96);
        }
    }
}
