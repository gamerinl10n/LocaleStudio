import ctypes as c
from contextlib import contextmanager
from pathlib import Path

_lib = c.CDLL(str(Path(__file__).with_name("LocaleRuntime.dll").resolve()))
_lib.ls_begin.argtypes = _lib.ls_end.argtypes = []
_lib.ls_decode.argtypes = (c.c_char_p, c.c_int, c.c_wchar_p, c.c_int)
_lib.ls_encode.argtypes = (c.c_wchar_p, c.c_int, c.c_char_p, c.c_int)


@contextmanager
def korean():
    """Use on one native thread, without yielding to other tasks."""
    if not _lib.ls_begin():
        raise RuntimeError("Cannot enter Korean locale")
    try:
        yield
    finally:
        if not _lib.ls_end():
            raise RuntimeError("Failed to restore thread locale")


def decode(raw: bytes) -> str:
    if len(raw) > 0x7fffffff:
        raise OverflowError
    with korean():
        n = _lib.ls_decode(raw, len(raw), None, 0)
        if n < 0:
            raise UnicodeError("Invalid Korean bytes")
        out = c.create_unicode_buffer(n + 1)
        if _lib.ls_decode(raw, len(raw), out, n) != n:
            raise UnicodeError("Conversion failed")
        return out[:n]


def encode(text: str) -> bytes:
    size = len(text.encode("utf-16-le")) // 2
    if size > 0x7fffffff:
        raise OverflowError
    with korean():
        n = _lib.ls_encode(text, size, None, 0)
        if n < 0:
            raise UnicodeError("Unrepresentable in CP949")
        out = c.create_string_buffer(n + 1)
        if _lib.ls_encode(text, size, out, n) != n or decode(out.raw[:n]) != text:
            raise UnicodeError("Lossy conversion")
        return out.raw[:n]
