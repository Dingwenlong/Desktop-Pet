using System;
using System.Collections;
using System.Collections.Generic;
using Lanxi.Desktop.Geometry;
using Lanxi.Desktop.Habitat;
using Lanxi.Desktop.Overlay;
using Lanxi.Desktop.Placement;
using Lanxi.Desktop.Windows;
using UnityEngine;

namespace Lanxi.Prototype
{
    public sealed class PrototypeBootstrap : MonoBehaviour
    {
        private static readonly DockAnchor[] DockPreference =
        {
            DockAnchor.RightBottom,
            DockAnchor.LeftBottom,
            DockAnchor.Top,
            DockAnchor.Bottom
        };

        [SerializeField] private Transform modelRoot;

        private readonly HabitatStateMachine habitat = new HabitatStateMachine();
        private readonly DockPlacementSolver placement = new DockPlacementSolver();
        private readonly TargetWindowSelector selector = new TargetWindowSelector();
        private IWindowSystem windowSystem;
        private Win32OverlayWindow overlayWindow;
        private SmartClickThroughController clickThrough;
        private CriticallyDampedFollower follower;
        private DesktopRect followerWorkArea;
        private IReadOnlyCollection<string> allowedProcesses;
        private OverlayInteractionMode interactionMode;
        private IntPtr previousTarget;
        private WindowSnapshot target;
        private float nextWindowScan;
        private bool runtimeReady;

        public void Configure(Transform root)
        {
            modelRoot = root;
        }

        private void Awake()
        {
            Application.runInBackground = true;

            var camera = Camera.main;
            if (camera == null)
            {
                throw new InvalidOperationException(
                    "Phase1Prototype requires exactly one MainCamera.");
            }

            TransparentCameraConfigurator.Configure(camera);
            var options = PrototypeRuntimeOptions.Parse(
                Environment.GetCommandLineArgs());
            if (Application.isEditor)
            {
                return;
            }

            if (options.FramePacingOverride.HasValue)
            {
                var pacing = options.FramePacingOverride.Value;
                QualitySettings.vSyncCount = pacing.VSyncCount;
                Application.targetFrameRate = pacing.TargetFrameRate;
            }
            else
            {
                Application.targetFrameRate = 30;
            }

            if (modelRoot == null)
            {
                throw new InvalidOperationException("Model root is not configured.");
            }

            allowedProcesses = options.TargetProcessNames;
            interactionMode = options.InteractionMode;
            windowSystem = new Win32WindowSystem();
            overlayWindow = new Win32OverlayWindow();
            clickThrough = new SmartClickThroughController(
                overlayWindow,
                new ModelBoundsHitRegion(modelRoot, camera, overlayWindow));
            overlayWindow.Apply(interactionMode, false);
            if (options.EnableMetrics)
            {
                var refreshRate = Screen.currentResolution.refreshRateRatio.value;
                var probe = gameObject.AddComponent<PrototypePerformanceProbe>();
                probe.Configure(new PrototypePerformanceConfiguration(
                    QualitySettings.names[QualitySettings.GetQualityLevel()],
                    QualitySettings.vSyncCount,
                    Application.targetFrameRate,
                    refreshRate));
            }

            runtimeReady = true;

            var renderers = modelRoot.GetComponentsInChildren<Renderer>(true);
            Debug.Log(
                $"Phase 1 runtime ready: renderers={renderers.Length}; " +
                $"orthographicSize={camera.orthographicSize}.");
            if (!string.IsNullOrEmpty(options.CaptureFramePath))
            {
                StartCoroutine(CaptureRenderedFrame(options.CaptureFramePath));
            }
        }

        private void Update()
        {
            if (!runtimeReady)
            {
                return;
            }

            try
            {
                RefreshTarget();
                habitat.Update(target != null, Time.unscaledDeltaTime);
                if (target != null)
                {
                    FollowTarget(target);
                }

                clickThrough.Poll(interactionMode);
            }
            catch (Exception exception)
            {
                runtimeReady = false;
                Debug.LogException(exception);
            }
        }

        private void RefreshTarget()
        {
            if (Time.unscaledTime < nextWindowScan)
            {
                return;
            }

            nextWindowScan = Time.unscaledTime + 0.10f;
            target = selector.Select(
                windowSystem.GetWindows(),
                allowedProcesses,
                previousTarget);
            previousTarget = target?.Handle ?? IntPtr.Zero;
        }

        private void FollowTarget(WindowSnapshot selected)
        {
            var pet = overlayWindow.GetBounds();
            var workArea = Win32DesktopWorkArea.GetFor(selected.Bounds);
            if (follower == null || followerWorkArea != workArea)
            {
                follower = new CriticallyDampedFollower(workArea);
                followerWorkArea = workArea;
            }

            var desired = placement.Solve(
                selected.Bounds,
                pet,
                workArea,
                12,
                DockPreference).TopLeft;
            var next = follower.Step(
                pet.TopLeft,
                desired,
                Time.unscaledDeltaTime);
            if (WindowMovePolicy.ShouldMove(pet.TopLeft, next))
            {
                overlayWindow.MoveTo(next);
            }
        }

        private static IEnumerator CaptureRenderedFrame(string path)
        {
            yield return null;
            yield return new WaitForEndOfFrame();
            ScreenCapture.CaptureScreenshot(path);
            Debug.Log($"Lanxi rendered frame requested: {path}");
        }

        private sealed class ModelBoundsHitRegion : IHitRegionProvider
        {
            private readonly Renderer[] renderers;
            private readonly Camera camera;
            private readonly Win32OverlayWindow window;

            internal ModelBoundsHitRegion(
                Transform root,
                Camera camera,
                Win32OverlayWindow window)
            {
                renderers = root.GetComponentsInChildren<Renderer>(true);
                this.camera = camera;
                this.window = window;
            }

            public bool Contains(DesktopPoint screenPoint)
            {
                if (renderers.Length == 0)
                {
                    return false;
                }

                var bounds = renderers[0].bounds;
                for (var index = 1; index < renderers.Length; index++)
                {
                    bounds.Encapsulate(renderers[index].bounds);
                }

                var minimum = camera.WorldToScreenPoint(bounds.min);
                var maximum = camera.WorldToScreenPoint(bounds.max);
                var windowBounds = window.GetBounds();
                var localX = screenPoint.X - windowBounds.Left;
                var localY = windowBounds.Height - (screenPoint.Y - windowBounds.Top);
                const float margin = 8f;
                return localX >= Math.Min(minimum.x, maximum.x) - margin &&
                       localX <= Math.Max(minimum.x, maximum.x) + margin &&
                       localY >= Math.Min(minimum.y, maximum.y) - margin &&
                       localY <= Math.Max(minimum.y, maximum.y) + margin;
            }
        }
    }
}
