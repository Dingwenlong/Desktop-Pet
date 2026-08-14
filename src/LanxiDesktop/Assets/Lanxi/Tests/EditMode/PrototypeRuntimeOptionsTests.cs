using System;
using System.Collections.Generic;
using Lanxi.Desktop.Overlay;
using Lanxi.Prototype;
using NUnit.Framework;

namespace Lanxi.Tests.EditMode
{
    public sealed class PrototypeRuntimeOptionsTests
    {
        [Test]
        public void ParseUsesPrivateProductionDefaults()
        {
            var options = PrototypeRuntimeOptions.Parse(
                new[] { "LanxiPrototype.exe" });

            Assert.That(
                options.TargetProcessNames,
                Is.EqualTo(new[] { "ChatGPT", "Codex" }));
            Assert.That(
                options.InteractionMode,
                Is.EqualTo(OverlayInteractionMode.Smart));
            Assert.That(options.EnableMetrics, Is.False);
        }

        [Test]
        public void ParseAcceptsSafeTargetFullClickThroughAndMetrics()
        {
            var options = PrototypeRuntimeOptions.Parse(new[]
            {
                "LanxiPrototype.exe",
                "--lanxi-target-process=LanxiPhase1Target",
                "--lanxi-mode=FullClickThrough",
                "--lanxi-metrics"
            });

            Assert.That(
                options.TargetProcessNames,
                Is.EqualTo(new[] { "LanxiPhase1Target" }));
            Assert.That(
                options.InteractionMode,
                Is.EqualTo(OverlayInteractionMode.Passthrough));
            Assert.That(options.EnableMetrics, Is.True);
        }

        [TestCase("interactive", OverlayInteractionMode.Interactive)]
        [TestCase("SMART", OverlayInteractionMode.Smart)]
        public void ParseTreatsModeNamesAsCaseInsensitive(
            string value,
            OverlayInteractionMode expected)
        {
            var options = PrototypeRuntimeOptions.Parse(new[]
            {
                "LanxiPrototype.exe",
                $"--lanxi-mode={value}"
            });

            Assert.That(options.InteractionMode, Is.EqualTo(expected));
        }

        [Test]
        public void ParseIgnoresUnityArgumentsOutsideLanxiNamespace()
        {
            var options = PrototypeRuntimeOptions.Parse(new[]
            {
                "LanxiPrototype.exe",
                "-force-d3d11",
                "-logFile",
                "player.log"
            });

            Assert.That(
                options.TargetProcessNames,
                Is.EqualTo(new[] { "ChatGPT", "Codex" }));
        }

        [Test]
        public void ParsePreservesExistingCameraCaptureOption()
        {
            const string path =
                @"D:\Devs\Live2D\.local\evidence\phase-1-first-frame.png";
            var options = PrototypeRuntimeOptions.Parse(new[]
            {
                "LanxiPrototype.exe",
                $"--lanxi-capture-frame={path}"
            });

            Assert.That(options.CaptureFramePath, Is.EqualTo(path));
        }

        [TestCase("--lanxi-target-process=")]
        [TestCase("--lanxi-target-process=bad name")]
        [TestCase("--lanxi-target-process=ChatGPT,Codex")]
        [TestCase("--lanxi-mode=Unknown")]
        [TestCase("--lanxi-capture-frame=")]
        [TestCase("--lanxi-unknown=value")]
        public void ParseRejectsInvalidLanxiArguments(string argument)
        {
            Assert.Throws<ArgumentException>(() =>
                PrototypeRuntimeOptions.Parse(new[]
                {
                    "LanxiPrototype.exe",
                    argument
                }));
        }

        [TestCase(
            "--lanxi-target-process=First",
            "--lanxi-target-process=Second")]
        [TestCase("--lanxi-mode=Smart", "--lanxi-mode=Interactive")]
        [TestCase("--lanxi-metrics", "--lanxi-metrics")]
        [TestCase(
            "--lanxi-capture-frame=first.png",
            "--lanxi-capture-frame=second.png")]
        public void ParseRejectsDuplicateLanxiOptions(
            string first,
            string second)
        {
            Assert.Throws<ArgumentException>(() =>
                PrototypeRuntimeOptions.Parse(new[]
                {
                    "LanxiPrototype.exe",
                    first,
                    second
                }));
        }

        [Test]
        public void TargetProcessNamesCannotBeMutatedByConsumers()
        {
            var options = PrototypeRuntimeOptions.Parse(
                new[] { "LanxiPrototype.exe" });
            var list = options.TargetProcessNames as IList<string>;

            Assert.That(list, Is.Not.Null);
            Assert.Throws<NotSupportedException>(() => list.Add("Unsafe"));
        }
    }
}
