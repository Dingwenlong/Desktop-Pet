using System;
using Lanxi.Desktop.Geometry;
using Lanxi.Desktop.Overlay;
using UnityEngine;

namespace Lanxi.Prototype
{
    public sealed class OverlayProofBootstrap : MonoBehaviour
    {
        private const int HorizontalInset = 50;
        private const int VerticalInset = 100;

        private SmartClickThroughController clickThroughController;
        private OverlayInteractionMode interactionMode;

        private void Awake()
        {
            Application.runInBackground = true;
            Application.targetFrameRate = 30;

            var camera = Camera.main;
            if (camera == null)
            {
                throw new InvalidOperationException(
                    "Overlay proof scene requires one MainCamera.");
            }

            TransparentCameraConfigurator.Configure(camera);
            interactionMode = ReadInteractionMode();

            var overlayWindow = new Win32OverlayWindow();
            clickThroughController = new SmartClickThroughController(
                overlayWindow,
                new InsetWindowHitRegionProvider(overlayWindow));
            clickThroughController.Poll(interactionMode);
            Debug.Log($"Overlay proof started in {interactionMode} mode.");
        }

        private void Update()
        {
            clickThroughController.Poll(interactionMode);
        }

        private void OnGUI()
        {
            var hitRect = new Rect(
                HorizontalInset,
                VerticalInset,
                Math.Max(1, Screen.width - (HorizontalInset * 2)),
                Math.Max(1, Screen.height - (VerticalInset * 2)));
            var previousColor = GUI.color;
            GUI.color = new Color(0.08f, 0.82f, 0.95f, 1f);
            GUI.DrawTexture(hitRect, Texture2D.whiteTexture);
            GUI.color = Color.black;
            GUI.Label(
                new Rect(hitRect.x + 16, hitRect.y + 16, hitRect.width - 32, 60),
                $"Lanxi Unity 6.5 overlay proof\nMode: {interactionMode}");
            GUI.color = previousColor;
        }

        private static OverlayInteractionMode ReadInteractionMode()
        {
            foreach (var argument in Environment.GetCommandLineArgs())
            {
                const string prefix = "--lanxi-mode=";
                if (!argument.StartsWith(prefix, StringComparison.OrdinalIgnoreCase))
                {
                    continue;
                }

                var value = argument.Substring(prefix.Length);
                if (Enum.TryParse(value, true, out OverlayInteractionMode mode))
                {
                    return mode;
                }

                throw new ArgumentException(
                    $"Unknown overlay proof interaction mode: {value}");
            }

            return OverlayInteractionMode.Interactive;
        }

        private sealed class InsetWindowHitRegionProvider : IHitRegionProvider
        {
            private readonly Win32OverlayWindow overlayWindow;

            internal InsetWindowHitRegionProvider(Win32OverlayWindow overlayWindow)
            {
                this.overlayWindow = overlayWindow;
            }

            public bool Contains(DesktopPoint screenPoint)
            {
                var bounds = overlayWindow.GetBounds();
                return screenPoint.X >= bounds.Left + HorizontalInset &&
                       screenPoint.X < bounds.Right - HorizontalInset &&
                       screenPoint.Y >= bounds.Top + VerticalInset &&
                       screenPoint.Y < bounds.Bottom - VerticalInset;
            }
        }
    }
}
