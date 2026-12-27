"""A PLAIN, SMALL copy of a font the game can read (26 Dec 2026): Arn picked the letters of every BiS app, this makes the files.

Forever does not take every font file: a VARIABLE one (every weight in one file) is refused (PLAY #21). So this writes a new file with nothing in it but
what a letter needs: the outlines of the characters below, their widths, one table that says which is which. A variable font = its plain weight, as it lies
in the file. No hints, no ligatures, no kerning. It is a changed copy, so it wears a name of its own (SIL OFL 1.1; the licence goes along).

    python -I dev/fontcopy.py <the font as its makers ship it> <out.ttf> "<its new name>" "<the makers' copyright line>"

First used for the terminal's letters (BiSShell/dev/monofont.py). What stands in BiSLetters*.ttf came from (26 Dec 2026):
    BiSLettersA  github.com/googlefonts/atkinson-hyperlegible-next  fonts/ttf/AtkinsonHyperlegibleNext-Regular.ttf
    BiSLettersC  github.com/google/fonts  ofl/ibmplexsanscondensed/IBMPlexSansCondensed-Regular.ttf   ("Plex" is a reserved name: ours is called Slim)
    BiSLettersI  github.com/google/fonts  ofl/inter/Inter[opsz,wght].ttf
"""
import struct
import sys

WANT = [*range(0x20, 0x7F), *range(0xA0, 0x180), *range(0x400, 0x460), *range(0x2010, 0x2027), 0x2039, 0x203A, 0x20AC, 0x2122,
        *range(0x2190, 0x2194), 0x2212, 0x221E, 0x2248, 0x2260, 0x2264, 0x2265, *range(0x2500, 0x2600), 0x2713, 0x2717]
src, out, NAME, WHO = sys.argv[1:5]
d = open(src, "rb").read()
T = {}
for i in range(struct.unpack(">H", d[4:6])[0]):
    tag, _, off, size = struct.unpack(">4sIII", d[12 + 16 * i:28 + 16 * i])
    T[tag.decode()] = d[off:off + size]


def u16(b, at): return struct.unpack(">H", b[at:at + 2])[0]
def s16(b, at): return struct.unpack(">h", b[at:at + 2])[0]
def pad(b): return b + b"\0" * (-len(b) % 4)


def charmap(c):
    """format 4, the Windows one"""
    for i in range(u16(c, 2)):
        a, e, f = struct.unpack(">HHI", c[4 + 8 * i:12 + 8 * i])
        if (a, e) == (3, 1) and u16(c, f) == 4:
            n, m, at = u16(c, f + 6) // 2, {}, f + 14
            for s in range(n):
                end, start = u16(c, at + 2 * s), u16(c, at + 2 * n + 2 + 2 * s)
                delta, spot = u16(c, at + 4 * n + 2 + 2 * s), at + 6 * n + 2 + 2 * s
                ro = u16(c, spot)
                for ch in range(start, min(end, 0xFFFE) + 1):
                    g = (ch + delta) & 0xFFFF if ro == 0 else u16(c, spot + ro + 2 * (ch - start))
                    if ro and g:
                        g = (g + delta) & 0xFFFF
                    if g:
                        m[ch] = g
            return m
    raise SystemExit("no plain character table in it")


chars = charmap(T["cmap"])
long = s16(T["head"], 50) == 1
count = u16(T["maxp"], 4)
loca = [struct.unpack(">I", T["loca"][4 * i:4 * i + 4])[0] if long else u16(T["loca"], 2 * i) * 2 for i in range(count + 1)]
metrics = u16(T["hhea"], 34)


def outline(g): return T["glyf"][loca[g]:loca[g + 1]]


def parts(b):
    """a letter made of others: where each one's number stands, and where the list ends"""
    at, found = 10, []
    while True:
        flags = u16(b, at)
        found.append(at + 2)
        at += 4 + (4 if flags & 1 else 2) + (2 if flags & 8 else 4 if flags & 0x40 else 8 if flags & 0x80 else 0)
        if not flags & 0x20:
            return found, at


order, new = [0], {0: 0}


def take(g):
    if g not in new:
        new[g] = len(order)
        order.append(g)
        b = outline(g)
        if b and s16(b, 0) < 0:
            for at in parts(b)[0]:
                take(u16(b, at))


here = [c for c in sorted(set(WANT)) if c in chars]
for c in here:
    take(chars[c])

