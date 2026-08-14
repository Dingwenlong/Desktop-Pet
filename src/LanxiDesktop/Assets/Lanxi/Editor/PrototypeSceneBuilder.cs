using System;
using System.Collections.Generic;
using System.IO;
using System.Linq;
using Lanxi.Prototype;
using UnityEditor;
using UnityEditor.SceneManagement;
using UnityEngine;
using UnityEngine.Rendering;
using UnityEngine.SceneManagement;

namespace Lanxi.Editor
{
    public static class PrototypeSceneBuilder
    {
        public const string ScenePath =
            "Assets/Lanxi/Prototype/Scenes/Phase1Prototype.unity";

        private const string CubismRoot = "Assets/Live2D";
        private const string CubismRendererPath =
            "Assets/Live2D/Cubism/Rendering/URP/CubismURPRenderer.asset";

        [MenuItem("Lanxi/Build Phase 1 Prototype Scene")]
        public static void Build()
        {
            var prefabPath = FindKoharuPrefab();
            ConfigureCubismRenderer();

            var scene = EditorSceneManager.NewScene(
                NewSceneSetup.EmptyScene,
                NewSceneMode.Single);
            var camera = CreateCamera();
            var model = InstantiateModel(prefabPath, scene);

            var bootstrapObject = new GameObject("PrototypeBootstrap");
            SceneManager.MoveGameObjectToScene(bootstrapObject, scene);
            var bootstrap = bootstrapObject.AddComponent<PrototypeBootstrap>();
            bootstrap.Configure(model.transform);

            FrameModel(camera, model);
            Directory.CreateDirectory(Path.GetDirectoryName(ScenePath));
            if (!EditorSceneManager.SaveScene(scene, ScenePath))
            {
                throw new InvalidOperationException(
                    $"Failed to save prototype scene at {ScenePath}.");
            }

            PutSceneFirstInBuildSettings();
            AssetDatabase.SaveAssets();
            Debug.Log($"Built Phase 1 scene from official sample: {prefabPath}");
        }

        private static string FindKoharuPrefab()
        {
            var candidates = AssetDatabase.FindAssets(
                    "t:Prefab",
                    new[] { CubismRoot })
                .Select(AssetDatabase.GUIDToAssetPath)
                .Where(path =>
                    path.IndexOf("/Koharu/", StringComparison.OrdinalIgnoreCase) >= 0 &&
                    string.Equals(
                        Path.GetFileName(path),
                        "Koharu.prefab",
                        StringComparison.OrdinalIgnoreCase))
                .OrderBy(path => path, StringComparer.Ordinal)
                .ToArray();

            if (candidates.Length != 1)
            {
                throw new InvalidOperationException(
                    $"Expected exactly one official Koharu prefab, found " +
                    $"{candidates.Length}: {string.Join(", ", candidates)}");
            }

            return candidates[0];
        }

        private static void ConfigureCubismRenderer()
        {
            var pipeline = QualitySettings.renderPipeline ??
                GraphicsSettings.defaultRenderPipeline;
            var renderer = AssetDatabase.LoadAssetAtPath<UnityEngine.Object>(
                CubismRendererPath);
            if (pipeline == null || renderer == null)
            {
                throw new InvalidOperationException(
                    "URP pipeline or Cubism URP renderer is missing.");
            }

            var serialized = new SerializedObject(pipeline);
            var rendererList = serialized.FindProperty("m_RendererDataList");
            var defaultIndex = serialized.FindProperty("m_DefaultRendererIndex");
            if (rendererList == null || defaultIndex == null)
            {
                throw new InvalidOperationException(
                    "The active URP asset has no renderer-list contract.");
            }

            rendererList.arraySize = 1;
            rendererList.GetArrayElementAtIndex(0).objectReferenceValue = renderer;
            defaultIndex.intValue = 0;
            serialized.ApplyModifiedPropertiesWithoutUndo();
            EditorUtility.SetDirty(pipeline);
        }

        private static Camera CreateCamera()
        {
            var cameraObject = new GameObject("Main Camera");
            cameraObject.tag = "MainCamera";
            cameraObject.transform.position = new Vector3(0f, 0f, -10f);
            var camera = cameraObject.AddComponent<Camera>();
            camera.orthographic = true;
            camera.orthographicSize = 8f;
            camera.clearFlags = CameraClearFlags.SolidColor;
            camera.backgroundColor = new Color(0f, 0f, 0f, 0f);
            camera.allowHDR = false;
            camera.allowMSAA = false;
            return camera;
        }

        private static GameObject InstantiateModel(string path, Scene scene)
        {
            var prefab = AssetDatabase.LoadAssetAtPath<GameObject>(path);
            var model = PrefabUtility.InstantiatePrefab(prefab, scene) as GameObject;
            if (model == null)
            {
                throw new InvalidOperationException(
                    $"Failed to instantiate official sample prefab: {path}");
            }

            model.name = "Koharu";
            model.transform.SetPositionAndRotation(Vector3.zero, Quaternion.identity);
            return model;
        }

        private static void FrameModel(Camera camera, GameObject model)
        {
            var renderers = model.GetComponentsInChildren<Renderer>(true);
            if (renderers.Length == 0)
            {
                throw new InvalidOperationException(
                    "Official Koharu prefab contains no renderers.");
            }

            var bounds = renderers[0].bounds;
            for (var index = 1; index < renderers.Length; index++)
            {
                bounds.Encapsulate(renderers[index].bounds);
            }

            camera.transform.position = new Vector3(
                bounds.center.x,
                bounds.center.y,
                -10f);
            camera.orthographicSize = Math.Max(1f, bounds.extents.y * 1.10f);
        }

        private static void PutSceneFirstInBuildSettings()
        {
            var scenes = new List<EditorBuildSettingsScene>
            {
                new EditorBuildSettingsScene(ScenePath, true)
            };
            scenes.AddRange(EditorBuildSettings.scenes.Where(scene =>
                !string.Equals(
                    scene.path,
                    ScenePath,
                    StringComparison.OrdinalIgnoreCase)));
            EditorBuildSettings.scenes = scenes.ToArray();
        }
    }
}
