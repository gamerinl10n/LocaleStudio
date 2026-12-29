import os
import re
import subprocess as sp
from pathlib import Path
from tempfile import TemporaryDirectory

exe = Path("bin/LocaleStudio.exe").resolve()
find = Path(os.environ["SystemRoot"]) / "System32/findstr.exe"
assert b"AMD64" in sp.check_output([exe, "--inspect", find])

def convert(src, dst, data, ok=True):
    with TemporaryDirectory() as tmp:
        inp, out = Path(tmp) / "한글 input file", Path(tmp) / "output"
        inp.write_bytes(data)
        cmd = [exe, "--convert", src, dst, inp, out]
        result = sp.run(cmd, capture_output=True, timeout=10)
        if not ok:
            assert result.returncode and not out.exists()
            return
        result.check_returncode()
        payload = out.read_bytes()
        out.write_bytes(b"protected")
        assert sp.run(cmd, capture_output=True, timeout=10).returncode
        assert out.read_bytes() == b"protected"
        return payload

def acp(app):
    report = sp.check_output([app], text=True)
    return int(re.search(r"bits=64 ACP=(\d+)", report)[1])

baseline = acp(exe)
convert("unknown", "utf-8", b"a", False)
for locale, page, sample, hexbytes in [
    ("ko-KR", 949, "한글", "c7d1b1db"),
    ("zh-CN", 936, "中文", "d6d0cec4"),
    ("zh-TW", 950, "中文", "a4a4a4e5"),
    ("ja-JP", 932, "日本", "93fa967b"),
]:
    report = sp.check_output([exe, "--profile", locale], text=True)
    assert report.strip() == f"Culture={locale} codec={page} bits=64"
    line = f"KEEP {sample}\r\n".encode()
    raw = convert("utf-8", locale, b"\xef\xbb\xbf" + line)
    assert raw == b"KEEP " + bytes.fromhex(hexbytes) + b"\r\n"
    filtered = sp.check_output([find, "/L", "KEEP"], input=b"skip\r\n" + raw, timeout=10)
    assert filtered == raw
    assert convert(locale, "utf-8", filtered) == line
    convert(locale, "utf-8", b"\x81", False)
    convert("utf-8", locale, b"\xff", False)
    convert("utf-8", locale, "😀".encode(), False)
    # Independent x64 Windows PowerShell decodes and reverses the actual text.
    shell = Path(os.environ["SystemRoot"]) / "System32/WindowsPowerShell/v1.0/powershell.exe"
    with TemporaryDirectory() as tmp:
        path = Path(tmp) / "data.bin"
        path.write_bytes(raw)
        script = """
        $ErrorActionPreference = 'Stop'
        if ([IntPtr]::Size -ne 8) { throw 'Expected x64' }
        $codec = [Text.Encoding]::GetEncoding([int]$env:TEST_PAGE)
        $s = $codec.GetString([IO.File]::ReadAllBytes($env:TEST_PATH))
        $chars = $s.Substring(5,2).ToCharArray()
        [Array]::Reverse($chars)
        [IO.File]::WriteAllBytes($env:TEST_PATH,$codec.GetBytes((-join $chars)))
        """
        sp.run([shell, "-NoProfile", "-NonInteractive", "-Command", script],
               env=dict(os.environ, TEST_PAGE=str(page), TEST_PATH=str(path)), check=True, timeout=30)
        assert convert(locale, "utf-8", path.read_bytes()) == sample[::-1].encode()
    print(locale, page, "x64 PowerShell reversed text successfully")
    print(locale, page, "golden, x64 findstr, roundtrip, strict errors and overwrite passed")

    manifest = Path("bin") / (locale + ".manifest")
    manifest.write_text(Path("ko-KR.manifest").read_text().replace("ko-KR", locale))
    app = manifest.with_suffix(".exe")
    csc = Path(os.environ["SystemRoot"]) / "Microsoft.NET/Framework64/v4.0.30319/csc.exe"
    sp.run([csc, "/nologo", "/platform:x64", f"/win32manifest:{manifest}", f"/out:{app}",
            "LocaleStudio.cs", "LocaleEngine.cs"], check=True)
    observed = acp(app)
    print(locale, "native ACP", observed, "baseline", baseline, flush=True)
    assert acp(exe) == baseline
    expected = page if os.environ.get("REQUIRE_NATIVE") == "yes" else baseline
    assert observed == expected, (locale, observed, expected)

# Measure a 32-bit launcher and an independent 64-bit child separately.
native = os.environ.get("REQUIRE_NATIVE") == "yes"
for tag, parent_page in [("zh-CN", 936), ("ko-KR", 949)]:
    parent = Path("bin") / ("Parent-" + tag + ".exe")
    config = parent.with_suffix(".manifest")
    config.write_text(Path("ko-KR.manifest").read_text().replace("amd64", "x86").replace("ko-KR", tag))
    sp.run([csc, "/nologo", "/platform:x86", f"/win32manifest:{config}", f"/out:{parent}",
            "AcpParent.cs"], check=True)
    for child, page in [(exe, baseline), (Path("bin/zh-CN.exe"), 936), (Path("bin/ko-KR.exe"), 949)]:
        output = sp.check_output([parent, child.resolve()], text=True, timeout=15)
        print("ACP chain", tag, child.name, output.strip().replace("\n", " -> "), flush=True)
        assert f"Parent bits=32 ACP={parent_page if native else baseline}\n" in output
        assert f"Process bits=64 ACP={page if native else baseline} " in output
assert acp(exe) == baseline

# Only generated fixtures are used. No game, system settings or registry writes.
with TemporaryDirectory() as directory:
    for label, source, expected in [
        ("no-embedded", None, 949 if native else baseline),
        ("default-embedded", exe, baseline),
        ("zh-embedded", Path("bin/zh-CN.exe"), 936 if native else baseline),
    ]:
        target = Path(directory) / (label + ".exe")
        if source is None:
            sp.run([csc, "/nologo", "/platform:x64", "/nowin32manifest",
                    f"/out:{target}", "LocaleStudio.cs", "LocaleEngine.cs"], check=True)
        else:
            target.write_bytes(source.read_bytes())
        original = target.read_bytes()
        if source is None:
            Path("bin/bare.exe").write_bytes(original)
        Path(str(target) + ".manifest").write_bytes(Path("ko-KR.manifest").read_bytes())
        measured = acp(target)
        print("External ko-KR manifest", label, "x64 ACP", measured, "baseline", baseline, flush=True)
        assert target.read_bytes() == original
        assert measured == expected, (label, measured, expected)
assert acp(exe) == baseline
