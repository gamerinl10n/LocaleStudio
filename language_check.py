"""Confirm an external x64 gettext client picks the requested catalog."""
import gettext
import struct
import sys
from pathlib import Path
from tempfile import TemporaryDirectory

assert struct.calcsize("P") == 8
translations = {"ko_KR": "실행", "zh_CN": "运行", "zh_TW": "執行", "ja_JP": "実行"}
expected = sys.argv[1].replace("-", "_")

def catalog(label):
    meta = b"Content-Type: text/plain; charset=UTF-8\n"
    target = label.encode("utf-8")
    # GNU MO with two entries: metadata and the translation for "Run".
    head = struct.pack("<7I", 0x950412de, 0, 2, 28, 44, 0, 0)
    ids = struct.pack("<4I", 0, 60, 3, 61)
    values = struct.pack("<4I", len(meta), 65, len(target), 66 + len(meta))
    return head + ids + values + b"\0Run\0" + meta + b"\0" + target + b"\0"

with TemporaryDirectory() as temp:
    for locale, label in translations.items():
        path = Path(temp, locale, "LC_MESSAGES", "studio.mo")
        path.parent.mkdir(parents=True)
        path.write_bytes(catalog(label))
    actual = gettext.translation("studio", localedir=temp).gettext("Run")
    assert actual == translations[expected], (actual, expected)
