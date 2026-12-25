// Packaging only. The bootstrap VM does not expose its executable path to Moi.
using System;
using System.ComponentModel;
using System.Diagnostics;
using System.IO;

internal static class Launcher
{
    private static int Main()
    {
        string home = Path.Combine(AppDomain.CurrentDomain.BaseDirectory, "moil-dist", "@VERSION@");
        // Preserve the original Windows quoting and empty arguments. Windows
        // executable paths cannot contain a double quote.
        string command = Environment.CommandLine;
        int end = 0;
        bool quoted = false;
        while (end < command.Length)
        {
            char c = command[end];
            if (c == '"') quoted = !quoted;
            if (!quoted && (c == ' ' || c == '\t')) break;
            end++;
        }
        var start = new ProcessStartInfo(Path.Combine(home, "moil-core.exe"), command.Substring(end));
        start.UseShellExecute = false;
        if (String.IsNullOrEmpty(Environment.GetEnvironmentVariable("MOIL_LIBRARY_ROOT")))
            start.EnvironmentVariables["MOIL_LIBRARY_ROOT"] = Path.Combine(home, "library");
        try
        {
            using (var child = Process.Start(start))
            {
                child.WaitForExit();
                return child.ExitCode;
            }
        }
        catch (Win32Exception error)
        {
            Console.Error.WriteLine("moil: cannot start bundled compiler: " + error.Message);
            return 1;
        }
    }
}
