using System;
using System.IO;
using System.Runtime.InteropServices;
using System.Xml;

static class LocaleManifest
{
    [DllImport("kernel32.dll", CharSet=CharSet.Unicode)]
    static extern IntPtr LoadLibraryEx(string file, IntPtr unused, uint flags);
    [DllImport("kernel32.dll", SetLastError=true, EntryPoint="FindResourceW", ExactSpelling=true)]
    static extern IntPtr FindResource(IntPtr module, IntPtr name, IntPtr type);
    [DllImport("kernel32.dll")] static extern uint SizeofResource(IntPtr module, IntPtr resource);
    [DllImport("kernel32.dll")] static extern IntPtr LoadResource(IntPtr module, IntPtr resource);
    [DllImport("kernel32.dll")] static extern IntPtr LockResource(IntPtr resource);
    [DllImport("kernel32.dll")] static extern bool FreeLibrary(IntPtr module);

    internal static string Read(string path)
    {
        bool missing;
        return Read(path, out missing);
    }

    internal static bool HasNoManifest(string path)
    {
        bool missing;
        Read(path, out missing);
        return missing;
    }

    static string Read(string path, out bool missing)
    {
        missing = false;
        // Map only as data, never execute a selected image.
        const uint AsDataFile = 2;
        var module = LoadLibraryEx(Path.GetFullPath(path), IntPtr.Zero, AsDataFile);
        if (module == IntPtr.Zero) return "읽기 실패";
        try {
            var resource = FindResource(module, (IntPtr)1, (IntPtr)24);
            if (resource == IntPtr.Zero) {
                int code = Marshal.GetLastWin32Error();
                missing = code >= 1812 && code <= 1814;
                return missing ? "내장 매니페스트 없음" : "리소스 확인 불가";
            }
            var size = SizeofResource(module,resource);
            if (size == 0 || size > 1048576) return "내장 설정 크기 확인 필요";
            var data = LockResource(LoadResource(module,resource));
            if (data == IntPtr.Zero) return "내장 설정 읽기 실패";
            byte[] bytes = new byte[size];
            Marshal.Copy(data,bytes,0,bytes.Length);
            var settings = new XmlReaderSettings { DtdProcessing=DtdProcessing.Prohibit, XmlResolver=null };
            using (var reader = XmlReader.Create(new MemoryStream(bytes),settings)) {
                if (reader.ReadToFollowing("activeCodePage","http://schemas.microsoft.com/SMI/2019/WindowsSettings")) {
                    string name = reader.ReadElementContentAsString().Trim();
                    return name.Length <= 32 && System.Text.RegularExpressions.Regex.IsMatch(name, @"^[a-zA-Z0-9_-]+$")
                        ? "내장 ACP 설정 " + name : "내장 ACP 값 확인 필요";
                }
            }
            return "내장 매니페스트 있음 · ACP 미지정";
        } catch (XmlException) { return "내장 설정 해석 실패"; }
        finally { FreeLibrary(module); }
    }
}
