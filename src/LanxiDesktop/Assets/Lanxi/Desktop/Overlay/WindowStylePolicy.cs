using System;

namespace Lanxi.Desktop.Overlay
{
    public static class WindowStylePolicy
    {
        public const long WsExTopmost = 0x00000008L;
        public const long WsExTransparent = 0x00000020L;
        public const long WsExToolWindow = 0x00000080L;
        public const long WsExLayered = 0x00080000L;

        private const long ManagedStyleMask =
            WsExTopmost |
            WsExTransparent |
            WsExToolWindow |
            WsExLayered;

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
