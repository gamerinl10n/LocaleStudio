using System;
using System.IO;
using System.Text;
using System.Security.Cryptography;

class PortableProfile
{
    static string Digest(string path)
    {
        using (var stream = File.OpenRead(path))
        using (var hash = SHA256.Create())
            return BitConverter.ToString(hash.ComputeHash(stream)).Replace("-", "");
    }

    static int Main(string[] args)
    {
        try {
            if (args.Length != 3)
                throw new ArgumentException("Usage: PortableProfile input.exe new-directory ko-KR|zh-CN|zh-TW|ja-JP");
            string source = Path.GetFullPath(args[0]);
            string folder = Path.GetFullPath(args[1]);
            string tag = args[2];
            if (Array.IndexOf(new[]{"ko-KR","zh-CN","zh-TW","ja-JP"},tag) < 0)
                throw new ArgumentException("Unknown profile");
            if (!String.Equals(Path.GetExtension(source), ".exe", StringComparison.OrdinalIgnoreCase))
                throw new ArgumentException("Expected a standalone EXE");
            if (Directory.Exists(folder) || File.Exists(folder))
                throw new IOException("Output directory must be new");
            if (File.Exists(source + ".manifest"))
                throw new IOException("Existing external manifest; skipped");
            string arch = LocaleStudio.Architecture(source);
            if (arch != "AMD64" && arch != "x86") throw new InvalidDataException("Unsupported architecture");
            if (!LocaleManifest.HasNoManifest(source))
                throw new InvalidDataException("Embedded manifest or unreadable resources; skipped");
            string sha = Digest(source);
            string copy = Path.Combine(folder,Path.GetFileName(source));
            Directory.CreateDirectory(folder);
            File.Copy(source,copy,false);
            if (sha != Digest(copy)) throw new IOException("Copy mismatch");
            string xml = @"<assembly xmlns=""urn:schemas-microsoft-com:asm.v1"" manifestVersion=""1.0"">
  <assemblyIdentity type=""win32"" name=""LocaleStudio.Portable"" version=""1.0.0.0"" processorArchitecture=""ARCH""/>
  <application xmlns=""urn:schemas-microsoft-com:asm.v3""><windowsSettings>
    <activeCodePage xmlns=""http://schemas.microsoft.com/SMI/2019/WindowsSettings"">TAG</activeCodePage>
  </windowsSettings></application>
</assembly>";
            using (var output = new FileStream(copy+".manifest",FileMode.CreateNew,FileAccess.Write))
            using (var writer = new StreamWriter(output,new UTF8Encoding(false)))
                writer.Write(xml.Replace("ARCH",arch == "AMD64" ? "amd64" : "x86").Replace("TAG",tag));
            Console.WriteLine("Profile created: {0} {1} SHA256={2}. Runtime ACP not yet verified.",arch,tag,sha);
            return 0;
        } catch (Exception ex) {
            Console.Error.WriteLine(ex.Message);
            return 1;
        }
    }
}
