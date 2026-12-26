#!/usr/bin/env python3
"""dev/kit.py - BiSKit, the one library: put it into an addon, check that an addon carries it whole.

    python BiSTheme/dev/kit.py put <Addon> [part ...]     newest kit into Libs/BiSKit + the block in the TOC
    python BiSTheme/dev/kit.py check <Addon> [--newest]   is what it carries a real kit, whole, untouched? --newest = and today's
    python BiSTheme/dev/kit.py check BiSTheme             the kit itself: every file in the book, bisdev's old copies the same
    python BiSTheme/dev/kit.py stamp                      write today's files into the book (put does it by itself)
    python BiSTheme/dev/kit.py list                       the parts, and what each addon beside this folder carries

kit.txt = which files there are, their part and order. kit-history.txt = THE BOOK: what each numbered kit was, file by file.

WHY A BOOK (25 Dec 2026): every addon used to be compared with TODAY'S original. The look moved on with BiS>OS 2.0.0 and seven addons
nobody had touched went red. Now an addon says "kit 3" and is held to kit 3; being behind is a word in the check, not an error. Only a
release wants the newest (--newest). A copy edited by hand, half a kit, or a file missing in the TOC is red as ever.

A version is OPEN until it stands in origin/main's book: until then `put` rewrites it, after that a change makes the next one. A file
that changed must have a higher MINOR than in the version before - in the game the newest MINOR wins, so without it players keep the old one.
"""
import hashlib
import os
import re
import subprocess
import sys
import time

HOME = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
NEED = {"letters": ("glass",), "phone": ("look", "motion", "pad", "scene", "glass")}
# where the pieces lived before 25 Dec 2026: an addon moving over loses these
OLD = [("Libs/BiSTheme", None), ("Libs/LibBiSComm-1.0", None), ("Libs/RezComm-1.0", None), ("Libs/LibBiSLedger-1.0", None), ("Libs/LibBiSPlay-1.0", None)]
MINOR = (re.compile(r"_MINOR or 0\) >= (\d+)"), re.compile(r"^local MINOR = (\d+)", re.M), re.compile(r'^local MAJOR, MINOR = "[^"]+", (\d+)', re.M))


RAW = (".ttf", ".tga", ".blp", ".ogg")                     # carried beside the code: no line in the TOC, no MINOR (written as 0), a change shows by itself
KINDS = RAW + (".lua", ".txt")


class Bad(Exception):
    pass


def read(path):
    """a text the same on every disk; a font or a picture as it is"""
    with open(path, "rb") as f:
        data = f.read()
    return data if path.lower().endswith(RAW) else data.replace(b"\r\n", b"\n")


def sha(data):
    return hashlib.sha256(data).hexdigest()[:16]


def minor(name, data):
    if not name.endswith(".lua"):
        return 0
    text = data.decode("utf-8")
    for r in MINOR:
        m = r.search(text)
        if m:
            return int(m.group(1))
    raise Bad("%s has no MINOR kit.py can read" % name)


def parts(home=HOME):
    out = []
    for n, line in enumerate(read(os.path.join(home, "kit.txt")).decode("utf-8").split("\n"), 1):
        line = line.strip()
        if not line or line.startswith("#"):
            continue
        w = line.split()
        if len(w) != 2 or not w[1].endswith(KINDS):
            raise Bad("kit.txt line %d: want '<part> <File.lua>', got '%s'" % (n, line))
        if w[1] in [f for _, f in out]:
            raise Bad("kit.txt: %s stands there twice" % w[1])
        out.append((w[0], w[1]))
    return out


def book(text):
    """-> [ { n, day, change = { file: (sha, minor, part) or None } } ], oldest first"""
    out = []
    for n, line in enumerate(text.replace("\r\n", "\n").split("\n"), 1):
        if not line.strip() or line.startswith("#"):
            continue
        m = re.match(r"^== (\d+) (\d{4}-\d\d-\d\d)$", line)
        if m:
            if int(m.group(1)) != len(out) + 1:
                raise Bad("kit-history.txt line %d: kit %s comes after kit %d" % (n, m.group(1), len(out)))
            out.append({"n": int(m.group(1)), "day": m.group(2), "change": {}})
            continue
        w = line.split()
        if out and len(w) == 2 and w[0] == "-":
            out[-1]["change"][w[1]] = None
        elif out and len(w) == 4 and re.match(r"^[0-9a-f]{16}$", w[0]) and w[1].isdigit():
            out[-1]["change"][w[3]] = (w[0], int(w[1]), w[2])
        else:
            raise Bad("kit-history.txt line %d is not a line of the book: '%s'" % (n, line[:60]))
    return out


