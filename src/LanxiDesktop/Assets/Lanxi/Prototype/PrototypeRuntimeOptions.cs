using System;
using System.Collections.Generic;
using System.Text.RegularExpressions;
using Lanxi.Desktop.Overlay;

namespace Lanxi.Prototype
{
    public readonly struct PrototypeFramePacingOverride
    {
        public PrototypeFramePacingOverride(int vSyncCount, int targetFrameRate)
        {
            VSyncCount = vSyncCount;
            TargetFrameRate = targetFrameRate;
        }

        public int VSyncCount { get; }

        public int TargetFrameRate { get; }
    }

    public sealed class PrototypeRuntimeOptions
    {
        private static readonly string[] DefaultTargets =
        {
            "ChatGPT",
            "Codex"
        };

        private static readonly Regex ProcessNamePattern = new Regex(
            "^[A-Za-z0-9._-]+$",
            RegexOptions.CultureInvariant);

        private PrototypeRuntimeOptions(
            string[] targetProcessNames,
            OverlayInteractionMode interactionMode,
            bool enableMetrics,
            string captureFramePath,
            PrototypeFramePacingOverride? framePacingOverride)
        {
            TargetProcessNames = Array.AsReadOnly(
                (string[])targetProcessNames.Clone());
            InteractionMode = interactionMode;
            EnableMetrics = enableMetrics;
            CaptureFramePath = captureFramePath;
            FramePacingOverride = framePacingOverride;
        }

        public IReadOnlyList<string> TargetProcessNames { get; }

        public OverlayInteractionMode InteractionMode { get; }

        public bool EnableMetrics { get; }

        public string CaptureFramePath { get; }

        public PrototypeFramePacingOverride? FramePacingOverride { get; }

