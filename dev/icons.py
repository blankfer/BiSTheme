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

from PIL import Image, ImageFilter

EDGE, LINE = (96, 52, 150), (198, 150, 255)
#          the painting   the files (64, 128, 32)
DEVICES = {
    "BiSTools": ("sleek", "OS", "OSBig", "OSMini"),                       # the phone, BiS>OS
    "BiSShell": ("laptop", "Icon", None, "IconMini"),
    "BiSMemories": ("headset", "Icon", None, "IconMini"),
    "BiSHealing": ("tabletwide", "Icon", None, "IconMini"),               # a tablet on its side
}
RESERVED = ("tablet", "watch", "desktop", "tv", "headphones", "speaker")   # painted, waiting for an addon


def device(folder, key):
    """the painting cut to what is painted, in the middle of a square"""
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
        for key in [d[0] for d in DEVICES.values()] + list(RESERVED):
            device(src, key).resize((1024, 1024), Image.LANCZOS).save(os.path.join(rest[1], key + ".png"))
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
