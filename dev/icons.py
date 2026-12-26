"""THE FAMILY'S ICONS: every addon is a device, each in the same look (26 Dec 2026; Arn picked "4", the sleek phone: black glass, a purple edge, a
violet night, a gold >; "make them for all Apple devices", "all no background").

    python BiSTheme/dev/icons.py <folder with the paintings osicon-*.png> [Addon ...]      from the folder the addons stand in; no name = all of DEVICES
    python BiSTheme/dev/icons.py <folder> --masters <out>                                  every device, reserved ones too, 1024 dots, nothing behind it

Writes <Addon>/Media/: the icon (64: the addon list, the phone's store, the options), a big one where an addon shows it big (128), the minimap's (32:
all of the device inside the round hole). See-through: what is clear keeps the colour of the edge, so no dark line shows when the game makes it smaller.
The paintings are not in any repo (BiSShell/dev/art, made by its dev/imagegen.py; the prompts lie beside them). New files = a full start of the game.
"""
import os
import sys

from PIL import Image, ImageChops, ImageFilter

EDGE, LINE = (96, 52, 150), (198, 150, 255)
#          the painting   the files (64, 128, 32)
DEVICES = {
    "BiSTools": ("sleek", "OS", "OSBig", "OSMini"),                       # the phone, BiS>OS
    "BiSShell": ("laptop", "Icon", None, "IconMini"),
    "BiSMemories": ("headset", "Icon", None, "IconMini"),
    "BiSHealing": ("tablet:role-healer", "Icon", None, "IconMini"),       # a tablet on its side; a sign on its screen instead of the >
}
# THE SIGNS on Healing's tablet (Arn: "make it for every spec and every role tank healing and dps"): the spec icons Forever's own talent window shows (TraitNodeGroupDisplayInfo -> SkillLine's
# icon), repainted on sheets, cut out here. A sheet = (its background, how many a row, what stands where). The number = the game's order, left to right: Healing's Spec.lua reads the same.
SIGNS = {
    "m": ("magenta", 3, "hunter-1 hunter-3 shaman-3 druid-3 druid-2 warlock-1 rogue-3 role-healer priest-1"),
    "a": ("green", 3, "warrior-1 warrior-2 warrior-3 paladin-1 paladin-2 paladin-3 hunter-2 rogue-2 mage-2"),
    "b": ("green", 3, "priest-2 priest-3 shaman-1 shaman-2 mage-1 mage-3 warlock-2 warlock-3 druid-1"),
    "c": ("green", 2, "role-tank role-damage"),
}
SAME = {"rogue-1": "warrior-1"}                                             # the game shows one icon for both
SCREEN = (74, 189, 949, 837)                                               # the empty tablet's screen in its painting
RESERVED = ("tablet", "watch", "desktop", "tv", "headphones", "speaker")   # painted, waiting for an addon


