"""Draws the harpoon gun art (Settings "harpoonLook" = new).

    python3 tools/harpoon_art.py   (needs Pillow; writes into src/images/guns)

harpoongun-table-59-17.png  14 frames like every gun sheet: 1 loaded,
                            2-6 firing (recoil, flash, the reel spinning as
                            line pays out), 7 empty (reloading); 8-14 the
                            same flipped top to bottom (for aiming left).
                            Faces right; the barrel runs along row 8, which
                            the gun rotates around. The muzzle is 8 px in
                            from the right edge (muzzleInset in
                            gun_ammo_types.lua); a loaded harpoon's head
                            sticks out past it.
harpoongun.png              the HUD icon: the loaded frame, cropped.
harpoon.png                 the harpoon in flight: shaft, barbed head and
                            an eye for the line, with a white rim.
"""
import os
from PIL import Image

OUT = os.path.join(os.path.dirname(__file__), "..", "src", "images", "guns")
W, H, AXIS = 59, 17, 8
BLACK, WHITE, CLEAR = (0, 255), (255, 255), (0, 0)


class Canvas:
    def __init__(self, w, h):
        self.img = Image.new("LA", (w, h), CLEAR)
        self.dx = 0

    def px(self, x, y, c=BLACK):
        x += self.dx
        if 0 <= x < self.img.size[0] and 0 <= y < self.img.size[1]:
            self.img.putpixel((x, y), c)

    def hline(self, x1, x2, y, c=BLACK):
        for x in range(x1, x2 + 1):
            self.px(x, y, c)

    def vline(self, x, y1, y2, c=BLACK):
        for y in range(y1, y2 + 1):
            self.px(x, y, c)

    def box(self, x1, y1, x2, y2, fill=WHITE):
        for y in range(y1, y2 + 1):
            self.hline(x1, x2, y, fill)
        self.hline(x1, x2, y1)
        self.hline(x1, x2, y2)
        self.vline(x1, y1, y2)
        self.vline(x2, y1, y2)

    def rim(self):
        """a white pixel next to every black one, where it's clear"""
        w, h = self.img.size
        black = {(x, y) for x in range(w) for y in range(h) if self.img.getpixel((x, y)) == BLACK}
        for x, y in black:
            for dx in (-1, 0, 1):
                for dy in (-1, 0, 1):
                    p = (x + dx, y + dy)
                    if 0 <= p[0] < w and 0 <= p[1] < h and self.img.getpixel(p) == CLEAR:
                        self.img.putpixel(p, WHITE)


# the reel's spoke at each quarter turn
SPOKES = [
    [(-2, 0), (-1, 0), (1, 0), (2, 0)],
    [(-2, -2), (-1, -1), (1, 1), (2, 2)],
    [(0, -2), (0, -1), (0, 1), (0, 2)],
    [(2, -2), (1, -1), (-1, 1), (-2, 2)],
]


def gun_frame(loaded, recoil=0, spin=0, flash=False):
    c = Canvas(W, H)
    c.dx = -recoil
    # shoulder stock: a wedge behind the body
    for y in range(6, 13):
        left = 13 + abs(y - 9) // 2
        c.hline(left, 23, y, WHITE)
        c.px(left, y)
    c.hline(14, 23, 6)
    c.hline(15, 23, 12)
    c.vline(16, 8, 10)                 # butt plate line
    # the body / barrel
    c.box(22, 6, 49, 10)
    c.vline(28, 6, 10)                 # bands round the barrel
    c.vline(45, 6, 10)
    c.hline(23, 27, 8)                 # a seam along the body
    # muzzle: a flared black collar
    c.box(49, 5, 51, 11, BLACK)
    # pistol grip and trigger guard
    for i, y in enumerate(range(11, 17)):
        c.hline(26 - i // 2, 29 - i // 2, y)
    c.px(31, 11)
    c.px(31, 12)
    c.hline(31, 34, 13)
    c.px(34, 12)
    c.px(32, 11)                       # the trigger
    # the line reel under the barrel, and the line running to the muzzle
    cx, cy = 39, 13
    for y in range(cy - 3, cy + 4):
        for x in range(cx - 3, cx + 4):
            d = (x - cx) ** 2 + (y - cy) ** 2
            if d <= 10:
                c.px(x, y, WHITE)
            if 6 <= d <= 12:
                c.px(x, y)
    c.px(cx, cy)
    for sx, sy in SPOKES[spin % 4]:
        c.px(cx + sx, cy + sy)
    for x in range(43, 49, 2):
        c.px(x, 11)                    # the line, dotted along the underside
    # a loaded harpoon: the shaft down the bore, the barbed head out front
    if loaded:
        c.hline(30, 52, AXIS)
        for i in range(6):             # head: a solid wedge to the point
            c.vline(52 + i, AXIS - (5 - i) // 2 - 1 + (1 if i == 5 else 0), AXIS + (5 - i) // 2 + 1 - (1 if i == 5 else 0))
        c.px(51, AXIS - 3)             # barbs
        c.px(51, AXIS + 3)
    if flash:
        c.dx = 0
        for x, y in [(53, AXIS), (55, AXIS), (57, AXIS), (53, AXIS - 3), (54, AXIS - 4), (53, AXIS + 3), (54, AXIS + 4)]:
            c.px(x, y)
    return c.img


def harpoon():
    """the harpoon in flight, pointing right: 20x9 with its white rim"""
    c = Canvas(20, 9)
    a = 4
    c.box(1, a - 1, 3, a + 1, CLEAR)   # the eye the line is tied to
    c.hline(4, 13, a)                  # shaft
    for i in range(5):                 # head
        top, bottom = a - (4 - i) // 2 - 1, a + (4 - i) // 2 + 1
        if i == 4:
            top, bottom = a, a
        c.vline(13 + i, top, bottom)
    c.px(12, a - 3)                    # barbs
    c.px(12, a + 3)
    c.px(11, a - 3)
    c.px(11, a + 3)
    c.rim()
    return c.img


def main():
    frames = [
        gun_frame(True),
        gun_frame(False, recoil=2, spin=1, flash=True),
        gun_frame(False, recoil=1, spin=2),
        gun_frame(False, spin=3),
        gun_frame(False, spin=0),
        gun_frame(False, spin=1),
        gun_frame(False, spin=2),
    ]
    frames += [f.transpose(Image.FLIP_TOP_BOTTOM) for f in frames]
    sheet = Image.new("LA", (W * len(frames), H), CLEAR)
    for i, f in enumerate(frames):
        sheet.paste(f, (i * W, 0))
    sheet.save(os.path.join(OUT, "harpoongun-table-%d-%d.png" % (W, H)))
    icon = frames[0].crop(frames[0].getbbox())
    icon.save(os.path.join(OUT, "harpoongun.png"))
    harpoon().save(os.path.join(OUT, "harpoon.png"))


if __name__ == "__main__":
    main()
