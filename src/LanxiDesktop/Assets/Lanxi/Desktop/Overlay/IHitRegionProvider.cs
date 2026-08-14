using Lanxi.Desktop.Geometry;

namespace Lanxi.Desktop.Overlay
{
    public interface IHitRegionProvider
    {
        bool Contains(DesktopPoint screenPoint);
    }
}
