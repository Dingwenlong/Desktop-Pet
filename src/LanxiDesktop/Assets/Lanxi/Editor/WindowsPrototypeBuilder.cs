using System;
using System.IO;
using UnityEditor;
using UnityEditor.Build.Reporting;
using UnityEngine;

namespace Lanxi.Editor
{
    public static class WindowsPrototypeBuilder
    {
        public static BuildTarget Target => BuildTarget.StandaloneWindows64;

        public static BuildOptions Options => BuildOptions.CleanBuildCache;

        public static string[] ScenePaths =>
            new[] { PrototypeSceneBuilder.ScenePath };

        [MenuItem("Lanxi/Build Phase 1 Windows Prototype")]
        public static void Build()
        {
            LanxiProjectSetup.Apply();
            if (AssetDatabase.LoadAssetAtPath<SceneAsset>(
                    PrototypeSceneBuilder.ScenePath) == null)
            {
                throw new InvalidOperationException(
                    $"Prototype scene is missing: {PrototypeSceneBuilder.ScenePath}");
            }

            var outputPath = ResolveOutputPath();
            var outputDirectory = Path.GetDirectoryName(outputPath);
            if (string.IsNullOrEmpty(outputDirectory))
            {
                throw new InvalidOperationException(
                    "Could not resolve the Phase 1 output directory.");
            }

            Directory.CreateDirectory(outputDirectory);
            var report = BuildPipeline.BuildPlayer(new BuildPlayerOptions
            {
                scenes = ScenePaths,
                locationPathName = outputPath,
                target = Target,
                options = Options
            });

            if (report.summary.result != BuildResult.Succeeded)
            {
                throw new InvalidOperationException(
                    $"Phase 1 build failed: {report.summary.result}; " +
                    $"errors={report.summary.totalErrors}.");
            }

            Debug.Log($"Phase 1 Windows build succeeded: {outputPath}");
        }

        public static string ResolveOutputPath()
        {
            var projectRoot = Directory.GetParent(Application.dataPath)?.FullName;
            var sourceRoot = projectRoot == null
                ? null
                : Directory.GetParent(projectRoot)?.FullName;
            var repositoryRoot = sourceRoot == null
                ? null
                : Directory.GetParent(sourceRoot)?.FullName;
            if (repositoryRoot == null)
            {
                throw new InvalidOperationException(
                    "Could not resolve repository root from Application.dataPath.");
            }

            return Path.GetFullPath(Path.Combine(
                repositoryRoot,
                "artifacts",
                "phase-1",
                "LanxiPrototype.exe"));
        }
    }
}
