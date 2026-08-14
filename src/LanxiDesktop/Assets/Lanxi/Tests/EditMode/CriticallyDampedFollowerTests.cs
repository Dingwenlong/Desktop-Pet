using Lanxi.Desktop.Geometry;
using Lanxi.Desktop.Habitat;
using NUnit.Framework;

namespace Lanxi.Tests.EditMode
{
    public sealed class CriticallyDampedFollowerTests
    {
        [Test]
        public void DefaultDampingApproachesMonotonicallyWithoutOvershoot()
        {
            var follower = new CriticallyDampedFollower(
                new DesktopRect(0, 0, 1920, 1080));
            var current = new DesktopPoint(0, 0);
            var target = new DesktopPoint(1000, 0);

            for (var frame = 0; frame < 120; frame++)
            {
                var next = follower.Step(current, target, 0.016f);
                Assert.That(next.X, Is.GreaterThanOrEqualTo(current.X));
                Assert.That(next.X, Is.LessThanOrEqualTo(target.X));
                Assert.That(next.Y, Is.EqualTo(0));
                current = next;
            }

            Assert.That(current.X, Is.GreaterThan(900));
        }

        [Test]
        public void HalfSecondFrameStallIsClampedAndRemainsFinite()
        {
            var follower = new CriticallyDampedFollower(
                new DesktopRect(0, 0, 1920, 1080));

            var result = follower.Step(
                new DesktopPoint(0, 0),
                new DesktopPoint(1000, 500),
                0.5f);

            Assert.That(result.X, Is.InRange(0, 1000));
            Assert.That(result.Y, Is.InRange(0, 500));
        }

        [Test]
        public void DisplayRecoverySnapsBeyondOneWorkAreaDiagonal()
        {
            var follower = new CriticallyDampedFollower(
                new DesktopRect(0, 0, 100, 100));
            var target = new DesktopPoint(200, 200);

            var result = follower.Step(new DesktopPoint(0, 0), target, 0.016f);

            Assert.That(result, Is.EqualTo(target));
            Assert.That(follower.Step(result, target, 0.016f), Is.EqualTo(target));
        }
    }
}
