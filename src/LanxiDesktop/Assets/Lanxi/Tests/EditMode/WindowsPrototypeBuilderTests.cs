using System;
using System.IO;
using Lanxi.Editor;
using NUnit.Framework;
using UnityEditor;

namespace Lanxi.Tests.EditMode
{
    public sealed class WindowsPrototypeBuilderTests
    {
        [Test]
        public void BuildContractIsBoundedToPhase1WindowsArtifact()
        {
            Assert.That(
                WindowsPrototypeBuilder.Target,
                Is.EqualTo(BuildTarget.StandaloneWindows64));
            Assert.That(
                WindowsPrototypeBuilder.Options,
                Is.EqualTo(BuildOptions.CleanBuildCache));
            Assert.That(
                WindowsPrototypeBuilder.ScenePaths,
                Is.EqualTo(new[] { PrototypeSceneBuilder.ScenePath }));

            var outputPath = WindowsPrototypeBuilder.ResolveOutputPath();
            var normalized = outputPath.Replace('\\', '/');
            StringAssert.EndsWith(
                "/artifacts/phase-1/LanxiPrototype.exe",
                normalized);

            var projectRoot = Directory.GetParent(UnityEngine.Application.dataPath)
                ?.FullName;
            Assert.That(projectRoot, Is.Not.Null);
            var forbiddenRoots = new[]
            {
                Path.Combine(projectRoot, "Assets"),
                Path.Combine(projectRoot, "Packages"),
                Path.Combine(projectRoot, "ProjectSettings")
            };

            foreach (var forbiddenRoot in forbiddenRoots)
            {
                Assert.That(
                    outputPath.StartsWith(
                        forbiddenRoot + Path.DirectorySeparatorChar,
                        StringComparison.OrdinalIgnoreCase),
                    Is.False);
            }
        }
    }
}
