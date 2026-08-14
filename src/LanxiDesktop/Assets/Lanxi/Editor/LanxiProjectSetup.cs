using System;
using UnityEditor;
using UnityEditor.Build;
using UnityEngine;
using UnityEngine.Rendering;

namespace Lanxi.Editor
{
    public static class LanxiProjectSetup
    {
        [MenuItem("Lanxi/Apply Desktop Prototype Settings")]
        public static void Apply()
        {
            if (!BuildPipeline.IsBuildTargetSupported(
                    BuildTargetGroup.Standalone,
                    BuildTarget.StandaloneWindows64))
            {
                throw new InvalidOperationException(
                    "Windows Standalone Support is required for the Lanxi desktop prototype.");
            }

            if (!EditorUserBuildSettings.SwitchActiveBuildTarget(
                    BuildTargetGroup.Standalone,
                    BuildTarget.StandaloneWindows64))
            {
                throw new InvalidOperationException(
                    "Unity could not activate the StandaloneWindows64 build target.");
            }

            PlayerSettings.colorSpace = ColorSpace.Linear;
            PlayerSettings.runInBackground = true;
            PlayerSettings.fullScreenMode = FullScreenMode.Windowed;
            PlayerSettings.defaultIsNativeResolution = false;
            PlayerSettings.defaultScreenWidth = 420;
            PlayerSettings.defaultScreenHeight = 640;
            PlayerSettings.resizableWindow = true;
            PlayerSettings.visibleInBackground = true;
            PlayerSettings.useFlipModelSwapchain = false;
            PlayerSettings.SetGraphicsAPIs(
                BuildTarget.StandaloneWindows64,
                new[] { GraphicsDeviceType.Direct3D11 });
            PlayerSettings.SetScriptingBackend(
                NamedBuildTarget.Standalone,
                ScriptingImplementation.Mono2x);
            ConfigureUniversalRenderPipelineForAlpha();

            AssetDatabase.SaveAssets();
            VerifyAppliedSettings();
            Debug.Log("Lanxi desktop prototype project settings applied successfully.");
        }

        private static void VerifyAppliedSettings()
        {
            var graphicsApis =
                PlayerSettings.GetGraphicsAPIs(BuildTarget.StandaloneWindows64);
            var pipelineAsset = AssetDatabase.LoadAssetAtPath<RenderPipelineAsset>(
                "Assets/Settings/UniversalRP.asset");
            if (pipelineAsset == null)
            {
                throw new InvalidOperationException(
                    "The UniversalRP asset is required for the desktop prototype.");
            }

            var serializedPipelineAsset = new SerializedObject(pipelineAsset);
            var supportsHdr = serializedPipelineAsset.FindProperty("m_SupportsHDR");
            var alphaProcessing = serializedPipelineAsset.FindProperty(
                "m_AllowPostProcessAlphaOutput");

            if (PlayerSettings.colorSpace != ColorSpace.Linear ||
                !PlayerSettings.runInBackground ||
                PlayerSettings.fullScreenMode != FullScreenMode.Windowed ||
                PlayerSettings.defaultIsNativeResolution ||
                PlayerSettings.defaultScreenWidth != 420 ||
                PlayerSettings.defaultScreenHeight != 640 ||
                !PlayerSettings.resizableWindow ||
                !PlayerSettings.visibleInBackground ||
                PlayerSettings.useFlipModelSwapchain ||
                EditorUserBuildSettings.activeBuildTarget != BuildTarget.StandaloneWindows64 ||
                graphicsApis.Length != 1 ||
                graphicsApis[0] != GraphicsDeviceType.Direct3D11 ||
                supportsHdr == null ||
                supportsHdr.boolValue ||
                alphaProcessing == null ||
                !alphaProcessing.boolValue ||
                PlayerSettings.GetScriptingBackend(NamedBuildTarget.Standalone) !=
                ScriptingImplementation.Mono2x)
            {
                throw new InvalidOperationException(
                    "Lanxi desktop prototype project settings failed verification.");
            }
        }

        private static void ConfigureUniversalRenderPipelineForAlpha()
        {
            var pipelineAsset = AssetDatabase.LoadAssetAtPath<RenderPipelineAsset>(
                "Assets/Settings/UniversalRP.asset");
            if (pipelineAsset == null)
            {
                throw new InvalidOperationException(
                    "The UniversalRP asset is required for the desktop prototype.");
            }

            var serializedPipelineAsset = new SerializedObject(pipelineAsset);
            var supportsHdr = serializedPipelineAsset.FindProperty("m_SupportsHDR");
            var alphaProcessing = serializedPipelineAsset.FindProperty(
                "m_AllowPostProcessAlphaOutput");
            if (supportsHdr == null || alphaProcessing == null)
            {
                throw new InvalidOperationException(
                    "The installed URP version does not expose the required alpha settings.");
            }

            supportsHdr.boolValue = false;
            alphaProcessing.boolValue = true;
            serializedPipelineAsset.ApplyModifiedPropertiesWithoutUndo();
            EditorUtility.SetDirty(pipelineAsset);
        }
    }
}
