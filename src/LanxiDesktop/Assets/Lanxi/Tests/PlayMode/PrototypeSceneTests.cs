using System.Collections;
using Lanxi.Prototype;
using Live2D.Cubism.Core;
using NUnit.Framework;
using UnityEngine;
using UnityEngine.SceneManagement;
using UnityEngine.TestTools;

namespace Lanxi.Tests.PlayMode
{
    public sealed class PrototypeSceneTests
    {
        [UnityTest]
        public IEnumerator Phase1PrototypeContainsOneCubismModelAndBootstrap()
        {
            var load = SceneManager.LoadSceneAsync(
                "Phase1Prototype",
                LoadSceneMode.Single);
            Assert.That(
                load,
                Is.Not.Null,
                "Phase1Prototype must be present in Editor build settings.");

            while (!load.isDone)
            {
                yield return null;
            }

            yield return null;

            var models = Object.FindObjectsByType<CubismModel>();
            Assert.That(models, Has.Length.EqualTo(1));

            var bootstrap = Object.FindAnyObjectByType<PrototypeBootstrap>();
            Assert.That(bootstrap, Is.Not.Null);
            Assert.That(bootstrap.isActiveAndEnabled, Is.True);
        }
    }
}