        public static PrototypeRuntimeOptions Parse(
            IEnumerable<string> arguments)
        {
            if (arguments == null)
            {
                throw new ArgumentNullException(nameof(arguments));
            }

            var targets = (string[])DefaultTargets.Clone();
            var mode = OverlayInteractionMode.Smart;
            var metrics = false;
            var targetSeen = false;
            var modeSeen = false;
            var metricsSeen = false;
            var captureSeen = false;
            var vSyncSeen = false;
            var targetFpsSeen = false;
            int? vSyncCount = null;
            int? targetFrameRate = null;
            string captureFramePath = null;

            foreach (var argument in arguments)
            {
                const string targetPrefix = "--lanxi-target-process=";
                const string modePrefix = "--lanxi-mode=";
                const string capturePrefix = "--lanxi-capture-frame=";
                const string vSyncPrefix = "--lanxi-vsync=";
                const string targetFpsPrefix = "--lanxi-target-fps=";
                if (argument.StartsWith(
                        targetPrefix,
                        StringComparison.OrdinalIgnoreCase))
                {
                    if (targetSeen)
                    {
                        throw new ArgumentException(
                            "Duplicate target process override.",
                            nameof(arguments));
                    }

                    var value = argument.Substring(targetPrefix.Length);
                    if (!ProcessNamePattern.IsMatch(value))
                    {
                        throw new ArgumentException(
                            "Invalid target process name.",
                            nameof(arguments));
                    }

                    targets = new[] { value };
                    targetSeen = true;
                }
                else if (argument.StartsWith(
                             modePrefix,
                             StringComparison.OrdinalIgnoreCase))
                {
                    if (modeSeen)
                    {
                        throw new ArgumentException(
                            "Duplicate interaction mode override.",
                            nameof(arguments));
                    }

                    mode = ParseMode(argument.Substring(modePrefix.Length));
                    modeSeen = true;
                }
                else if (argument.Equals(
                             "--lanxi-metrics",
                             StringComparison.OrdinalIgnoreCase))
                {
                    if (metricsSeen)
                    {
                        throw new ArgumentException(
                            "Duplicate metrics option.",
                            nameof(arguments));
                    }

                    metrics = true;
                    metricsSeen = true;
                }
                else if (argument.StartsWith(
                             capturePrefix,
                             StringComparison.OrdinalIgnoreCase))
                {
                    if (captureSeen)
                    {
                        throw new ArgumentException(
                            "Duplicate camera capture option.",
                            nameof(arguments));
                    }

                    var value = argument.Substring(capturePrefix.Length)
                        .Trim('"');
                    if (string.IsNullOrWhiteSpace(value))
                    {
                        throw new ArgumentException(
                            "Invalid camera capture path.",
                            nameof(arguments));
                    }

                    captureFramePath = value;
                    captureSeen = true;
                }
                else if (argument.StartsWith(
                             vSyncPrefix,
                             StringComparison.OrdinalIgnoreCase))
                {
                    if (vSyncSeen ||
                        !int.TryParse(
                            argument.Substring(vSyncPrefix.Length),
                            System.Globalization.NumberStyles.None,
                            System.Globalization.CultureInfo.InvariantCulture,
                            out var value) ||
                        value < 0 || value > 4)
                    {
                        throw new ArgumentException(
                            "Invalid vSync override.",
                            nameof(arguments));
                    }

                    vSyncCount = value;
                    vSyncSeen = true;
                }
                else if (argument.StartsWith(
                             targetFpsPrefix,
                             StringComparison.OrdinalIgnoreCase))
                {
                    if (targetFpsSeen ||
                        !int.TryParse(
                            argument.Substring(targetFpsPrefix.Length),
                            System.Globalization.NumberStyles.None,
                            System.Globalization.CultureInfo.InvariantCulture,
                            out var value) ||
                        value < 30 || value > 120)
                    {
                        throw new ArgumentException(
                            "Invalid target FPS override.",
                            nameof(arguments));
                    }

                    targetFrameRate = value;
                    targetFpsSeen = true;
                }
                else if (argument.StartsWith(
                             "--lanxi-",
                             StringComparison.OrdinalIgnoreCase))
                {
                    throw new ArgumentException(
                        $"Unknown Lanxi option: {argument}",
                        nameof(arguments));
                }
            }

            if (vSyncCount.HasValue != targetFrameRate.HasValue)
            {
                throw new ArgumentException(
                    "Frame pacing overrides must be supplied together.",
                    nameof(arguments));
            }

            PrototypeFramePacingOverride? framePacingOverride = null;
            if (vSyncCount.HasValue)
            {
                var safeTarget = targets.Length == 1 &&
                    (targets[0].Equals(
                         "LanxiPhase1Target",
                         StringComparison.OrdinalIgnoreCase) ||
                     targets[0].Equals(
                         "LanxiPhase1TargetMissing",
                         StringComparison.OrdinalIgnoreCase));
                if (!metrics || !safeTarget)
                {
                    throw new ArgumentException(
                        "Frame pacing overrides require metrics and a safe target.",
                        nameof(arguments));
                }

                framePacingOverride = new PrototypeFramePacingOverride(
                    vSyncCount.Value,
                    targetFrameRate.Value);
            }

            return new PrototypeRuntimeOptions(
                targets,
                mode,
                metrics,
                captureFramePath,
                framePacingOverride);
        }

        private static OverlayInteractionMode ParseMode(string value)
        {
            if (value.Equals("Interactive", StringComparison.OrdinalIgnoreCase))
            {
                return OverlayInteractionMode.Interactive;
            }

            if (value.Equals("Smart", StringComparison.OrdinalIgnoreCase))
            {
                return OverlayInteractionMode.Smart;
            }

            if (value.Equals(
                    "FullClickThrough",
                    StringComparison.OrdinalIgnoreCase))
            {
                return OverlayInteractionMode.Passthrough;
            }

            throw new ArgumentException(
                $"Unknown interaction mode: {value}",
                nameof(value));
        }
    }
}
