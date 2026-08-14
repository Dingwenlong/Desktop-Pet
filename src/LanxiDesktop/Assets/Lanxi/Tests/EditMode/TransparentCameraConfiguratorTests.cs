using Lanxi.Desktop.Overlay;
using NUnit.Framework;
using UnityEngine;

namespace Lanxi.Tests.EditMode
{
    public sealed class TransparentCameraConfiguratorTests
    {
        [Test]
        public void ConfiguresOrthographicCameraWithTransparentClearColor()
        {
            var gameObject = new GameObject("TransparentCameraTest");
            try
            {
                var camera = gameObject.AddComponent<Camera>();

                TransparentCameraConfigurator.Configure(camera);

                Assert.AreEqual(CameraClearFlags.SolidColor, camera.clearFlags);
                Assert.AreEqual(new Color(0f, 0f, 0f, 0f), camera.backgroundColor);
                Assert.IsTrue(camera.orthographic);
            }
            finally
            {
                Object.DestroyImmediate(gameObject);
            }
        }
    }
}
