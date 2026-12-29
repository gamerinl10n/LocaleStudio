using System;
using System.Diagnostics;
using System.Runtime.InteropServices;

class Parent32 {
    [DllImport("kernel32.dll")] static extern uint GetACP();
    static int Main(string[] args) {
        Console.WriteLine("parent x{0} ACP={1}", IntPtr.Size * 8, GetACP());
        if (IntPtr.Size != 4 || GetACP() != 936) return 1;
        if (args.Length != 2 || (args[0] != "base64" && args[0] != "ko64" && args[0] != "msys-ko")) return 2;
        var system = System.Globalization.CultureInfo.GetCultureInfo(int.Parse(args[1]));
        string input = args[0] == "ko64" ? "949 ko.dat" : "936 zh.dat";
        var child = new ProcessStartInfo(System.IO.Path.GetFullPath(args[0] + @"\luajit.exe"),
            "observe.lua 64 " + input + " " + system.LCID) {UseShellExecute=false};
        using (var p=Process.Start(child)) {
            if (!p.WaitForExit(15000)) return 3;
            return p.ExitCode;
        }
    }
}
