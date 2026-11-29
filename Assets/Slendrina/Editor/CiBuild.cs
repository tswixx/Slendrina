using System.IO;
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
            PlayerSettings.productName = "Slendrina";
            PlayerSettings.SetApplicationIdentifier(NamedBuildTarget.Standalone, "com.slendrina.house");
            PlayerSettings.SetScriptingBackend(NamedBuildTarget.Standalone, ScriptingImplementation.Mono2x);
            Build(BuildTarget.StandaloneWindows64, "build/Windows/Slendrina.exe");
        }

        public static void Android()
        {
            PlayerSettings.productName = "Slendrina";
            PlayerSettings.SetApplicationIdentifier(NamedBuildTarget.Android, "com.slendrina.house");
            EditorUserBuildSettings.buildAppBundle = false;
            EditorUserBuildSettings.exportAsGoogleAndroidProject = false;
            Build(BuildTarget.Android, "build/Android/Slendrina.apk");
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

            if (report.summary.result != BuildResult.Succeeded)
            {
                Debug.LogError("Build failed: " + report.summary.result);
                EditorApplication.Exit(1);
                return;
            }

            Debug.Log("Built " + output);
            EditorApplication.Exit(0);
        }
    }
}
