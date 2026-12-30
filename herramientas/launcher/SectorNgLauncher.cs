using System;
using System.Diagnostics;
using System.IO;
using System.Reflection;
using System.Windows.Forms;

[assembly: AssemblyTitle("SECTOR NG")]
[assembly: AssemblyDescription("Supervivencia tactica en 3D - Golden Ghost")]
[assembly: AssemblyCompany("Golden Ghost")]
[assembly: AssemblyProduct("SECTOR NG")]
[assembly: AssemblyCopyright("Copyright (c) Golden Ghost")]
[assembly: AssemblyVersion("0.4.0.0")]
[assembly: AssemblyFileVersion("0.4.0.0")]

internal static class SectorNgLauncher
{
    [STAThread]
    private static int Main(string[] args)
    {
        bool openEditor = false;
        foreach (string a in args)
        {
            if (string.Equals(a, "--editor", StringComparison.OrdinalIgnoreCase))
            {
                openEditor = true;
            }
        }

        string baseDir = AppDomain.CurrentDomain.BaseDirectory;
        string projectDir = Path.Combine(baseDir, "sector-ng");
        if (!File.Exists(Path.Combine(projectDir, "project.godot")))
        {
            MessageBox.Show(
                "No se encontro la carpeta del juego (sector-ng\\project.godot).",
                "SECTOR NG",
                MessageBoxButtons.OK,
                MessageBoxIcon.Error
            );
            return 1;
        }

        string godotExe = FindGodotExecutable(baseDir);
        if (string.IsNullOrEmpty(godotExe))
        {
            MessageBox.Show(
                "No se encontro Godot Engine 4.8 instalado.\n\nUbicalo en %USERPROFILE%\\Tools\\Godot\\Godot_v4.8-stable_win64.exe o agregalo al PATH.",
                "SECTOR NG",
                MessageBoxButtons.OK,
                MessageBoxIcon.Warning
            );
            return 1;
        }

        string launchArgs = openEditor
            ? string.Format("--editor --path \"{0}\"", projectDir)
            : string.Format("--path \"{0}\"", projectDir);

        ProcessStartInfo psi = new ProcessStartInfo
        {
            FileName = godotExe,
            Arguments = launchArgs,
            WorkingDirectory = projectDir,
            UseShellExecute = false
        };

        try
        {
            Process.Start(psi);
            return 0;
        }
        catch (Exception ex)
        {
            MessageBox.Show(
                "No se pudo iniciar SECTOR NG:\n" + ex.Message,
                "SECTOR NG",
                MessageBoxButtons.OK,
                MessageBoxIcon.Error
            );
            return 1;
        }
    }

    private static string FindGodotExecutable(string baseDir)
    {
        string userProfile = Environment.GetFolderPath(Environment.SpecialFolder.UserProfile);
        string[] candidates = new[]
        {
            Path.Combine(baseDir, "runtime", "Godot_v4.8-stable_win64.exe"),
            Path.Combine(userProfile, "Tools", "Godot", "Godot_v4.8-stable_win64.exe"),
            @"C:\Program Files\Godot\Godot_v4.8-stable_win64.exe"
        };

        foreach (string c in candidates)
        {
            if (File.Exists(c))
            {
                return c;
            }
        }

        string pathEnv = Environment.GetEnvironmentVariable("PATH") ?? string.Empty;
        string[] names = new[] { "Godot_v4.8-stable_win64.exe", "godot.exe", "godot4.exe" };
        foreach (string dir in pathEnv.Split(';'))
        {
            if (string.IsNullOrWhiteSpace(dir)) continue;
            foreach (string name in names)
            {
                string full = Path.Combine(dir.Trim(), name);
                if (File.Exists(full))
                {
                    return full;
                }
            }
        }

        return null;
    }
}
