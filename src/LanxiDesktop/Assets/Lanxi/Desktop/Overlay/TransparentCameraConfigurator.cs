using System;
using UnityEngine;

namespace Lanxi.Desktop.Overlay
{
    public static class TransparentCameraConfigurator
    {
        public static void Configure(Camera camera)
        {
            if (camera == null)
            {
                throw new ArgumentNullException(nameof(camera));
            }

            camera.clearFlags = CameraClearFlags.SolidColor;
            camera.backgroundColor = new Color(0f, 0f, 0f, 0f);
            camera.orthographic = true;
        }
    }
}
