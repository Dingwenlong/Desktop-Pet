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

        [Test]
        public void FramelessStyleRemovesDesktopChromeAndPreservesOtherBits()
        {
            const long unmanagedStyle = 0x02000000L;
            var baseStyle = WindowStylePolicy.WsVisible |
                            WindowStylePolicy.WsCaption |
                            WindowStylePolicy.WsThickFrame |
                            WindowStylePolicy.WsSystemMenu |
                            WindowStylePolicy.WsMinimizeBox |
                            WindowStylePolicy.WsMaximizeBox |
                            unmanagedStyle;

            var style = WindowStylePolicy.GetFramelessStyle(baseStyle);

            Assert.IsTrue((style & WindowStylePolicy.WsPopup) != 0);
            Assert.IsTrue((style & WindowStylePolicy.WsVisible) != 0);
            Assert.IsTrue((style & unmanagedStyle) != 0);
            Assert.IsFalse((style & WindowStylePolicy.WsCaption) != 0);
            Assert.IsFalse((style & WindowStylePolicy.WsThickFrame) != 0);
            Assert.IsFalse((style & WindowStylePolicy.WsSystemMenu) != 0);
            Assert.IsFalse((style & WindowStylePolicy.WsMinimizeBox) != 0);
            Assert.IsFalse((style & WindowStylePolicy.WsMaximizeBox) != 0);
        }
    }
}
