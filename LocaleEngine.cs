using System;
using System.IO;
using System.Text;
using System.Globalization;
using System.Collections.Generic;

static class LocaleEngine
{
    static readonly Dictionary<string, int> Pages = new Dictionary<string, int>(StringComparer.OrdinalIgnoreCase)
    {
        {"ko-KR",949}, {"zh-CN",936}, {"zh-TW",950}, {"ja-JP",932}, {"utf-8",65001}
    };

    static Encoding Strict(string name)
    {
        int page;
        if (!Pages.TryGetValue(name, out page)) throw new ArgumentException("Unsupported locale: " + name);
        return Encoding.GetEncoding(page, EncoderFallback.ExceptionFallback, DecoderFallback.ExceptionFallback);
    }

    public static void ConvertFile(string source, string target, string input, string output)
    {
        var from = Strict(source);
        var to = Strict(target);
        byte[] raw = File.ReadAllBytes(input);
        int start = from.CodePage == 65001 && raw.Length >= 3 && raw[0] == 239 && raw[1] == 187 && raw[2] == 191 ? 3 : 0;
        string text = from.GetString(raw, start, raw.Length - start);
        byte[] result = to.GetBytes(text);
        if (to.GetString(result) != text) throw new InvalidDataException("Lossy conversion refused.");
        using (var file = new FileStream(output, FileMode.CreateNew, FileAccess.Write))
            file.Write(result, 0, result.Length);
    }

    public static void CheckProfile(string name)
    {
        var encoding = Strict(name);
        var culture = CultureInfo.GetCultureInfo(name);
        if (culture.TextInfo.ANSICodePage != encoding.CodePage)
            throw new InvalidDataException("Culture and encoding disagree.");
        System.Threading.Thread.CurrentThread.CurrentCulture = culture;
        System.Threading.Thread.CurrentThread.CurrentUICulture = culture;
        Console.WriteLine("Culture={0} codec={1} bits={2}", CultureInfo.CurrentCulture.Name, encoding.CodePage, IntPtr.Size * 8);
    }
}
