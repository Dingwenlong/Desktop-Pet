using System;
using System.Collections.Generic;
using System.IO;
using System.Text;
using Lanxi.Desktop.Windows;
using UnityEditor;
using UnityEngine;

namespace Lanxi.Editor
{
    public static class LanxiWindowAudit
    {
        [MenuItem("Lanxi/Export Content-Free Window Audit")]
        public static void Export()
        {
            if (Application.platform != RuntimePlatform.WindowsEditor)
            {
                throw new PlatformNotSupportedException(
                    "The window audit is available only in the Windows Editor.");
            }

            var configPath = Path.Combine(
                Application.streamingAssetsPath,
                "lanxi.prototype.json");
            var config = JsonUtility.FromJson<PrototypeConfig>(
                File.ReadAllText(configPath, Encoding.UTF8));
            if (config == null ||
                config.schemaVersion != 1 ||
                config.targetProcessNames == null)
            {
                throw new InvalidDataException(
                    "lanxi.prototype.json does not satisfy schema version 1.");
            }

            var allowed = new HashSet<string>(StringComparer.OrdinalIgnoreCase);
            foreach (var processName in config.targetProcessNames)
            {
                allowed.Add(TargetWindowSelector.NormalizeProcessName(processName));
            }

            var output = new StringBuilder();
            output.AppendLine($"ObservedUtc={DateTime.UtcNow:O}");
            foreach (var window in new Win32WindowSystem().GetWindows())
            {
                if (!allowed.Contains(
                        TargetWindowSelector.NormalizeProcessName(window.ProcessName)))
                {
                    continue;
                }

                output.Append("ProcessName=").Append(window.ProcessName)
                    .Append(" Bounds=").Append(window.Bounds)
                    .Append(" Visible=").Append(window.IsVisible)
                    .Append(" Minimized=").Append(window.IsMinimized)
                    .Append(" Foreground=").Append(window.IsForeground)
                    .Append(" Dpi=").Append(window.Dpi)
                    .AppendLine();
            }

            var projectRoot = Directory.GetParent(Application.dataPath)?.FullName;
            var sourceRoot = projectRoot == null
                ? null
                : Directory.GetParent(projectRoot)?.FullName;
            var repositoryRoot = sourceRoot == null
                ? null
                : Directory.GetParent(sourceRoot)?.FullName;
            if (repositoryRoot == null)
            {
                throw new InvalidOperationException(
                    "Could not resolve the repository root from Application.dataPath.");
            }

            var logDirectory = Path.Combine(repositoryRoot, ".local", "logs");
            Directory.CreateDirectory(logDirectory);
            var logPath = Path.Combine(
                logDirectory,
                $"window-audit-{DateTime.UtcNow:yyyyMMdd-HHmmss}.log");
            File.WriteAllText(logPath, output.ToString(), new UTF8Encoding(false));
            Debug.Log($"Content-free window audit written to {logPath}");
        }

        [Serializable]
        private sealed class PrototypeConfig
        {
            public int schemaVersion;
            public string[] targetProcessNames;
        }
    }
}
