using System;
using System.IO;
using System.Text;
using UnityEditor;
using UnityEditor.Build;
using UnityEditor.Build.Reporting;
using UnityEngine;

namespace Slendrina
{
    public static class CiBuild
    {
        const string Scene = "Assets/Slendrina/Scenes/Slendrina.unity";

        public static void Windows()
        {
            ApplyBundleVersion();
            PlayerSettings.productName = "Slendrina";
            PlayerSettings.SetApplicationIdentifier(NamedBuildTarget.Standalone, "com.slendrina.house");
            PlayerSettings.SetScriptingBackend(NamedBuildTarget.Standalone, ScriptingImplementation.Mono2x);
            Build(BuildTarget.StandaloneWindows64, ResolveOutputPath("build/StandaloneWindows64", "Slendrina.exe"));
        }

        public static void Android()
        {
            ApplyBundleVersion();
            if (int.TryParse(GetArg("-androidVersionCode"), out var versionCode) && versionCode > 0)
                PlayerSettings.Android.bundleVersionCode = versionCode;

            PlayerSettings.productName = "Slendrina";
            PlayerSettings.SetApplicationIdentifier(NamedBuildTarget.Android, "com.slendrina.house");
            PlayerSettings.defaultInterfaceOrientation = UIOrientation.AutoRotation;
            PlayerSettings.allowedAutorotateToLandscapeLeft = true;
            PlayerSettings.allowedAutorotateToLandscapeRight = true;
            PlayerSettings.allowedAutorotateToPortrait = false;
            PlayerSettings.allowedAutorotateToPortraitUpsideDown = false;
            PlayerSettings.Android.targetArchitectures = AndroidArchitecture.ARM64;
            EditorUserBuildSettings.buildAppBundle = false;
            EditorUserBuildSettings.exportAsGoogleAndroidProject = false;
#if UNITY_ANDROID
            UnityEditor.Android.UserBuildSettings.DebugSymbols.level = Unity.Android.Types.DebugSymbolLevel.None;
#endif
            Build(BuildTarget.Android, ResolveOutputPath("build/Android", "Slendrina.apk"));
        }

        static void ApplyBundleVersion()
        {
            var buildVersion = GetArg("-buildVersion");
            if (!string.IsNullOrEmpty(buildVersion))
                PlayerSettings.bundleVersion = buildVersion;
        }

        static string ResolveOutputPath(string defaultDir, string fileName)
        {
            var customPath = GetArg("-customBuildPath");
            if (string.IsNullOrEmpty(customPath))
                return Path.Combine(defaultDir, fileName);

            return Path.HasExtension(customPath)
                ? customPath
                : Path.Combine(customPath, fileName);
        }

        static string GetArg(string name)
        {
            var args = Environment.GetCommandLineArgs();
            for (var i = 0; i < args.Length - 1; i++)
            {
                if (string.Equals(args[i], name, StringComparison.Ordinal))
                    return args[i + 1];
            }
            return null;
        }

        static void Build(BuildTarget target, string output)
        {
            var folder = Path.GetDirectoryName(output);
            if (!string.IsNullOrEmpty(folder))
                Directory.CreateDirectory(folder);

            var report = BuildPipeline.BuildPlayer(new BuildPlayerOptions
            {
                scenes = new[] { Scene },
                locationPathName = output,
                target = target,
                options = BuildOptions.None
            });

            WriteReport(output, report);
            if (report.summary.result != BuildResult.Succeeded)
            {
                Debug.LogError("Build failed: " + report.summary.result);
                EditorApplication.Exit(1);
                return;
            }

            // game-ci/cli's UnityBuildValidation.validateBuild() checks stdout for the
            // literal string "Build succeeded!" when a custom buildMethod is used.
            Console.WriteLine("Build succeeded!");
            Debug.Log("Build succeeded! Built " + output);
            EditorApplication.Exit(0);
        }

        static void WriteReport(string output, BuildReport report)
        {
            var text = new StringBuilder();
            text.AppendLine(output);
            text.AppendLine(report.summary.result + " errors=" + report.summary.totalErrors);
            foreach (var step in report.steps)
            {
                foreach (var message in step.messages)
                    text.AppendLine(message.type + ": " + message.content);
            }
            Directory.CreateDirectory("build");
            File.WriteAllText("build/ci-report.txt", text.ToString());
        }
    }
}
