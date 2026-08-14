using Lanxi.Desktop.Overlay;
using NUnit.Framework;

namespace Lanxi.Tests.EditMode
{
    public sealed class WindowStylePolicyTests
    {
        [TestCase(OverlayInteractionMode.Passthrough)]
        [TestCase(OverlayInteractionMode.Smart)]
        [TestCase(OverlayInteractionMode.Interactive)]
        public void AlwaysAppliesLayeredToolWindowAndTopmost(
            OverlayInteractionMode mode)
        {
            var style = WindowStylePolicy.GetExtendedStyle(0, mode, false);

            Assert.IsTrue((style & WindowStylePolicy.WsExLayered) != 0);
            Assert.IsTrue((style & WindowStylePolicy.WsExToolWindow) != 0);
            Assert.IsTrue((style & WindowStylePolicy.WsExTopmost) != 0);
        }

        [Test]
        public void PassthroughAlwaysUsesTransparentStyle()
        {
            var outside = WindowStylePolicy.GetExtendedStyle(
                0,
                OverlayInteractionMode.Passthrough,
                false);
            var inside = WindowStylePolicy.GetExtendedStyle(
                0,
                OverlayInteractionMode.Passthrough,
                true);

            Assert.IsTrue((outside & WindowStylePolicy.WsExTransparent) != 0);
            Assert.IsTrue((inside & WindowStylePolicy.WsExTransparent) != 0);
        }

        [Test]
        public void SmartUsesTransparentStyleOnlyOutsideHitRegion()
        {
            var outside = WindowStylePolicy.GetExtendedStyle(
                0,
                OverlayInteractionMode.Smart,
                false);
            var inside = WindowStylePolicy.GetExtendedStyle(
                0,
                OverlayInteractionMode.Smart,
                true);

            Assert.IsTrue((outside & WindowStylePolicy.WsExTransparent) != 0);
            Assert.IsFalse((inside & WindowStylePolicy.WsExTransparent) != 0);
        }

        [Test]
        public void InteractiveRemovesTransparentStyle()
        {
            var style = WindowStylePolicy.GetExtendedStyle(
                WindowStylePolicy.WsExTransparent,
                OverlayInteractionMode.Interactive,
                false);

            Assert.IsFalse((style & WindowStylePolicy.WsExTransparent) != 0);
        }

        [Test]
        public void PreservesBitsOutsideManagedPolicy()
        {
            const long unmanagedStyle = 0x00000100;
            var style = WindowStylePolicy.GetExtendedStyle(
                unmanagedStyle | WindowStylePolicy.WsExTransparent,
                OverlayInteractionMode.Interactive,
                false);

            Assert.IsTrue((style & unmanagedStyle) != 0);
            Assert.IsFalse((style & WindowStylePolicy.WsExTransparent) != 0);
        }
    }
}
