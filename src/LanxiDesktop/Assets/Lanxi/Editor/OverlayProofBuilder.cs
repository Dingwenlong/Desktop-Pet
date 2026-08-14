using System;
using System.IO;
using Lanxi.Desktop.Overlay;
using Lanxi.Prototype;
using UnityEditor;
using UnityEditor.Build.Reporting;
using UnityEditor.SceneManagement;
using UnityEngine;
using UnityEngine.SceneManagement;

namespace Lanxi.Editor
{
    public static class OverlayProofBuilder
    {
        public const string ScenePath =
            "Assets/Lanxi/Prototype/Scenes/OverlayProof.unity";

        [MenuItem("Lanxi/Build Overlay Proof")]
        public static void Build()
        {
            LanxiProjectSetup.Apply();
            CreateScene();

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
                    "Could not resolve the repository root from Application.dataPath.");
            }

            var outputDirectory = Path.Combine(
                repositoryRoot,
                "artifacts",
                "overlay-proof");
            Directory.CreateDirectory(outputDirectory);
            var outputPath = Path.Combine(
                outputDirectory,
                "LanxiOverlayProof.exe");
            var report = BuildPipeline.BuildPlayer(new BuildPlayerOptions
            {
                scenes = new[] { ScenePath },
                locationPathName = outputPath,
                target = BuildTarget.StandaloneWindows64,
                options = BuildOptions.CleanBuildCache
            });

            if (report.summary.result != BuildResult.Succeeded)
            {
                throw new InvalidOperationException(
                    $"Overlay proof build failed: {report.summary.result}; " +
                    $"errors={report.summary.totalErrors}.");
            }

            Debug.Log($"Overlay proof build succeeded: {outputPath}");
        }

        private static void CreateScene()
        {
            var scene = EditorSceneManager.NewScene(
                NewSceneSetup.EmptyScene,
                NewSceneMode.Single);

            var cameraObject = new GameObject("Main Camera");
            cameraObject.tag = "MainCamera";
            var camera = cameraObject.AddComponent<Camera>();
            TransparentCameraConfigurator.Configure(camera);

            var bootstrapObject = new GameObject("Overlay Proof Bootstrap");
            bootstrapObject.AddComponent<OverlayProofBootstrap>();

            var directory = Path.GetDirectoryName(ScenePath);
            if (!string.IsNullOrEmpty(directory))
            {
                Directory.CreateDirectory(directory);
            }

            if (!EditorSceneManager.SaveScene(scene, ScenePath))
            {
                throw new InvalidOperationException(
                    $"Could not save overlay proof scene at {ScenePath}.");
            }

            AssetDatabase.SaveAssets();
        }
    }
}
