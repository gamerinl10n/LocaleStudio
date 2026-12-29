import ctypes as c
import sys
from pathlib import Path
from concurrent.futures import ThreadPoolExecutor

k = c.WinDLL("kernel32")
initial = k.GetThreadLocale()
before = k.GetACP()
assert c.sizeof(c.c_void_p) == 8 and before == int(sys.argv[1])
assert initial != 0x412
sys.path.insert(0, str(Path(__file__).resolve().parent))
import locale_studio as ls

raw = bytes.fromhex("c7d1b1db")
def windows_text(cp):
    buf = c.create_unicode_buffer(16)
    assert k.MultiByteToWideChar(cp, 8, raw, 4, buf, 16) > 0
    return buf.value

with ThreadPoolExecutor(max_workers=1) as pool:
    other = pool.submit(k.GetThreadLocale).result()
    try:
        with ls.korean():
            during = k.GetACP()
            assert k.GetThreadLocale() == 0x412
            assert pool.submit(ls._lib.ls_end).result() == 0
            assert pool.submit(k.GetThreadLocale).result() == other
            assert windows_text(3) == "한글"
            print("stock-python CP_THREAD_ACP", ascii(windows_text(3)),
                  "CP_ACP", ascii(windows_text(0)), flush=True)
            assert ls.decode(raw) == "한글" and ls.encode("한글") == raw
            assert k.GetThreadLocale() == 0x412
            raise LookupError("exercise cleanup")
    except LookupError:
        pass
assert k.GetThreadLocale() == initial and ls._lib.ls_end() == 0
for s in ["", "한글\x00ABC", "복사\r\n붙여넣기", "똠방각하"]:
    assert ls.decode(ls.encode(s)) == s
for fn, arg in [(ls.decode, b"\x81"), (ls.encode, "🙂")]:
    try:
        fn(arg)
        raise AssertionError("Lossy input accepted")
    except UnicodeError:
        assert k.GetThreadLocale() == initial
after = k.GetACP()
print("stock-python x64 GetACP", before, during, after, "process949", during == 949)
assert before == after and k.GetThreadLocale() == initial
