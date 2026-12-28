import ctypes as c
import sys

k = c.WinDLL("kernel32", use_last_error=True)
expected = int(sys.argv[1])
actual = k.GetACP()
bits = c.sizeof(c.c_void_p) * 8
print(f"Stock CPython {sys.version.split()[0]} x{bits} ACP={actual} LCID={k.GetSystemDefaultLCID()}", flush=True)
if bits != 64 or actual != expected:
    raise SystemExit("Unexpected architecture or code page")
if len(sys.argv) > 2 and k.GetSystemDefaultLCID() != int(sys.argv[2]):
    raise SystemExit("System LCID changed")

text, raw = {
    936: ("中文", bytes.fromhex("d6d0cec4")),
    949: ("한글", bytes.fromhex("c7d1b1db")),
    1252: ("café", bytes.fromhex("636166e9")),
}[expected]
wide = c.create_unicode_buffer(16)
n = k.MultiByteToWideChar(0, 8, raw, len(raw), wide, len(wide))
if n != len(text) or wide.value != text:
    raise SystemExit("CP_ACP decode failed")
buf = c.create_string_buffer(32)
used = c.c_int()
n = k.WideCharToMultiByte(0, 0x400, wide, n, buf, len(buf), None, c.byref(used))
if used.value or n != len(raw) or buf.raw[:n] != raw:
    raise SystemExit("CP_ACP encode failed")
print(f"PASS native CP_ACP round-trip {raw.hex()}")
