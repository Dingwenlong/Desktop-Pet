using Lanxi.Desktop.Geometry;
using Lanxi.Desktop.Overlay;
using NUnit.Framework;

namespace Lanxi.Tests.EditMode
{
    public sealed class WindowMovePolicyTests
    {
        [Test]
        public void StationaryPositionDoesNotRequireNativeMove()
        {
            var position = new DesktopPoint(120, 240);

            Assert.That(
                WindowMovePolicy.ShouldMove(position, position),
                Is.False);
        }

        [Test]
        public void ChangedPositionRequiresNativeMove()
        {
            Assert.That(
                WindowMovePolicy.ShouldMove(
                    new DesktopPoint(120, 240),
                    new DesktopPoint(121, 240)),
                Is.True);
        }
    }
}