glyf, places, widths, most = b"", [0], b"", [0, 0, 0, 0, 0, 0]
for g in order:
    b = outline(g)
    if b and s16(b, 0) >= 0:                                 # a plain outline: its hints out
        n = s16(b, 0)
        at = 10 + 2 * n
        points = u16(b, at - 2) + 1 if n else 0
        b = b[:at] + b"\0\0" + b[at + 2 + u16(b, at):]
        most[0], most[1] = max(most[0], points), max(most[1], n)
    elif b:
        spots, end = parts(b)
        b = bytearray(b[:end])
        for at in spots:
            b[at:at + 2] = struct.pack(">H", new[u16(b, at)])
            b[at - 2:at] = struct.pack(">H", u16(b, at - 2) & ~0x100)
        b = bytes(b)
        most[4] = max(most[4], len(spots))
        most[2], most[3], most[5] = 512, 64, 3
    glyf += pad(b)
    places.append(len(glyf))
    w = u16(T["hmtx"], 4 * min(g, metrics - 1))
    left = s16(T["hmtx"], 4 * g + 2) if g < metrics else s16(T["hmtx"], 4 * metrics + 2 * (g - metrics))
    widths += struct.pack(">Hh", w, left)

# which character is which outline: one run of neighbours each
runs = []
for c in here:
    g = new[chars[c]]
    if runs and runs[-1][1] == c - 1 and (g - c) & 0xFFFF == runs[-1][2]:
        runs[-1][1] = c
    else:
        runs.append([c, c, (g - c) & 0xFFFF])
runs.append([0xFFFF, 0xFFFF, 1])
k, p = len(runs), 1
while p * 2 <= k:
    p *= 2
body = struct.pack(">HHHH", 2 * k, 2 * p, p.bit_length() - 1, 2 * (k - p))
body += b"".join(struct.pack(">H", r[1]) for r in runs) + b"\0\0" + b"".join(struct.pack(">H", r[0]) for r in runs)
body += b"".join(struct.pack(">H", r[2]) for r in runs) + b"\0\0" * k
table = struct.pack(">HHH", 4, len(body) + 6, 0) + body
cmap = struct.pack(">HHHHIHHI", 0, 2, 0, 3, 20, 3, 1, 20) + table

says = [(0, WHO + ". A changed copy, SIL OFL 1.1."), (1, NAME), (2, "Regular"), (3, NAME + " 1"), (4, NAME),
        (5, "Version 1.0"), (6, NAME.replace(" ", "")), (13, "SIL Open Font License, Version 1.1"), (14, "https://openfontlicense.org")]
heads, text = b"", b""
for plat, enc, lang, code in ((1, 0, 0, "latin-1"), (3, 1, 0x409, "utf-16-be")):
    for i, s in says:
        s = s.encode(code)
        heads += struct.pack(">6H", plat, enc, lang, i, len(s), len(text))
        text += s

head = bytearray(T["head"])
head[8:12] = b"\0\0\0\0"
head[20:36] = struct.pack(">qq", 3818000000, 3818000000)     # made, changed
head[50:52] = struct.pack(">h", 1)
hhea = bytearray(T["hhea"])
hhea[34:36] = struct.pack(">H", len(order))
os2 = bytearray(T["OS/2"])
os2[64:68] = struct.pack(">HH", here[0], here[-1])           # the first and the last character
made = {"OS/2": bytes(os2), "cmap": cmap, "glyf": glyf, "head": bytes(head), "hhea": bytes(hhea), "hmtx": widths,
        "loca": b"".join(struct.pack(">I", x) for x in places),
        "maxp": struct.pack(">I14H", 0x10000, len(order), *most[:4], 1, 0, 0, 0, 0, 0, 0, most[4], most[5]),
        "name": struct.pack(">HHH", 0, 2 * len(says), 6 + len(heads)) + heads + text,
        "post": struct.pack(">I", 0x30000) + T["post"][4:16] + b"\0" * 16}


def total(b):
    b = pad(b)
    return sum(struct.unpack(">%dI" % (len(b) // 4), b)) & 0xFFFFFFFF


tags, p = sorted(made), 1
while p * 2 <= len(tags):
    p *= 2
first = struct.pack(">IHHHH", 0x10000, len(tags), p * 16, p.bit_length() - 1, len(tags) * 16 - p * 16)
listed, data = b"", b""
for t in tags:
    listed += struct.pack(">4sIII", t.encode(), total(made[t]), 12 + 16 * len(tags) + len(data), len(made[t]))
    if t == "head":
        spot = 12 + 16 * len(tags) + len(data)
    data += pad(made[t])
f = bytearray(first + listed + data)
f[spot + 8:spot + 12] = struct.pack(">I", (0xB1B0AFBA - total(bytes(f))) & 0xFFFFFFFF)
open(out, "wb").write(f)
print(out, len(f), "bytes,", len(here), "characters,", len(order), "outlines; not in it:", [hex(c) for c in WANT if c not in chars][:8])
