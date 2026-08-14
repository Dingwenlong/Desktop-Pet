using NUnit.Framework;
using UnityEditor;
using UnityEditor.Build;
using UnityEngine;
using UnityEngine.Rendering;

namespace Lanxi.Tests.EditMode
{
    public sealed class ProjectContractTests
    {
        [Test]
        public void PlayerSettingsMatchDesktopPrototypeContract()
        {
            Assert.That(PlayerSettings.colorSpace, Is.EqualTo(ColorSpace.Linear));
            Assert.That(PlayerSettings.runInBackground, Is.True);
            Assert.That(PlayerSettings.fullScreenMode, Is.EqualTo(FullScreenMode.Windowed));
            Assert.That(PlayerSettings.defaultIsNativeResolution, Is.False);
            Assert.That(PlayerSettings.resizableWindow, Is.True);
            Assert.That(PlayerSettings.visibleInBackground, Is.True);
            Assert.That(PlayerSettings.defaultScreenWidth, Is.EqualTo(420));
            Assert.That(PlayerSettings.defaultScreenHeight, Is.EqualTo(640));
            Assert.That(PlayerSettings.useFlipModelSwapchain, Is.False,
                "BitBlt is required for the planned Windows transparency path.");
        }

        [Test]
        public void Windows64TargetUsesD3D11Only()
        {
            Assert.That(EditorUserBuildSettings.activeBuildTarget,
                Is.EqualTo(BuildTarget.StandaloneWindows64));
            Assert.That(PlayerSettings.GetGraphicsAPIs(BuildTarget.StandaloneWindows64),
                Is.EqualTo(new[] { GraphicsDeviceType.Direct3D11 }));
            Assert.That(PlayerSettings.GetScriptingBackend(NamedBuildTarget.Standalone),
                Is.EqualTo(ScriptingImplementation.Mono2x));
        }

        [Test]
        public void UniversalRenderPipelinePreservesSdrAlphaOutput()
        {
            var pipelineAsset = AssetDatabase.LoadAssetAtPath<RenderPipelineAsset>(
                "Assets/Settings/UniversalRP.asset");
            Assert.That(pipelineAsset, Is.Not.Null);

            var serializedAsset = new SerializedObject(pipelineAsset);
            Assert.That(
                serializedAsset.FindProperty("m_SupportsHDR").boolValue,
                Is.False,
                "SDR RGBA8 is required so the desktop compositor receives alpha.");
            Assert.That(
                serializedAsset.FindProperty("m_AllowPostProcessAlphaOutput").boolValue,
                Is.True,
                "URP 17 otherwise replaces the output alpha channel with 1.");

            var rendererList = serializedAsset.FindProperty("m_RendererDataList");
            Assert.That(rendererList, Is.Not.Null);
            Assert.That(rendererList.arraySize, Is.EqualTo(1));
            var renderer = rendererList
                .GetArrayElementAtIndex(0)
                .objectReferenceValue;
            Assert.That(renderer, Is.Not.Null);
            Assert.That(
                AssetDatabase.GetAssetPath(renderer),
                Is.EqualTo(
                    "Assets/Live2D/Cubism/Rendering/URP/CubismURPRenderer.asset"));
        }
    }
}
