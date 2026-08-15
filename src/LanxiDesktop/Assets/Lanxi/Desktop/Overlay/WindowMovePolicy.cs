using Lanxi.Desktop.Geometry;

namespace Lanxi.Desktop.Overlay
{
    public static class WindowMovePolicy
    {
        public static bool ShouldMove(
            DesktopPoint current,
            DesktopPoint next)
        {
            return current != next;
        }
    }
}
