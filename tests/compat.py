"""Native x64 path and byte compatibility. This does not infer a child's ACP."""
import hashlib
import os
from pathlib import Path
import subprocess as sp
from tempfile import TemporaryDirectory
import struct

root = Path(os.environ["SystemRoot"]) / "System32"

def run(tool, *args, expected=(0,), stdin=None):
    image = root / (tool + ".exe")
    raw = image.read_bytes()
    offset, = struct.unpack_from("<I", raw, 60)
    assert raw[offset:offset+6] == b"PE\0\0\x64\x86"
    p = sp.run([image, *args], input=stdin, capture_output=True, timeout=20)
    assert p.returncode in expected, (tool,p.returncode,ascii(p.stdout[:150]),ascii(p.stderr[:150]))
    assert hashlib.sha256(raw).digest() == hashlib.sha256(image.read_bytes()).digest()
    print("stage9 x64", tool, "exit", p.returncode, "hash intact", flush=True)
    return p.stdout

with TemporaryDirectory() as tmp:
    d = Path(tmp) / "한글 中文 test"
    d.mkdir()
    src = d / "sample.txt"
    payload = b"KEEP " + bytes.fromhex("c7d1b1db") + b"\r\n"
    src.write_bytes(payload)
    assert run("findstr", "/L", "KEEP", stdin=payload) == payload
    assert run("sort", stdin=payload) == payload
    run("attrib",src)
    run("icacls",src)
    run("where", "/r", d, "sample.txt")
    backup = Path(tmp) / "backup"
    backup.mkdir()
    run("xcopy",src,backup,"/Y")
    assert (backup / "sample.txt").read_bytes() == payload
    out = Path(tmp) / "out"
    out.mkdir()
    run("robocopy",d,out,"sample.txt","/R:0","/W:0",expected=(1,))
    assert (out / "sample.txt").read_bytes() == payload
    run("fc", "/b", src, out / "sample.txt")
    assert src.read_bytes() == payload
    print("PASS stage9 eight Windows utilities: file paths and bytes only")
