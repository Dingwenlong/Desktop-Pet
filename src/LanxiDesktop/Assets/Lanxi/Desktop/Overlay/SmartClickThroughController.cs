using System;
using System.ComponentModel;
using System.Runtime.InteropServices;
using Lanxi.Desktop.Geometry;

namespace Lanxi.Desktop.Overlay
{
    public sealed class SmartClickThroughController
    {
        private readonly Win32OverlayWindow overlayWindow;
        private readonly IHitRegionProvider hitRegionProvider;
        private bool? lastTransparent;

        public SmartClickThroughController(
            Win32OverlayWindow overlayWindow,
            IHitRegionProvider hitRegionProvider)
        {
            this.overlayWindow = overlayWindow ??
                throw new ArgumentNullException(nameof(overlayWindow));
            this.hitRegionProvider = hitRegionProvider ??
                throw new ArgumentNullException(nameof(hitRegionProvider));
        }

        public void Poll(OverlayInteractionMode mode)
        {
            var pointerInside = mode == OverlayInteractionMode.Smart &&
                                hitRegionProvider.Contains(GetCursorPosition());
            var desiredTransparent = WindowStylePolicy.ShouldUseTransparent(
                mode,
                pointerInside);

            if (lastTransparent == desiredTransparent)
            {
                return;
            }

            overlayWindow.Apply(mode, pointerInside);
            lastTransparent = desiredTransparent;
        }

        private static DesktopPoint GetCursorPosition()
        {
            if (!NativeMethods.GetCursorPos(out var point))
            {
                var error = Marshal.GetLastWin32Error();
                throw new Win32Exception(
                    error,
                    $"GetCursorPos failed; LastWin32Error={error}.");
            }

            return new DesktopPoint(point.X, point.Y);
        }

        private static class NativeMethods
        {
            [DllImport("user32.dll", SetLastError = true)]
            [return: MarshalAs(UnmanagedType.Bool)]
            internal static extern bool GetCursorPos(out NativePoint point);

            [StructLayout(LayoutKind.Sequential)]
            internal struct NativePoint
            {
                internal int X;
                internal int Y;
            }
        }
    }
}
