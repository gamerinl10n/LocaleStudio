using System;
using System.Diagnostics;
using System.Runtime.InteropServices;

class AcpParent
{
    [DllImport("kernel32.dll")]
    static extern uint GetACP();

    static int Main(string[] args)
    {
        Console.WriteLine("Parent bits={0} ACP={1}", IntPtr.Size * 8, GetACP());
        var child = new ProcessStartInfo(args[0]) { UseShellExecute = false };
        child.EnvironmentVariables["LANG"] = "ko_KR.UTF-8";
        child.EnvironmentVariables["LANGUAGE"] = "ko_KR:ko";
        child.EnvironmentVariables["LC_ALL"] = "ko_KR.UTF-8";
        using (var process = Process.Start(child))
        {
            if (!process.WaitForExit(10000)) return 2;
            return process.ExitCode;
        }
    }
}
