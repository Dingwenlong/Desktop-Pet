using System;

namespace Lanxi.Desktop.Overlay
{
    public static class WindowStylePolicy
    {
        public const long WsMaximizeBox = 0x00010000L;
        public const long WsMinimizeBox = 0x00020000L;
        public const long WsThickFrame = 0x00040000L;
        public const long WsSystemMenu = 0x00080000L;
        public const long WsCaption = 0x00C00000L;
        public const long WsVisible = 0x10000000L;
        public const long WsPopup = 0x80000000L;
        public const long WsExTopmost = 0x00000008L;
        public const long WsExTransparent = 0x00000020L;
        public const long WsExToolWindow = 0x00000080L;
        public const long WsExLayered = 0x00080000L;

        private const long ManagedStyleMask =
            WsExTopmost |
            WsExTransparent |
            WsExToolWindow |
            WsExLayered;

        private const long DesktopChromeMask =
            WsCaption |
            WsThickFrame |
            WsSystemMenu |
            WsMinimizeBox |
            WsMaximizeBox;

        public static long GetFramelessStyle(long baseStyle)
        {
            return (baseStyle & ~DesktopChromeMask) | WsPopup;
        }

        public static long GetExtendedStyle(
            long baseStyle,
            OverlayInteractionMode mode,
            bool pointerInsideHitRegion)
        {
            var style = (baseStyle & ~ManagedStyleMask) |
                        WsExTopmost |
                        WsExToolWindow |
                        WsExLayered;

            return ShouldUseTransparent(mode, pointerInsideHitRegion)
                ? style | WsExTransparent
                : style;
        }

        public static bool ShouldUseTransparent(
            OverlayInteractionMode mode,
            bool pointerInsideHitRegion)
        {
            switch (mode)
            {
                case OverlayInteractionMode.Passthrough:
                    return true;
                case OverlayInteractionMode.Smart:
                    return !pointerInsideHitRegion;
                case OverlayInteractionMode.Interactive:
                    return false;
                default:
                    throw new ArgumentOutOfRangeException(nameof(mode), mode, null);
            }
        }
    }
}