def at(versions, n):
    """the whole kit as it was in version n: { file: (sha, minor, part) }"""
    have = {}
    for v in versions[:n]:
        for f, x in v["change"].items():
            if x is None:
                have.pop(f, None)
            else:
                have[f] = x
    return have


def write(versions, home=HOME):
    s = ["# BiSKit's book: what each numbered kit was. Written by dev/kit.py, never by hand. A kit that stands on main never changes again.",
         "# <sha256, 16 letters> <MINOR> <part> <file> - only what changed since the kit before; '- <file>' = gone."]
    for v in versions:
        s.append("== %d %s" % (v["n"], v["day"]))
        for f in sorted(v["change"]):
            x = v["change"][f]
            s.append("- " + f if x is None else "%s %d %s %s" % (x[0], x[1], x[2], f))
    with open(os.path.join(home, "kit-history.txt"), "w", encoding="utf-8", newline="\n") as f:
        f.write("\n".join(s) + "\n")


def mine(home=HOME):
    p = os.path.join(home, "kit-history.txt")
    return book(read(p).decode("utf-8")) if os.path.isfile(p) else []


def today(home=HOME):
    out = {}
    for part, f in parts(home):
        p = os.path.join(home, f)
        if not os.path.isfile(p):
            raise Bad("kit.txt names %s and it is not there" % f)
        data = read(p)
        out[f] = (sha(data), minor(f, data), part)
    return out


