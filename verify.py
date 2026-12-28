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
    if os.environ.get("REQUIRE_NATIVE") == "yes":
        assert observed == page, (locale, observed, page)
