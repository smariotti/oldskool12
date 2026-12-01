"""Build docs/oldskool12-guide.html from tools/guide_template.html.

- {{IMG:key}} is replaced with a data: URI PNG of a frame captured by the
  cart's autotest mode (printh frame dumps in oldskool_test.txt).
- the contents of <pre class="code"> blocks are HTML-escaped, so the
  template can hold raw Lua.

python tools/build_guide.py [path/to/oldskool_test.txt]
"""
import sys, os, re, zlib, struct, base64, html, pathlib

ROOT = pathlib.Path(__file__).resolve().parent.parent
LOG = sys.argv[1] if len(sys.argv) > 1 else os.path.expandvars(
    r"%APPDATA%\pico-8\carts\oldskool_test.txt")

P = ["000000", "1d2b53", "7e2553", "008751", "ab5236", "5f574f", "c2c3c7", "fff1e8",
     "ff004d", "ffa300", "ffec27", "00e436", "29adff", "83769c", "ff77a8", "ffccaa"]
X = ["291814", "111d35", "422136", "125359", "742f29", "49333b", "a28879", "f3ef7d",
     "be1250", "ff6c24", "a8e72e", "00b543", "065ab5", "754665", "ff6e59", "ff9d81"]

def rgb(c):
    return bytes.fromhex(P[c] if c < 16 else X[c - 128])

def png(rows, pal):
    raw = b"".join(b"\x00" + b"".join(rgb(pal[int(ch, 16)]) for ch in r) for r in rows)
    def chunk(t, d):
        return struct.pack(">I", len(d)) + t + d + struct.pack(">I", zlib.crc32(t + d) & 0xffffffff)
    return (b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", struct.pack(">IIBBBBB", 128, 128, 8, 2, 0, 0, 0))
            + chunk(b"IDAT", zlib.compress(raw, 9)) + chunk(b"IEND", b""))

frames = {}
lines = open(LOG).read().splitlines()
for i, l in enumerate(lines):
    if l.startswith("fx "):
        name = l[3:]
        pal = [int(v) for v in lines[i + 1].split()[1:]]
        key = name.split()[0]
        if name.startswith("fade"):
            key = "fadeb" if "black" in name else "fadew"
            if "k=5" in name:
                key = "fadehold"
        frames[key] = "data:image/png;base64," + base64.b64encode(
            png(lines[i + 2:i + 130], pal)).decode()

tpl = (ROOT / "tools" / "guide_template.html").read_text(encoding="utf-8")
tpl = re.sub(r"\{\{IMG:(\w+)\}\}", lambda m: frames[m.group(1)], tpl)
tpl = re.sub(r'(<pre class="code"[^>]*>)(.*?)(</pre>)',
             lambda m: m.group(1) + html.escape(m.group(2).strip("\n"), quote=False) + m.group(3),
             tpl, flags=re.S)
out = ROOT / "docs" / "oldskool12-guide.html"
out.write_text(tpl, encoding="utf-8", newline="\n")
print("wrote", out, len(tpl) // 1024, "KB; frames:", ", ".join(sorted(frames)))
