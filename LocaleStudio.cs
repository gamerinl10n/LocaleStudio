using System;
using System.Diagnostics;
using System.IO;
using System.Runtime.InteropServices;
using System.Threading;

class LocaleStudio
{
    [DllImport("kernel32.dll")]
    internal static extern uint GetACP();

    [DllImport("kernel32.dll")]
    static extern uint GetSystemDefaultLCID();

    internal static string Architecture(string path)
    {
        using (var reader = new BinaryReader(File.OpenRead(path)))
        {
            if (reader.ReadUInt16() != 0x5a4d) throw new InvalidDataException("Missing MZ header");
            reader.BaseStream.Position = 60;
            uint offset = reader.ReadUInt32();
            if (offset < 64) throw new InvalidDataException("Invalid PE offset");
            reader.BaseStream.Position = offset;
            if (reader.ReadUInt32() != 0x4550) throw new InvalidDataException("Missing PE signature");
            ushort machine = reader.ReadUInt16();
            reader.BaseStream.Position += 18;
            ushort magic = reader.ReadUInt16();
            if (machine == 0x8664 && magic == 0x20b) return "AMD64";
            if (machine == 0x14c && magic == 0x10b) return "x86";
            if (machine == 0xaa64 && magic == 0x20b) return "ARM64";
            throw new InvalidDataException("Unknown machine or optional header");
        }
    }

    internal static int Watch(string path, DateTime start, Action<string> notify)
    {
        if (!String.Equals(Path.GetFileName(path), "MapleStory.exe", StringComparison.OrdinalIgnoreCase))
            throw new ArgumentException("Select MapleStory.exe");
        Console.WriteLine("Client: {0}, version {1}", Architecture(path), FileVersionInfo.GetVersionInfo(path).FileVersion);
        Console.WriteLine("Start via Nexon now. Watching new clients for 90 seconds.");
        bool seen = false;
        bool inaccessible = false;
        
        var timer = Stopwatch.StartNew();
        while (timer.Elapsed.TotalSeconds < 90)
        {
            bool found = false;
            foreach (var process in Process.GetProcessesByName("MapleStory"))
            using (process)
            {
                try
                {
                    if (!String.Equals(process.MainModule.FileName, path, StringComparison.OrdinalIgnoreCase)) continue;
                    if (process.StartTime.ToUniversalTime() < start) continue;
                    found = true;
                    if (!seen) notify("New client observed. Login is NOT verified.");
                    seen = true;
                }
                catch (System.ComponentModel.Win32Exception) { inaccessible = true; }
                catch (InvalidOperationException) { inaccessible = true; }
            }
            if (seen && !found) { notify("Process no longer visible at " + timer.Elapsed.TotalSeconds.ToString("F1") + "s."); break; }
            Thread.Sleep(500);
        }
        Console.WriteLine(seen ? "Client observed during sample." : "No matching new client confirmed.");
        if (inaccessible) notify("Some process paths could not be verified.");
        Console.WriteLine("Record the visible error or character selection separately.");
        return seen ? 0 : 2;
    }

    static int Main(string[] args)
    {
        try
        {
            if (args.Length == 5 && args[0] == "--convert")
            {
                LocaleEngine.ConvertFile(args[1], args[2], args[3], args[4]);
                return 0;
            }
            if (args.Length == 2 && args[0] == "--profile")
            {
                LocaleEngine.CheckProfile(args[1]);
                return 0;
            }
            Console.WriteLine("Process bits={0} ACP={1} system LCID=0x{2:X4}", IntPtr.Size * 8, GetACP(), GetSystemDefaultLCID());
            if (args.Length == 0) return 0;
            if (args.Length == 2 && args[0] == "--inspect")
            {
                Console.WriteLine(Architecture(args[1]));
                return 0;
            }
            if (args.Length == 1) return Watch(Path.GetFullPath(args[0]), DateTime.UtcNow, Console.WriteLine);
            throw new ArgumentException("Usage: LocaleStudio.exe [MapleStory.exe]");
        }
        catch (Exception ex)
        {
            Console.Error.WriteLine(ex.Message);
            return 1;
        }
    }
}
