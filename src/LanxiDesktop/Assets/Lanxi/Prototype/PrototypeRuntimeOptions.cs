using System;
using System.Collections.Generic;
using System.Text.RegularExpressions;
using Lanxi.Desktop.Overlay;

namespace Lanxi.Prototype
{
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
            bool enableMetrics)
        {
            TargetProcessNames = Array.AsReadOnly(
                (string[])targetProcessNames.Clone());
            InteractionMode = interactionMode;
            EnableMetrics = enableMetrics;
        }

        public IReadOnlyList<string> TargetProcessNames { get; }

        public OverlayInteractionMode InteractionMode { get; }

        public bool EnableMetrics { get; }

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

            foreach (var argument in arguments)
            {
                const string targetPrefix = "--lanxi-target-process=";
                const string modePrefix = "--lanxi-mode=";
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
                             "--lanxi-",
                             StringComparison.OrdinalIgnoreCase))
                {
                    throw new ArgumentException(
                        $"Unknown Lanxi option: {argument}",
                        nameof(arguments));
                }
            }

            return new PrototypeRuntimeOptions(targets, mode, metrics);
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