def sign(folder, name):
    """one sign, cut out of its sheet"""
    name = SAME.get(name, name)
    for key, (ground, n, names) in SIGNS.items():
        if name in names.split():
            at = names.split().index(name)
            sheet = Image.open(os.path.join(folder, "signs-%s.png" % key)).convert("RGB")
            c = sheet.width // n
            r, g, b = sheet.crop((at % n * c, at // n * c, (at % n + 1) * c, (at // n + 1) * c)).split()
            lead = ImageChops.subtract(g, ImageChops.lighter(r, b)) if ground == "green" else ImageChops.subtract(ImageChops.darker(r, b), g)
            alpha = lead.point(lambda v: 255 if v < 30 else 0 if v > 110 else int(255 * (110 - v) / 80))
            if ground == "green":                                           # what of the background shines through the edge, taken off
                g = ImageChops.darker(g, ImageChops.lighter(r, b).point(lambda v: min(255, v + 30)))
            else:
                top = g.point(lambda v: min(255, v + 60))
                spill = lead.point(lambda v: 255 if v >= 30 else 0)
                r, b = Image.composite(ImageChops.darker(r, top), r, spill), Image.composite(ImageChops.darker(b, top), b, spill)
            im = Image.merge("RGBA", (r, g, b, alpha))
            return im.crop(alpha.point(lambda v: 255 if v > 60 else 0).getbbox())
    raise KeyError(name)


def tablet(folder, name, room=0.93):
    """Healing's tablet with a sign on its screen, a soft light of the sign's own colour behind it"""
    im = Image.open(os.path.join(folder, "osicon-tabletempty.png")).convert("RGBA")
    s, (x0, y0, x1, y1) = sign(folder, name), SCREEN
    k = min((y1 - y0) * room / s.height, (x1 - x0) * room / s.width)
    s = s.resize((round(s.width * k), round(s.height * k)), Image.LANCZOS)
    layer = Image.new("RGBA", im.size, (0, 0, 0, 0))
    layer.paste(s, ((x0 + x1 - s.width) // 2, (y0 + y1 - s.height) // 2))
    glow = layer.convert("RGBa").filter(ImageFilter.GaussianBlur(46)).convert("RGBA")
    inside = Image.new("L", im.size, 0)
    inside.paste(255, SCREEN)
    glow.putalpha(ImageChops.multiply(glow.getchannel("A").point(lambda v: min(255, int(v * 1.3))), inside))
    im.alpha_composite(glow)
    im.alpha_composite(layer)
    return im


def device(folder, key):
    """the painting cut to what is painted, in the middle of a square"""
    if key.startswith("tablet:"):
        im = tablet(folder, key[7:])
    else:
        im = Image.open(os.path.join(folder, "osicon-%s.png" % key)).convert("RGBA")
    im = im.crop(im.getchannel("A").point(lambda v: 255 if v > 40 else 0).getbbox())
    n = max(im.size)
    out = Image.new("RGBA", (n, n), (0, 0, 0, 0))
    out.paste(im, ((n - im.width) // 2, (n - im.height) // 2))
    return out


def reach(im):
    """how far its farthest dot stands from the middle, 1 = the edge of the square"""
    a = im.getchannel("A").resize((128, 128))
    px, far = a.load(), 0
    for y in range(128):
        for x in range(128):
            if px[x, y] > 60:
                far = max(far, ((x - 63.5) ** 2 + (y - 63.5) ** 2) ** 0.5 / 64)
    return far


def small(im, n, room=1.0):
    k = max(1, round(n * room))
    s = im.convert("RGBa").resize((k, k), Image.LANCZOS).convert("RGBA")
    out = Image.new("RGBA", (n, n), EDGE + (0,))
    out.paste(s, ((n - k) // 2, (n - k) // 2))
    px = out.load()
    for y in range(n):
        for x in range(n):
            if px[x, y][3] < 4:
                px[x, y] = EDGE + (0,)
    return out


def lined(im, wide=0.045):
    """a bright line round the device: at 17 dots, on the button's dark ground, its shape is all one can tell"""
    n, m = 512, round(512 * wide)
    a = Image.new("RGBA", (n + 2 * m, n + 2 * m), (0, 0, 0, 0))
    a.paste(im.resize((n, n), Image.LANCZOS), (m, m))
    shape = a.getchannel("A").point(lambda v: 255 if v > 90 else 0)
    out = Image.new("RGBA", a.size, LINE + (0,))
    out.putalpha(shape.filter(ImageFilter.MaxFilter(2 * m + 1)).filter(ImageFilter.GaussianBlur(1.5)))
    out.alpha_composite(a)
    return out


def tga(im, path):
    with open(path, "wb") as f:
        f.write(bytes([0, 0, 2, 0, 0, 0, 0, 0, 0, 0, 0, 0]) + im.width.to_bytes(2, "little") + im.height.to_bytes(2, "little") + bytes([32, 0x28]) + im.tobytes("raw", "BGRA"))


if __name__ == "__main__":
    src, rest = sys.argv[1], sys.argv[2:]
    if rest[:1] == ["--masters"]:
        os.makedirs(rest[1], exist_ok=True)
        signs = [n for s in SIGNS.values() for n in s[2].split()] + list(SAME)
        for key in ["sleek", "laptop", "headset", "tabletwide"] + list(RESERVED) + ["tablet:" + n for n in signs]:
            device(src, key).resize((1024, 1024), Image.LANCZOS).save(os.path.join(rest[1], key.replace(":", "-") + ".png"))
            print(key)
        sys.exit()
    for addon in rest or DEVICES:
        key, icon, big, mini = DEVICES[addon]
        im, media = device(src, key), os.path.join(addon, "Media")
        os.makedirs(media, exist_ok=True)
        tga(small(im, 64), os.path.join(media, icon + ".tga"))
        if big:
            tga(small(im, 128), os.path.join(media, big + ".tga"))
        im = lined(im)
        tga(small(im, 32, min(1, 1.02 / reach(im))), os.path.join(media, mini + ".tga"))
        print(addon, key, "reach %.2f" % reach(im))
        if addon == "BiSHealing":                                          # one a spec, for the minimap button
            os.makedirs(os.path.join(media, "Spec"), exist_ok=True)
            for name in [n for s in SIGNS.values() for n in s[2].split()] + list(SAME):
                if not name.startswith("role-"):
                    im = lined(device(src, "tablet:" + name))
                    tga(small(im, 32, min(1, 1.02 / reach(im))), os.path.join(media, "Spec", name + ".tga"))
