#!/usr/bin/env python3
"""dev/kit_tests.py - dev/kit.py against a pretend kit and a pretend addon in a temp folder (check.sh runs it with the kit's own check)."""
import os
import shutil
import stat
import subprocess
import sys
import tempfile

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
sys.dont_write_bytecode = True
import kit  # noqa: E402

n, bad = 0, []


def ok(cond, what):
    global n
    n += 1
    if not cond:
        bad.append(what)
        print("FAIL " + what)


def refuses(words, what, fn, *a, **k):
    try:
        got = fn(*a, **k)
        ok(False, "%s: refused (it said '%s')" % (what, got))
    except kit.Bad as e:
        ok(words in str(e), "%s: says '%s' (it said '%s')" % (what, words, e))


def put(path, text):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path, "wb") as f:
        f.write(text.encode("utf-8"))


def lib(name, m, words=""):
    return "local T = BiSTheme\nlocal MINOR = %d\n-- %s %s\n" % (m, name, words)


def git(where, *a):
    subprocess.run(["git", "-C", where, "-c", "user.name=t", "-c", "user.email=t@t", "-c", "core.autocrlf=false"] + list(a), check=True, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)


top = tempfile.mkdtemp(prefix="kit")
try:
    home, addon = os.path.join(top, "BiSTheme"), os.path.join(top, "Toy")
    LIST = "# words\nlook Console.lua\nmotion Motion.lua\npad Pad.lua\nscene Scene.lua\nphone Deck.lua\ntalk LibBiSComm-1.0.lua\n"
    put(home + "/kit.txt", LIST)
    for f in ("Console", "Motion", "Pad", "Scene", "Deck"):
        put(home + "/%s.lua" % f, lib(f, 1))
    put(home + "/LibBiSComm-1.0.lua", 'local MAJOR, MINOR = "LibBiSComm-1.0", 22\n')
    TOC = "## Title: Toy\r\n\r\nLibs\\BiSTheme\\Console.lua\r\nLibs\\LibBiSComm-1.0\\LibBiSComm-1.0.lua\r\nLibs\\LibStub\\LibStub.lua\r\n\r\nCore.lua\r\n"
    put(addon + "/Toy.toc", TOC)
    put(addon + "/Libs/BiSTheme/Console.lua", lib("Console", 1))
    put(addon + "/Libs/LibBiSComm-1.0/LibBiSComm-1.0.lua", "old")
    put(addon + "/Libs/LibStub/LibStub.lua", "theirs")
    git(top, "init", "-q", addon)
    toc = lambda: open(addon + "/Toy.toc", "rb").read().decode()

    # moving over
    ok(kit.check(addon, home=home) is None, "an addon on the old copies is not on BiSKit, and not red")
    refuses("say which parts", "the first time without parts", kit.put, addon, None, home, [])
    refuses("no part 'lok'", "a part nobody has", kit.put, addon, ["lok"], home, [])
    refuses("'phone' wants 'look'", "the phone without the look", kit.put, addon, ["phone"], home, [])
    refuses("not in git as it stands", "old copies git has never seen are not thrown away", kit.put, addon, ["look", "talk"], home, [])
    ok(toc() == TOC and os.path.isfile(addon + "/Libs/BiSTheme/Console.lua") and not os.path.isdir(addon + "/Libs/BiSKit"), "and nothing was touched")
    git(addon, "add", "-A"), git(addon, "commit", "-qm", "x")
    ok("the newest" in kit.put(addon, ["talk", "look"], home, []), "moved over")
    ok(toc() == TOC.replace("Libs\\BiSTheme\\Console.lua\r\nLibs\\LibBiSComm-1.0\\LibBiSComm-1.0.lua\r\n",
       "# BiSKit 1: look talk - written by BiSTheme/dev/kit.py put, never by hand\r\nLibs\\BiSKit\\Console.lua\r\nLibs\\BiSKit\\LibBiSComm-1.0.lua\r\n# BiSKit end\r\n"),
       "the TOC: the block where the old lines stood, the rest letter for letter")
    ok(sorted(os.listdir(addon + "/Libs")) == ["BiSKit", "LibStub"], "the old folders are gone, somebody else's library is not")
    git(addon, "add", "-A"), git(addon, "commit", "-qm", "kit 1")

    # touched, half, twice
    c = addon + "/Libs/BiSKit/Console.lua"
    put(c, lib("Console", 1, "by hand"))
    refuses("is not the one of kit 1", "a copy edited by hand", kit.check, addon, home=home)
    put(c, lib("Console", 1).replace("\n", "\r\n"))
    ok(kit.check(addon, home=home), "line ends are not a change")
    os.remove(c)
    refuses("Console.lua", "a file missing on disk", kit.check, addon, home=home)
    put(c, lib("Console", 1))
    put(addon + "/Libs/BiSKit/Extra.lua", "x")
    refuses("Extra.lua", "a file too many", kit.check, addon, home=home)
    os.remove(addon + "/Libs/BiSKit/Extra.lua")
    good = toc()
    put(addon + "/Toy.toc", good.replace("Libs\\BiSKit\\LibBiSComm-1.0.lua\r\n", ""))
    refuses("LibBiSComm-1.0.lua", "a line missing in the block", kit.check, addon, home=home)
    put(addon + "/Toy.toc", good + "Libs\\BiSTheme\\Console.lua\r\n")
    refuses("the library twice", "the old line still there", kit.check, addon, home=home)
    put(addon + "/Toy.toc", good + "Libs\\BiSKit\\Console.lua\r\n")
    refuses("the library twice", "a kit line outside the block", kit.check, addon, home=home)
    put(addon + "/Toy.toc", good.replace("# BiSKit end\r\n", ""))
    refuses("broken", "a block without its end", kit.check, addon, home=home)
    put(addon + "/Toy.toc", good.replace("BiSKit 1:", "BiSKit 9:"))
    refuses("BiSTheme goes to main first", "a kit this home has never heard of", kit.check, addon, home=home)
    put(addon + "/Toy.toc", good)

    # the kit moves on: kit 1 stands on main now
    main1 = kit.mine(home)
    put(home + "/Console.lua", lib("Console", 1, "new words"))
    refuses("its MINOR is still 1", "a change without a higher MINOR", kit.stamp, home, main1)
    refuses("not in the book", "the home itself: a file the book does not know", kit.check_home, home)
    put(home + "/Console.lua", lib("Console", 2, "new words"))
    ok(kit.stamp(home, main1)[0] == 2, "a change after main = the next kit")
    ok(kit.check(addon, home=home) == "kit 1 (look talk); the newest is 2", "AN ADDON THAT IS ONLY BEHIND IS NOT RED: it says so")
    refuses("a release takes the newest", "a release of it is refused", kit.check, addon, True, home=home)
    put(home + "/Console.lua", lib("Console", 2, "newer words"))
    ok(kit.stamp(home, main1)[0] == 2 and len(kit.mine(home)) == 2, "the same kit is written again while it is not on main")
    put(home + "/kit.txt", LIST + "look Brandnew.lua\n")
    put(home + "/Brandnew.lua", lib("Brandnew", 1))
    ok("kit 2" in kit.put(addon, None, home, main1) and os.path.isfile(addon + "/Libs/BiSKit/Brandnew.lua") and "Brandnew.lua" in toc(), "a new file of a part comes by itself")
    git(addon, "add", "-A"), git(addon, "commit", "-qm", "kit 2")
    put(home + "/kit.txt", LIST)
    ok(kit.stamp(home, kit.mine(home))[0] == 3 and "- Brandnew.lua" in open(home + "/kit-history.txt").read(), "a file taken out = the next kit, and the book says so")
    ok("kit 2" in kit.check(addon, home=home), "who carries it still is whole")
    kit.put(addon, None, home, kit.mine(home))
    ok(not os.path.isfile(addon + "/Libs/BiSKit/Brandnew.lua") and "Brandnew" not in toc(), "and loses it with the next put")
    refuses("bring main in first", "a folder behind main stamps nothing", kit.stamp, home, kit.mine(home) + [{"n": 4, "day": "2026-01-01", "change": {}}])
    other = kit.mine(home)
    other[0]["change"].pop("Pad.lua")
    refuses("tells it differently", "two stories about one kit", kit.stamp, home, other)
    refuses("is not a line of the book", "a merge left half done in the book", kit.book, "== 1 2026-01-01\n<<<<<<< HEAD\n")
    refuses("comes after kit 1", "a kit left out", kit.book, "== 1 2026-01-01\n== 3 2026-01-01\n")

    # A FONT GOES ALONG (26 Dec 2026): beside the code, byte for byte, no line in the TOC, no MINOR
    os.remove(home + "/Brandnew.lua")
    git(addon, "add", "-A"), git(addon, "commit", "-qm", "kit 3")
    face, carried = b"\x00\x01\r\n\xff\x80glyphs\r\n", addon + "/Libs/BiSKit/Face.ttf"
    put(home + "/kit.txt", LIST + "look Face.ttf\nlook Face.txt\n")
    put(home + "/Face.txt", "whose it is\n")
    with open(home + "/Face.ttf", "wb") as f:
        f.write(face)
    before = kit.mine(home)
    ok("kit 4" in kit.put(addon, None, home, before) and open(carried, "rb").read() == face, "the font is carried byte for byte, also where it looks like the end of a line")
    ok("Face" not in toc() and "newest" in kit.check(addon, home=home), "and has no line in the TOC")
    ok(" 0 look Face.ttf" in open(home + "/kit-history.txt").read(), "it stands in the book")
    with open(carried, "wb") as f:
        f.write(face.replace(b"\r\n", b"\n"))
    refuses("Face.ttf is not the one", "a font spoiled on the way", kit.check, addon, home=home)
    os.remove(carried)
    refuses("Face.ttf", "a font left out", kit.check, addon, home=home)
    kit.put(addon, None, home, before)
    git(addon, "add", "-A"), git(addon, "commit", "-qm", "kit 4")
    with open(home + "/Face.ttf", "wb") as f:
        f.write(b"other")
    ok("kit 5" in kit.put(addon, None, home, kit.mine(home)) and open(carried, "rb").read() == b"other", "another font: a new kit by itself")
    put(home + "/kit.txt", LIST + "look Face.exe\n")
    refuses("want '<part>", "not just any file", kit.parts, home)
    put(home + "/kit.txt", LIST)
    kit.stamp(home, kit.mine(home))

    # the home and bisdev's old copies
    ok("6 files" in kit.check_home(home, top + "/_bisdev"), "the home is whole without bisdev beside it")
    put(top + "/_bisdev/LibBiSComm-1.0/LibBiSComm-1.0.lua", "drifted")
    refuses("the home is here", "bisdev's old copy went its own way", kit.check_home, home, top + "/_bisdev")
finally:
    def again(fn, path, _):
        os.chmod(path, stat.S_IWRITE)
        fn(path)
    shutil.rmtree(top, onerror=again)
print("%s (%d checks)" % ("== kit ok" if not bad else "== KIT: %d FAILED" % len(bad), n))
sys.exit(1 if bad else 0)
