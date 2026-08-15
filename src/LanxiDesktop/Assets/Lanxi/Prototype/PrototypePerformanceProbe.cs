using System;
using UnityEngine;

namespace Lanxi.Prototype
{
    public readonly struct PrototypePerformanceConfiguration
    {
        public PrototypePerformanceConfiguration(
            string qualityName,
            int vSyncCount,
            int targetFrameRate,
            double refreshRate)
        {
            QualityName = qualityName ??
                throw new ArgumentNullException(nameof(qualityName));
            VSyncCount = vSyncCount;
            TargetFrameRate = targetFrameRate;
            RefreshRate = refreshRate;
        }

        public string QualityName { get; }

        public int VSyncCount { get; }

        public int TargetFrameRate { get; }

        public double RefreshRate { get; }
    }

    public static class PrototypePerformanceLogFormatter
    {
        public static string FormatConfiguration(
            PrototypePerformanceConfiguration configuration)
        {
            return string.Format(
                System.Globalization.CultureInfo.InvariantCulture,
                "LANXI_CONFIG quality={0} vsync={1} targetFps={2} " +
                "refreshHz={3:F3}",
                configuration.QualityName,
                configuration.VSyncCount,
                configuration.TargetFrameRate,
                configuration.RefreshRate);
        }
    }

    public readonly struct PrototypeFrameWindow
    {
        public PrototypeFrameWindow(
            int frameCount,
            float averageFps,
            float maximumFrameMilliseconds)
        {
            FrameCount = frameCount;
            AverageFps = averageFps;
            MaximumFrameMilliseconds = maximumFrameMilliseconds;
        }

        public int FrameCount { get; }

        public float AverageFps { get; }

        public float MaximumFrameMilliseconds { get; }
    }

    public sealed class PrototypePerformanceAccumulator
    {
        private int frameCount;
        private float accumulatedSeconds;
        private float maximumFrameSeconds;
        private float nextWindowEnd = 1f;

        public void AddFrame(float deltaTime)
        {
            if (deltaTime <= 0f ||
                float.IsNaN(deltaTime) ||
                float.IsInfinity(deltaTime))
            {
                throw new ArgumentOutOfRangeException(
                    nameof(deltaTime),
                    deltaTime,
                    "Frame delta time must be finite and positive.");
            }

            frameCount++;
            accumulatedSeconds += deltaTime;
            maximumFrameSeconds = Math.Max(maximumFrameSeconds, deltaTime);
        }

        public bool TryCompleteWindow(
            float elapsedSeconds,
            out PrototypeFrameWindow window)
        {
            if (float.IsNaN(elapsedSeconds) ||
                float.IsInfinity(elapsedSeconds) ||
                elapsedSeconds < 0f)
            {
                throw new ArgumentOutOfRangeException(
                    nameof(elapsedSeconds),
                    elapsedSeconds,
                    "Elapsed time must be finite and non-negative.");
            }

            if (elapsedSeconds < nextWindowEnd || frameCount == 0)
            {
                window = default;
                return false;
            }

            window = new PrototypeFrameWindow(
                frameCount,
                frameCount / accumulatedSeconds,
                maximumFrameSeconds * 1000f);
            frameCount = 0;
            accumulatedSeconds = 0f;
            maximumFrameSeconds = 0f;
            nextWindowEnd = (float)Math.Floor(elapsedSeconds) + 1f;
            return true;
        }
    }

    public sealed class PrototypePerformanceProbe : MonoBehaviour
    {
        private readonly PrototypePerformanceAccumulator accumulator =
            new PrototypePerformanceAccumulator();
        private PrototypePerformanceConfiguration configuration;
        private bool configured;

        public void Configure(PrototypePerformanceConfiguration value)
        {
            configuration = value;
            configured = true;
        }

        private void Start()
        {
            if (!configured)
            {
                throw new InvalidOperationException(
                    "Performance probe must be configured before Start.");
            }

            Debug.Log(
                PrototypePerformanceLogFormatter.FormatConfiguration(configuration));
        }

        private void Update()
        {
            var deltaTime = Time.unscaledDeltaTime;
            if (deltaTime <= 0f ||
                float.IsNaN(deltaTime) ||
                float.IsInfinity(deltaTime))
            {
                return;
            }

            accumulator.AddFrame(deltaTime);
            if (!accumulator.TryCompleteWindow(
                    Time.unscaledTime,
                    out var window))
            {
                return;
            }

            Debug.Log(string.Format(
                System.Globalization.CultureInfo.InvariantCulture,
                "LANXI_METRICS elapsed={0:F3} frames={1} " +
                "fps={2:F3} maxFrameMs={3:F3}",
                Time.unscaledTime,
                window.FrameCount,
                window.AverageFps,
                window.MaximumFrameMilliseconds));
        }
    }
}