def published(home=HOME):
    """how many kits stand on main (asked fresh; without the net, what this disk last heard)"""
    git = ["git", "-C", home]
    subprocess.run(git + ["fetch", "-q", "origin", "main"], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    r = subprocess.run(git + ["show", "origin/main:kit-history.txt"], stdout=subprocess.PIPE, stderr=subprocess.DEVNULL)
    return book(r.stdout.decode("utf-8")) if r.returncode == 0 else []


def stamp(home=HOME, main=None):
    """today's files into the book -> (number, words)"""
    versions, now = mine(home), today(home)
    main = published(home) if main is None else main
    for a, b in zip(main, versions):
        if a["change"] != b["change"]:
            raise Bad("kit %d is on main and this folder's book tells it differently: take main's kit-history.txt first" % a["n"])
    if len(main) > len(versions):
        raise Bad("main is at kit %d, this folder at kit %d: bring main in first" % (len(main), len(versions)))
    if versions and at(versions, len(versions)) == now:
        return len(versions), "kit %d, nothing new" % len(versions)
    if len(versions) > len(main):
        versions.pop()                                       # still open: written again
    was, change = at(versions, len(versions)), {}
    for f, x in now.items():
        o = was.get(f)
        if o == x:
            continue
        if o and o[0] != x[0] and x[1] <= o[1] and f.endswith(".lua"):
            raise Bad("%s changed and its MINOR is still %d (kit %d had %d): bump it, or players keep the old one" % (f, x[1], len(versions), o[1]))
        change[f] = x
    for f in was:
        if f not in now:
            change[f] = None
    if not change:                                           # taken back to what main has
        write(versions, home)
        return len(versions), "kit %d, nothing new" % len(versions)
    versions.append({"n": len(versions) + 1, "day": time.strftime("%Y-%m-%d"), "change": change})
    write(versions, home)
    return len(versions), "kit %d: %d files changed" % (len(versions), len(change))


HEAD = re.compile(r"^# BiSKit (\d+): ([a-z ]+?) - ")
END = "# BiSKit end"


def toc(addon):
    p = os.path.join(addon, os.path.basename(addon) + ".toc")
    if not os.path.isfile(p):
        raise Bad("no %s" % p)
    with open(p, "rb") as f:
        raw = f.read().decode("utf-8")
    return p, raw.replace("\r\n", "\n").split("\n"), "\r\n" if "\r\n" in raw else "\n"


def block(lines):
    """-> kit number, parts, files, first line, last line; None = this addon is not on BiSKit"""
    heads = [i for i, l in enumerate(lines) if l.startswith("# BiSKit ") and l != END]
    if not heads:
        return None
    ends = [i for i, l in enumerate(lines) if l == END]
    m = HEAD.match(lines[heads[0]])
    if len(heads) != 1 or len(ends) != 1 or ends[0] < heads[0] or not m:
        raise Bad("the BiSKit block in the TOC is broken: run kit.py put")
    files = []
    for l in lines[heads[0] + 1:ends[0]]:
        w = l.strip().replace("\\", "/")
        if not re.match(r"^Libs/BiSKit/[^/]+\.lua$", w):
            raise Bad("a line in the BiSKit block that is not the kit's: '%s'" % l)
        files.append(w[len("Libs/BiSKit/"):])
    return int(m.group(1)), m.group(2).split(), files, heads[0], ends[0]


def loads(line):
    return "" if line.lstrip().startswith("#") else line.strip().replace("\\", "/")


def leftovers(addon, lines):
    out = [d for d, _ in OLD if os.path.isdir(os.path.join(addon, d))]
    return out + [l for l in map(loads, lines) if any(l.lower().startswith(d.lower() + "/") for d, _ in OLD)]


def check(addon, newest=False, home=HOME):
    """-> words; Bad = red. None = not on BiSKit yet"""
    _, lines, _ = toc(addon)
    b = block(lines)
    if not b:
        return None
    n, want, files, first, last = b
    versions = mine(home)
    if n > len(versions):
        raise Bad("carries kit %d and the kit here ends at %d: BiSTheme goes to main first" % (n, len(versions)))
    kit = at(versions, n)
    should = {f for f, x in kit.items() if x[2] in want}
    unknown = set(want) - {x[2] for x in kit.values()}
    if unknown:
        raise Bad("kit %d has no part '%s'" % (n, "', '".join(sorted(unknown))))
    lines_ = {f for f in should if f.endswith(".lua")}
    if set(files) != lines_ or len(files) != len(lines_):
        raise Bad("the TOC's block is not kit %d's %s: %s" % (n, " ".join(want), ", ".join(sorted(set(files) ^ lines_)) or "a file twice"))
    folder = os.path.join(addon, "Libs", "BiSKit")
    there = set(os.listdir(folder)) if os.path.isdir(folder) else set()
    if there != should:
        raise Bad("Libs/BiSKit is not kit %d's: %s" % (n, ", ".join(sorted(there ^ should))))
    for f in sorted(should):
        if sha(read(os.path.join(folder, f))) != kit[f][0]:
            raise Bad("Libs/BiSKit/%s is not the one of kit %d: edit it in BiSTheme, then kit.py put" % (f, n))
    outside = [l for i, l in enumerate(lines) if not first <= i <= last and loads(l).lower().startswith("libs/biskit/")]
    left = leftovers(addon, lines)
    if outside or left:
        raise Bad("the library twice: %s" % ", ".join(outside + left))
    if n == len(versions):
        return "kit %d (%s), the newest" % (n, " ".join(want))
    if newest:
        raise Bad("carries kit %d, the newest is %d: a release takes the newest (kit.py put %s)" % (n, len(versions), os.path.basename(addon)))
    return "kit %d (%s); the newest is %d" % (n, " ".join(want), len(versions))


def check_home(home=HOME, bisdev=None):
    versions, now = mine(home), today(home)
    if not versions or at(versions, len(versions)) != now:
        raise Bad("the kit's files are not in the book: run kit.py stamp")
    # bisdev keeps the old copies for the addons that have not moved yet
    bisdev = bisdev or os.path.join(os.path.dirname(home), "_bisdev")
    for f in now:
        old = os.path.join(bisdev, f[:-4], f)
        if os.path.isfile(old) and sha(read(old)) != now[f][0]:
            raise Bad("_bisdev/%s/%s differs from the kit's %s: the home is here, copy it there" % (f[:-4], f, f))
    return "kit %d, %d files in the book" % (len(versions), len(now))


def put(addon, want=None, home=HOME, main=None):
    p, lines, nl = toc(addon)
    b = block(lines)
    want = list(want or (b and b[1]) or [])
    if not want:
        raise Bad("%s is not on BiSKit yet: say which parts" % os.path.basename(addon))
    order = parts(home)
    names = []
    for part, _ in order:
        if part not in names:
            names.append(part)
    for w in want:
        if w not in names:
            raise Bad("no part '%s'; there are: %s" % (w, " ".join(names)))
        for x in NEED.get(w, ()):
            if x not in want:
                raise Bad("'%s' wants '%s' too" % (w, x))
    want = [x for x in names if x in want]
    n, words = stamp(home, main)
    files = [f for part, f in order if part in want]
    # what goes away must be what git has: nobody's work is lost
    folder = os.path.join(addon, "Libs", "BiSKit")
    gone = [os.path.join("Libs", "BiSKit", f) for f in (os.listdir(folder) if os.path.isdir(folder) else []) if f not in files]
    for d, _ in OLD:
        if os.path.isdir(os.path.join(addon, d)):
            gone += [os.path.join(d, f) for f in os.listdir(os.path.join(addon, d))]
    for g in gone:
        r = subprocess.run(["git", "-C", addon, "log", "-1", "--format=%h", "--", g], stdout=subprocess.PIPE, stderr=subprocess.DEVNULL)
        s = subprocess.run(["git", "-C", addon, "status", "--porcelain", "--", g], stdout=subprocess.PIPE, stderr=subprocess.DEVNULL)
        if r.returncode or not r.stdout.strip() or s.stdout.strip():
            raise Bad("%s is not in git as it stands: look at it first, nothing was touched" % g)
    if b:
        spot, rest = b[3], lines[:b[3]] + lines[b[4] + 1:]
    else:
        old = [i for i, l in enumerate(lines) if any(loads(l).lower().startswith(d.lower() + "/") for d, _ in OLD)]
        if not old:
            raise Bad("the TOC loads none of the old library lines: write '# BiSKit 0: look - ' and '%s' where the kit belongs" % END)
        spot, rest = old[0], [l for i, l in enumerate(lines) if i not in old]
    new = ["# BiSKit %d: %s - written by BiSTheme/dev/kit.py put, never by hand" % (n, " ".join(want))]
    new += ["Libs\\BiSKit\\" + f for f in files if f.endswith(".lua")] + [END]
    os.makedirs(folder, exist_ok=True)
    for f in files:
        with open(os.path.join(folder, f), "wb") as out:
            out.write(read(os.path.join(home, f)))
    for g in gone:
        os.remove(os.path.join(addon, g))
    for d, _ in OLD:
        if os.path.isdir(os.path.join(addon, d)):
            os.rmdir(os.path.join(addon, d))
    with open(p, "wb") as out:
        out.write(nl.join(rest[:spot] + new + rest[spot:]).encode("utf-8"))
    return "%s -> %s" % (words, check(addon, True, home))


def main(argv):
    try:
        sys.stdout.reconfigure(encoding="utf-8")
    except Exception:
        pass
    cmd, rest = (argv or [""])[0], [a for a in argv[1:] if not a.startswith("--")]
    beside = os.path.dirname(HOME)
    where = lambda a: a if os.path.isabs(a) else os.path.join(beside, a)
    try:
        if cmd == "put" and rest:
            print(put(where(rest[0]), rest[1:]))
        elif cmd == "check" and len(rest) == 1:
            if os.path.abspath(where(rest[0])) == HOME or rest[0] == "BiSTheme":
                print(check_home())
            else:
                print(check(where(rest[0]), "--newest" in argv) or "not on BiSKit yet")
        elif cmd == "stamp" and not rest:
            print(stamp()[1])
        elif cmd == "list" and not rest:
            order = parts()
            for part in dict.fromkeys(p for p, _ in order):
                print("%-8s %s" % (part, " ".join(f[:-4] for p, f in order if p == part)))
            for a in sorted(os.listdir(beside)):
                if a != "BiSTheme" and os.path.isfile(os.path.join(beside, a, a + ".toc")):
                    try:
                        print("%-14s %s" % (a, check(os.path.join(beside, a)) or "not on BiSKit yet"))
                    except Bad as e:
                        print("%-14s RED: %s" % (a, e))
        else:
            print(__doc__)
            return 2
    except Bad as e:
        print("kit: " + str(e))
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
