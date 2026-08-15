using System;
using Lanxi.Prototype;
using NUnit.Framework;

namespace Lanxi.Tests.EditMode
{
    public sealed class PrototypePerformanceAccumulatorTests
    {
        [Test]
        public void ConfigurationLogUsesInvariantEffectiveValues()
        {
            var configuration = new PrototypePerformanceConfiguration(
                "Ultra",
                0,
                60,
                59.94d);

            Assert.That(
                PrototypePerformanceLogFormatter.FormatConfiguration(configuration),
                Is.EqualTo(
                    "LANXI_CONFIG quality=Ultra vsync=0 targetFps=60 " +
                    "refreshHz=59.940"));
        }

        [Test]
        public void CompletesOneSecondWindowWithoutLosingFrames()
        {
            var accumulator = new PrototypePerformanceAccumulator();
            for (var index = 0; index < 30; index++)
            {
                accumulator.AddFrame(1f / 30f);
            }

            Assert.That(
                accumulator.TryCompleteWindow(1f, out var window),
                Is.True);
            Assert.That(window.FrameCount, Is.EqualTo(30));
            Assert.That(window.AverageFps, Is.EqualTo(30f).Within(0.01f));
            Assert.That(
                window.MaximumFrameMilliseconds,
                Is.EqualTo(1000f / 30f).Within(0.01f));
        }

        [Test]
        public void DoesNotCompleteBeforeOneSecondBoundary()
        {
            var accumulator = new PrototypePerformanceAccumulator();
            for (var index = 0; index < 29; index++)
            {
                accumulator.AddFrame(1f / 30f);
            }

            Assert.That(
                accumulator.TryCompleteWindow(0.999f, out _),
                Is.False);
        }

        [Test]
        public void ResetsAfterEachCompletedWindow()
        {
            var accumulator = new PrototypePerformanceAccumulator();
            AddFrames(accumulator, 30, 1f / 30f);
            Assert.That(accumulator.TryCompleteWindow(1f, out _), Is.True);

            AddFrames(accumulator, 15, 1f / 30f);
            Assert.That(
                accumulator.TryCompleteWindow(1.5f, out _),
                Is.False);
            AddFrames(accumulator, 15, 1f / 30f);
            Assert.That(
                accumulator.TryCompleteWindow(2f, out var second),
                Is.True);
            Assert.That(second.FrameCount, Is.EqualTo(30));
        }

        [Test]
        public void TracksMaximumFrameDurationWithinWindow()
        {
            var accumulator = new PrototypePerformanceAccumulator();
            AddFrames(accumulator, 29, 1f / 30f);
            accumulator.AddFrame(0.05f);

            Assert.That(accumulator.TryCompleteWindow(1f, out var window), Is.True);
            Assert.That(window.MaximumFrameMilliseconds, Is.EqualTo(50f));
        }

        [TestCase(0f)]
        [TestCase(-0.01f)]
        [TestCase(float.NaN)]
        [TestCase(float.PositiveInfinity)]
        public void AddFrameRejectsInvalidDeltaTime(float deltaTime)
        {
            var accumulator = new PrototypePerformanceAccumulator();

            Assert.Throws<ArgumentOutOfRangeException>(() =>
                accumulator.AddFrame(deltaTime));
        }

        private static void AddFrames(
            PrototypePerformanceAccumulator accumulator,
            int count,
            float deltaTime)
        {
            for (var index = 0; index < count; index++)
            {
                accumulator.AddFrame(deltaTime);
            }
        }
    }
}
