using Lanxi.Desktop.Geometry;
using Lanxi.Desktop.Placement;
using NUnit.Framework;

namespace Lanxi.Tests.EditMode
{
    public sealed class DockPlacementSolverTests
    {
        private readonly DockPlacementSolver solver = new DockPlacementSolver();

        [Test]
        public void PrefersRightBottomWhenPetFits()
        {
            var result = solver.Solve(
                new DesktopRect(100, 100, 800, 600),
                new DesktopRect(0, 0, 240, 320),
                new DesktopRect(0, 0, 1920, 1040),
                12,
                new[] { DockAnchor.RightBottom, DockAnchor.LeftBottom });

            Assert.AreEqual(DockAnchor.RightBottom, result.Anchor);
            Assert.AreEqual(new DesktopPoint(912, 380), result.TopLeft);
            Assert.IsTrue(result.FullyVisible);
        }

        [Test]
        public void FallsBackLeftWhenRightWouldLeaveWorkArea()
        {
            var result = solver.Solve(
                new DesktopRect(1000, 100, 800, 600),
                new DesktopRect(0, 0, 240, 320),
                new DesktopRect(0, 0, 1920, 1040),
                12,
                new[] { DockAnchor.RightBottom, DockAnchor.LeftBottom });

            Assert.AreEqual(DockAnchor.LeftBottom, result.Anchor);
            Assert.AreEqual(new DesktopPoint(748, 380), result.TopLeft);
            Assert.IsTrue(result.FullyVisible);
        }

        [TestCase(DockAnchor.Top, 650, 310)]
        [TestCase(DockAnchor.Bottom, 650, 710)]
        public void CentersTopAndBottomAnchors(
            DockAnchor anchor,
            int expectedX,
            int expectedY)
        {
            var result = solver.Solve(
                new DesktopRect(500, 400, 400, 300),
                new DesktopRect(0, 0, 100, 80),
                new DesktopRect(0, 0, 1920, 1080),
                10,
                new[] { anchor });

            Assert.AreEqual(anchor, result.Anchor);
            Assert.AreEqual(new DesktopPoint(expectedX, expectedY), result.TopLeft);
            Assert.IsTrue(result.FullyVisible);
        }

        [Test]
        public void FreeAnchorPreservesCurrentPetPositionWhenItFits()
        {
            var result = solver.Solve(
                new DesktopRect(500, 400, 400, 300),
                new DesktopRect(75, 90, 100, 80),
                new DesktopRect(0, 0, 1920, 1080),
                10,
                new[] { DockAnchor.Free });

            Assert.AreEqual(DockAnchor.Free, result.Anchor);
            Assert.AreEqual(new DesktopPoint(75, 90), result.TopLeft);
            Assert.IsTrue(result.FullyVisible);
        }

        [Test]
        public void ClampsFirstCandidateAndMarksItNotFullyVisibleWhenNoneFit()
        {
            var result = solver.Solve(
                new DesktopRect(250, 50, 40, 50),
                new DesktopRect(0, 0, 120, 100),
                new DesktopRect(0, 0, 300, 200),
                12,
                new[] { DockAnchor.RightBottom });

            Assert.AreEqual(DockAnchor.RightBottom, result.Anchor);
            Assert.AreEqual(new DesktopPoint(180, 0), result.TopLeft);
            Assert.IsFalse(result.FullyVisible);
        }
    }
}
