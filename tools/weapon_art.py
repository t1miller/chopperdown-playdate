"""Draws the new gun and projectile art (Settings "weaponLook" = new).

    python3 tools/weapon_art.py        (needs Pillow; writes into src/images/guns)
    python3 tools/weapon_art.py lua    (also prints the GUN_TYPE look values)

Every gun except the harpoon (tools/harpoon_art.py) gets:

<gun>-new-table-W-H.png   14 frames like every gun sheet: 1 loaded/ready,
                          2-6 firing (recoil, muzzle flash, a spent case
                          or the back-blast, smoke), 7 empty/reloading;
                          8-14 the same flipped top to bottom (aiming left).
                          Faces right. The barrel runs along the middle row
                          and the sheet is laid out round the middle of the
                          art, so the gun turns round its own middle (the
                          flash and back-blast make it lopsided: each gun's
                          xOffset/yOffset make up the difference, and its
                          muzzleInset is how far in from the right edge the
                          barrel ends). `lua` prints those numbers.
<gun>-new.png             the HUD icon: the loaded frame without its rim,
                          cropped (to 15 px tall at most).

and the shots:

rocket-new-table-33-33.png   the RPG's rocket at 72 headings (5 degrees
                             apart, 0 = right, clockwise) x 3 flickers of
                             its exhaust flame: frame = heading * 3 + flicker + 1.
abomb-new-table-27-27.png    the a-bomb (fat body, box tail fins) at 72
                             headings x 2 (its nose light blinks).
grenade-new-table-17-17.png  a frag grenade at 16 tumbling angles, then the
                             same 16 lit up (it flashes as the fuse runs out).
puff-new-table-16-16.png     trail puffs: 1-8 a puff of exhaust (a hot white
                             flash, swelling grey, thinning out), 9-11 a spark.

The shots are drawn already turned (no sprite rotation in the game): each
pixel samples the shape at its own rotated position, so the 1 px white rim
is the same at every angle.
"""
import math
import os
import sys
from PIL import Image

OUT = os.path.join(os.path.dirname(__file__), "..", "src", "images", "guns")
BLACK, WHITE, CLEAR = (0, 255), (255, 255), (0, 0)
ICON_MAX_H = 15   # the HUD is 16 px tall
B, W_, S = "b", "w", "s"   # black, white, smoke (black that gets no white rim)
CHARS = {"#": B, "o": W_, ":": S}


# ------------------------------------------------------------------ frames

class Frame:
    """pixels in design coordinates: (0, 0) is the gun's old pivot, row 0
    the barrel's axis"""

    def __init__(self):
        self.px = {}

    def stamp(self, art, x0, y0, outline=False):
        """art: rows of '#' black, 'o' white, ':' smoke, anything else clear;
        its top-left at (x0, y0). outline: first paint white round its black
        (to stand it in front of what's already drawn)"""
        cells = {}
        for y, row in enumerate(art):
            for x, ch in enumerate(row):
                if ch in CHARS:
                    cells[(x0 + x, y0 + y)] = CHARS[ch]
        if outline:
            for (x, y), c in cells.items():
                if c == B:
                    for dx in (-1, 0, 1):
                        for dy in (-1, 0, 1):
                            p = (x + dx, y + dy)
                            if p not in cells:
                                self.px[p] = W_
        self.px.update(cells)

    def put(self, x, y, c=B):
        self.px[(x, y)] = c

    def rect(self, x1, y1, x2, y2, c=B):
        for y in range(y1, y2 + 1):
            for x in range(x1, x2 + 1):
                self.px[(x, y)] = c

    def box(self, x1, y1, x2, y2, fill=W_):
        """a black outline, filled"""
        self.rect(x1, y1, x2, y2, B)
        if x2 - x1 > 1 and y2 - y1 > 1:
            self.rect(x1 + 1, y1 + 1, x2 - 1, y2 - 1, fill)

    def line(self, x1, y1, x2, y2, c=B):
        n = max(abs(x2 - x1), abs(y2 - y1), 1)
        for i in range(n + 1):
            self.px[(round(x1 + (x2 - x1) * i / n), round(y1 + (y2 - y1) * i / n))] = c

    def disc(self, cx, cy, r, c=B, pattern=None):
        """pattern(x, y) -> colour or None, for dithered fills"""
        for y in range(math.floor(cy - r), math.ceil(cy + r) + 1):
            for x in range(math.floor(cx - r), math.ceil(cx + r) + 1):
                if (x - cx) ** 2 + (y - cy) ** 2 <= r * r:
                    col = pattern(x, y) if pattern else c
                    if col:
                        self.px[(x, y)] = col

    def over(self, other):
        """draws another frame in front, with a white edge round it"""
        for (x, y), c in other.px.items():
            if c == B:
                for dx in (-1, 0, 1):
                    for dy in (-1, 0, 1):
                        p = (x + dx, y + dy)
                        if p not in other.px:
                            self.px[p] = W_
        self.px.update(other.px)

    def shifted(self, dx):
        f = Frame()
        f.px = {(x + dx, y): c for (x, y), c in self.px.items()}
        return f

    def bbox(self):
        xs = [x for x, _ in self.px]
        ys = [y for _, y in self.px]
        # (+1 all round for the rim)
        return min(xs) - 1, min(ys) - 1, max(xs) + 1, max(ys) + 1

    def render(self, left, top, w, h, rim=True):
        img = Image.new("LA", (w, h), CLEAR)
        for (x, y), c in self.px.items():
            img.putpixel((x - left, y - top), WHITE if c == W_ else BLACK)
        if not rim:
            return img
        # the rim: white next to every black pixel (not smoke), where clear
        for (x, y), c in self.px.items():
            if c != B:
                continue
            for dx in (-1, 0, 1):
                for dy in (-1, 0, 1):
                    p = (x + dx, y + dy)
                    if p not in self.px:
                        img.putpixel((p[0] - left, p[1] - top), WHITE)
        return img


def gun_sheet(name, frames, tip):
    """lays the 7 frames out round the middle of the art and writes the
    sheet and the icon. tip: design x of the barrel's end (shots start just
    past it). Returns the numbers GUN_TYPE needs."""
    boxes = [f.bbox() for f in frames]
    left = min(b[0] for b in boxes)
    right = max(b[2] for b in boxes)
    reach = max(max(-b[1], b[3]) for b in boxes)
    w, h = right - left + 1, reach * 2 + 1
    imgs = [f.render(left, -reach, w, h) for f in frames]
    imgs += [i.transpose(Image.FLIP_TOP_BOTTOM) for i in imgs]
    sheet = Image.new("LA", (w * len(imgs), h), CLEAR)
    for i, img in enumerate(imgs):
        sheet.paste(img, (i * w, 0))
    sheet.save(os.path.join(OUT, "%s-new-table-%d-%d.png" % (name, w, h)))
    # the HUD icon: no rim (the HUD's black), at most 15 px tall
    icon = frames[0].render(left, -reach, w, h, rim=False)
    l, t, r, b = icon.getbbox()
    if b - t > ICON_MAX_H:
        t, b = reach - ICON_MAX_H // 2, reach + ICON_MAX_H // 2 + 1
    icon.crop((l, t, r, b)).save(os.path.join(OUT, "%s-new.png" % name))
    # the sheet turns round its middle, at design x `center`
    center = left + w / 2
    muzzle = tip + 1 - center          # the barrel's end, from the middle
    return {"name": name, "size": (w, h), "shift": center, "muzzleInset": w / 2 - muzzle}


# ----------------------------------------------------------- muzzle flashes
# each is stamped with its middle row on the axis and its left column just
# past the barrel's end

FLASH_BIG = [
    "...#.....",
    "..#o#..#.",
    "##ooo##o#",
    "#oooooooo#",
    "##ooo##o#",
    "..#o#..#.",
    "...#.....",
]
FLASH_MID = [
    "..#....",
    "##o##.#",
    "ooooooo#",
    "##o##.#",
    "..#....",
]
FLASH_SMALL = [
    ".#..",
    "#oo#",
    ".#..",
]
FLASH_WIDE = [   # the shotgun's: a broad fan of fire
    "....#..#.",
    "..#..#o#.",
    "...#oo#.#",
    "##ooooo#o#",
    "#oooooooooo#",
    "##ooooo#o#",
    "...#oo#.#",
    "..#..#o#.",
    "....#..#.",
]
WISP = [
    [".:.:", ":.:.", ".:.:"],
    ["..:.:", ".:.:.", "..:.."],
    ["...:.", "..:..", "....."],
]
BAYER = [[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]


def flash(f, art, tip, dy=0):
    f.stamp(art, tip + 1, dy - len(art) // 2)


def wisp(f, k, tip, dy=0):
    f.stamp(WISP[k], tip + 1 + k, dy - 1 - k)


def case(f, x, y):
    """a spent case flying out"""
    f.rect(x, y, x + 1, y)


def recoiled(k, kick):
    """how far back the gun is in firing frame k (0-based): kick px on the
    shot, easing back"""
    return max(0, kick - (k - 1)) if k >= 1 else 0


# ----------------------------------------------------------------- the guns
# (x, y): x along the barrel from the old sheet's pivot, y down from the
# barrel's axis. Each gun draws its body shifted back by its recoil.

def machinegun():
    def body(x):
        f = Frame()
        R = lambda x1, y1, x2, y2, c=B: f.rect(x1 + x, y1, x2 + x, y2, c)
        R(-9, -1, -5, 1)                      # stock
        R(-9, 2, -7, 2)
        R(-9, 3, -9, 3)
        R(-8, 0, -6, 0, W_)                   # (a cheek line)
        R(-4, -2, 3, 1)                       # receiver
        R(-3, -4, 2, -4)                      # carry handle
        R(-3, -3, -3, -3)
        R(2, -3, 2, -3)
        R(0, -1, 2, -1, W_)                   # ejection port
        R(-4, 2, -2, 3)                       # grip
        R(-5, 4, -3, 5)
        R(0, 2, 2, 4)                         # magazine, curving forward
        R(1, 5, 3, 6)
        R(4, -1, 10, 1)                       # handguard
        for xx in (5, 7, 9):
            R(xx, 0, xx, 0, W_)
        R(10, -3, 10, -2)                     # front sight
        R(11, 0, 12, 0)                       # barrel
        R(13, -1, 14, -1)                     # flash hider
        R(13, 0, 13, 0)
        R(13, 1, 14, 1)
        return f
    frames = []
    for k in range(7):
        r = recoiled(k, 2)
        f = body(-r)
        tip = 14 - r
        if k == 1:
            flash(f, FLASH_BIG, tip)
            case(f, 4, -3)
        elif k == 2:
            flash(f, FLASH_SMALL, tip)
            case(f, 3, -6)
        elif k == 3:
            wisp(f, 0, tip)
            case(f, 0, -7)
        elif k == 4:
            wisp(f, 1, tip)
            case(f, -3, -6)
        elif k == 5:
            wisp(f, 2, tip)
        frames.append(f)
    return gun_sheet("machinegun", frames, 14)


def one_uzi(x, y):
    """an uzi with its barrel's end at (x, y)"""
    f = Frame()
    R = lambda x1, y1, x2, y2, c=B: f.rect(x1 + x, y1 + y, x2 + x, y2 + y, c)
    R(-11, -1, -2, 1)                         # body
    R(-10, -2, -10, -2)                       # sights
    R(-3, -2, -3, -2)
    R(-1, 0, 0, 0)                            # barrel
    R(-9, 0, -8, 0, W_)                       # (cocking slot)
    R(-7, 2, -5, 6)                           # grip and magazine
    R(-4, 2, -2, 2)                           # trigger guard
    R(-2, 3, -2, 3)
    return f


def uzi():
    # two of them: the far one higher and further back, the near one lower
    # (shots come out of each in turn, 2 px either side of the axis)
    frames = []
    for k in range(7):
        near_r = 1 if k == 1 else 0
        far_r = 1 if k == 2 else 0
        f = one_uzi(3 - far_r, -2)
        f.over(one_uzi(6 - near_r, 2))
        if k == 1:
            flash(f, FLASH_MID, 6 - near_r, 2)
            flash(f, FLASH_SMALL, 3 - far_r, -2)
            case(f, -2, -5)
        elif k == 2:
            flash(f, FLASH_SMALL, 6 - near_r, 2)
            flash(f, FLASH_MID, 3 - far_r, -2)
            case(f, -5, -7)
        elif k == 3:
            wisp(f, 0, 6, 2)
            case(f, -8, -6)
        elif k == 4:
            wisp(f, 1, 6, 2)
        frames.append(f)
    return gun_sheet("uzi", frames, 6)


def shotgun():
    def body(x, pump):
        f = Frame()
        R = lambda x1, y1, x2, y2, c=B: f.rect(x1 + x, y1, x2 + x, y2, c)
        # stock, tapering to the wrist
        R(-16, -2, -13, 3)
        R(-12, -2, -9, 2)
        R(-8, -1, -6, 1)
        R(-15, -1, -10, -1, W_)               # (grain)
        R(-13, 1, -11, 1, W_)
        R(-5, -2, 1, 1)                       # receiver
        R(-4, -3, 0, -3)
        R(-2, -1, 0, -1, W_)                  # ejection port
        R(-4, 2, -1, 2)                       # trigger guard
        R(-4, 3, -4, 3)
        R(-1, 3, -1, 3)
        R(-4, 4, -1, 4)
        R(2, -1, 15, 0)                       # barrel
        R(15, -2, 15, -2)                     # bead sight
        R(2, 2, 12, 2)                        # magazine tube
        p = Frame()                           # the pump (fore-end)
        p.box(4 - pump + x, 1, 11 - pump + x, 3, W_)
        for xx in (6, 8, 10):
            p.put(xx - pump + x, 2)
        f.over(p)
        return f
    frames = []
    for k in range(7):
        r = recoiled(k, 2)
        pump = {3: 4, 4: 4, 5: 2, 6: 2}.get(k, 0)   # racked after a shot
        f = body(-r, pump)
        tip = 15 - r
        if k == 1:
            flash(f, FLASH_WIDE, tip)
        elif k == 2:
            flash(f, FLASH_SMALL, tip)
        elif k == 3:
            wisp(f, 0, tip)
            f.box(-3, -6, -1, -4, W_)          # the spent shell
        elif k == 4:
            wisp(f, 1, tip)
            f.box(-7, -8, -5, -6, W_)
        elif k == 5:
            wisp(f, 2, tip)
        frames.append(f)
    return gun_sheet("shotgun", frames, 15)


def grenadelauncher():
    def body(x, turn):
        f = Frame()
        R = lambda x1, y1, x2, y2, c=B: f.rect(x1 + x, y1, x2 + x, y2, c)
        # an open frame stock
        R(-15, -3, -9, -2)
        R(-15, -1, -14, 3)
        R(-15, 2, -11, 3)
        R(-12, 1, -10, 1)
        R(-10, 0, -9, 0)
        R(-9, -1, -8, 1)
        R(-9, 2, -7, 4)                       # grip
        R(-10, 5, -8, 6)
        # the revolving drum, its flutes rolling as it turns
        R(-7, -4, 3, 4)
        for c in ((-7, -4), (3, -4), (-7, 4), (3, 4)):
            f.px.pop((c[0] + x, c[1]), None)
        for y in range(-3, 4):
            if (y + 3 - turn) % 3 == 0:
                R(-6, y, 2, y, W_)
        R(4, -2, 15, 2)                       # the fat barrel
        R(5, -1, 13, -1, W_)                  # (a shine)
        R(15, -3, 16, 3)                      # muzzle ring
        R(9, -3, 11, -3)                      # sight rail
        R(7, 3, 9, 6)                         # fore grip
        return f
    frames = []
    for k in range(7):
        r = recoiled(k, 2)
        turn = {2: 1, 3: 2, 4: 2, 5: 3, 6: 3}.get(k, 0) % 3
        f = body(-r, turn)
        tip = 16 - r
        if k == 1:
            flash(f, FLASH_MID, tip)
        elif k in (2, 3, 4):
            # a thump, not a bang: a ring of smoke rolls off the muzzle
            rad = k
            for a in range(0, 360, 30):
                f.put(tip + 2 + rad + round(rad * 0.5 * math.cos(math.radians(a))),
                      round(rad * math.sin(math.radians(a))), S if k == 4 else B)
        frames.append(f)
    return gun_sheet("grenadelauncher", frames, 16)


def blast_back(f, k, x, scale=1.0):
    """fire and smoke out the back of a launcher; x is the tube's back end"""
    if k == 1:
        # a burst of fire: a jagged white blast with a black edge
        cx, base = x - 6 * scale, 5.5 * scale
        burst = Frame()
        for y in range(-round(base * 1.6), round(base * 1.6) + 1):
            for xx in range(round(cx - base * 1.6), x):
                dx, dy = xx - cx, y
                ang = math.atan2(dy, dx)
                r = base * (1 + 0.38 * math.cos(ang * 7)) if dx < 0 else base * 0.7 * (1 - dx / (x - cx + 1)) + 1.5
                if math.hypot(dx, dy) <= r:
                    burst.put(xx, y, W_)
        for (bx, by), c in list(burst.px.items()):
            for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                if (bx + dx, by + dy) not in burst.px and bx + dx < x:
                    burst.px[(bx + dx, by + dy)] = B
        f.px.update(burst.px)
    elif 2 <= k <= 5:
        # puffs billowing out and thinning: an outlined grey at first
        puffs = [(4, 0, 3), (9, -3, 4), (10, 3, 4), (15, 0, 5), (14, -6, 3), (13, 6, 3)]
        density = {2: 8, 3: 6, 4: 3, 5: 1}[k]
        for dx, dy, r in puffs:
            cx, cy, rr = x - dx * scale - (k - 2) * 1.5, dy * scale, (r + (k - 2) * 0.8) * scale * 0.85
            if k <= 3:
                f.disc(cx, cy, rr + 1, B if k == 2 else S)
            f.disc(cx, cy, rr, pattern=lambda px, py: (S if BAYER[py % 4][px % 4] < density else
                                                         (W_ if k <= 3 else None)))


def bazooka():
    def body(x, loaded):
        f = Frame()
        R = lambda x1, y1, x2, y2, c=B: f.rect(x1 + x, y1, x2 + x, y2, c)
        R(-16, -3, -15, 3)                    # the flared back (venturi)
        R(-14, -2, -13, 2)
        R(-16, -1, -14, 1, W_)
        R(-12, -1, 14, 1)                     # the tube
        f.box(-6 + x, -2, 4 + x, 2, W_)       # the wooden heat guard
        R(-4, 0, 2, 0)
        R(0, -5, 4, -3)                       # the sight
        R(4, -4, 4, -4, W_)
        R(-3, 3, -1, 6)                       # grip
        R(3, 3, 5, 5)                         # trigger grip
        R(4, 6, 6, 6)
        if loaded:
            # the warhead: a bulb with a point
            w = Frame()
            w.rect(15, -1, 16, 1)
            w.disc(20.5, 0, 4.2)
            w.rect(24, -2, 26, 2)
            w.rect(27, -1, 28, 1)
            w.put(29, 0)
            w.rect(18, -2, 19, -2, W_)        # (a shine)
            w.rect(17, -1, 17, -1, W_)
            f.over(w.shifted(x))
        return f
    frames = []
    for k in range(7):
        r = recoiled(k, 3)
        f = body(-r, k == 0)
        tip = 14 - r
        blast_back(f, k, -16 - r)
        if k == 1:
            flash(f, FLASH_SMALL, tip)
        frames.append(f)
    return gun_sheet("bazooka", frames, 14)


def abombgun():
    def body(x, loaded):
        f = Frame()
        R = lambda x1, y1, x2, y2, c=B: f.rect(x1 + x, y1, x2 + x, y2, c)
        R(-16, -5, -15, 5)                    # the back flare
        R(-14, -4, 13, 4)                     # the fat tube
        R(14, -5, 16, 5)                      # muzzle bell
        R(-16, -3, -15, 3, W_)
        R(14, -3, 15, 3, W_)
        # a band of hazard stripes
        for yy in range(-3, 4):
            for xx in range(-6, 5):
                if (xx - yy) % 4 < 2:
                    R(xx, yy, xx, yy, W_)
        R(-11, -3, -9, 3, W_)                 # a white band
        R(-10, -2, -10, 2)
        R(-3, -8, 4, -5)                      # the sight, with a lens
        R(4, -7, 4, -6, W_)
        R(-1, -6, 1, -6, W_)
        R(-6, 5, -4, 9)                       # grip
        R(7, 5, 9, 8)                         # fore grip
        if loaded:
            n = Frame()                       # the bomb's nose
            n.disc(17.5, 0, 3.6)
            n.disc(17.5, 0, 2.5, W_)
            n.rect(18, 0, 18, 0)              # (its light)
            f.over(n.shifted(x))
        return f
    frames = []
    for k in range(7):
        r = recoiled(k, 4)
        f = body(-r, k == 0)
        tip = 16 - r
        blast_back(f, k, -16 - r, 1.5)
        if k == 1:
            flash(f, FLASH_MID, tip)
        frames.append(f)
    return gun_sheet("abombgun", frames, 16)


def railgun():
    def body(x, charged):
        f = Frame()
        R = lambda x1, y1, x2, y2, c=B: f.rect(x1 + x, y1, x2 + x, y2, c)
        R(-20, -3, -19, 3)                    # skeleton stock
        R(-18, -3, -14, -3)
        R(-18, 2, -16, 2)
        R(-15, 1, -14, 1)
        R(-14, -2, -14, 0)
        R(-13, -4, 1, 4)                      # the body
        R(-12, -5, -1, -5)
        R(-11, -2, -2, 2, W_)                 # the capacitor window
        for xx in range(-10, -2, 2):          # its charge cells
            R(xx, -1, xx, 1, W_ if not charged else B)
        if not charged:
            R(-11, -2, -2, 2, B)
            R(-11, 0, -2, 0, W_)
        R(-10, 5, -8, 8)                      # grip
        R(-6, 5, -5, 5)                       # trigger guard
        R(-5, 6, -5, 6)
        R(2, -5, 18, -3)                      # the two rails
        R(2, 3, 18, 5)
        R(2, -2, 3, 2)                        # (joined at the back)
        for xx in (6, 10, 14):                # coils round them
            R(xx, -4, xx, -4, W_)
            R(xx, 4, xx, 4, W_)
            R(xx + 1, -4, xx + 1, -4, W_)
            R(xx + 1, 4, xx + 1, 4, W_)
        R(19, -4, 19, -2)                     # the ends turn in
        R(19, 2, 19, 4)
        R(20, -2, 20, -2)
        R(20, 2, 20, 2)
        return f
    frames = []
    for k in range(7):
        r = recoiled(k, 2)
        f = body(-r, k != 6)
        tip = 20 - r
        if k == 1:
            # a bolt jumps between the rails' ends, and a flare
            flash(f, FLASH_BIG, tip)
            f.line(tip - 1, -1, tip, 0)
            f.line(tip, 0, tip - 1, 1)
        elif k in (2, 3):
            # arcs crackle across the rails
            for i, xx in enumerate(range(5 - r, tip, 4)):
                zig = 1 if (i + k) % 2 else -1
                f.line(xx, -2, xx + zig, 0)
                f.line(xx + zig, 0, xx, 2)
            if k == 2:
                flash(f, FLASH_SMALL, tip)
        elif k in (4, 5):
            for i, xx in enumerate(range(7 + (k - 4) * 4, tip, 8)):
                f.put(xx, (i % 2) * 2 - 1, S)
            wisp(f, k - 4, tip)
        frames.append(f)
    return gun_sheet("railgun", frames, 20)


# ------------------------------------------------------------------ shots

def rotated(shape, size, angle, variant):
    """the shape (a function of (u, v, variant): along and across the
    heading) drawn turned to angle degrees, in a size x size image with a
    white rim"""
    img = Image.new("LA", (size, size), CLEAR)
    a = math.radians(angle)
    ca, sa = math.cos(a), math.sin(a)
    half = (size - 1) / 2
    cells = {}
    for py in range(size):
        for px in range(size):
            dx, dy = px - half, py - half
            u = dx * ca + dy * sa
            v = -dx * sa + dy * ca
            c = shape(u, v, variant)
            if c:
                cells[(px, py)] = c
    for (px, py), c in cells.items():
        img.putpixel((px, py), WHITE if c == W_ else BLACK)
    for (px, py), c in cells.items():
        if c != B:
            continue
        for dx in (-1, 0, 1):
            for dy in (-1, 0, 1):
                p = (px + dx, py + dy)
                if p not in cells and 0 <= p[0] < size and 0 <= p[1] < size:
                    img.putpixel(p, WHITE)
    return img


def rocket_shape(u, v, flicker):
    u -= 3   # (the art runs from u = -18, the flame's end, to 12, the tip)
    av = abs(v)
    if 3 <= u <= 11:                                 # the warhead
        r = 3.3 * (1 - ((u - 3) / 8.2) ** 1.8)
        if av <= r:
            # a white band round its base
            return W_ if 3.5 <= u < 4.5 and av < r - 0.6 else B
    if -6 <= u < 3 and av <= 2:                      # the motor
        return W_ if -2 <= u < -1 and av < 1.5 else B
    if -7.5 <= u < -2.5 and av <= 2 + (-2.5 - u) * 0.75:   # swept fins
        return B
    if -8.5 <= u < -6 and av <= 1.5:                 # the nozzle
        return B
    # the exhaust flame: a white tongue with a black edge, flickering
    length = (6, 9, 7.5)[flicker]
    if -8.5 - length <= u < -8.5:
        t = (u + 8.5 + length) / length              # 0 at its end, 1 at the nozzle
        r = (3.4, 3.0, 3.8)[flicker] * t ** 0.55
        if av <= r:
            return W_ if av <= r - 1.1 else B
    return None


def abomb_shape(u, v, light):
    u -= 1.5   # (from u = -13, the tail, to 10, the nose)
    av = abs(v)
    # the fat body
    e = ((u - 2) / 8.2) ** 2 + (v / 4.7) ** 2
    if e <= 1:
        if 8 <= u < 9.6 and av < 0.8:
            return W_ if light == 0 else B           # the nose light
        if 0 <= u < 1.2 and e < 0.75:
            return W_                                # a white band
        if -4.2 <= u < -3.2 and av in (0, 2, 3) and e < 0.8:
            return W_                                # rivets
        return B
    if -9 <= u < -5 and av <= 1.4 + (u + 9) * 0.5:   # tapering to the tail
        return B
    if -13 <= u < -8 and 3.4 <= av <= 5:             # box tail: two plates
        return B
    if -13 <= u < -11.8 and av <= 5:                 # and its back strut
        return B
    return None


def grenade_shape(u, v, lit):
    d = math.hypot(u, v)
    if d <= 3.7:
        if lit:
            return B if d > 2.6 else W_
        if math.hypot(u + 1.2, v + 1.3) < 0.8:
            return W_                                # a glint
        if (abs(u - 0.3) < 0.5 or abs(v - 0.3) < 0.5) and d < 2.8:
            return W_                                # the segments
        return B
    if 3.2 <= u <= 5.4 and abs(v) <= 1.6:            # the fuse cap
        return W_ if lit and abs(v) < 0.6 and u < 4.8 else B
    if -1.5 <= u <= 5 and -4.7 <= v <= -3.7:         # the lever
        return B
    if abs(math.hypot(u - 6.2, v - 1.9) - 1.3) < 0.5:   # the ring
        return B
    return None


def shot_table(name, shape, size, angles, variants, cols):
    """frame = angle index * variants + variant + 1"""
    frames = []
    for i in range(angles):
        for k in range(variants):
            frames.append(rotated(shape, size, i * 360 / angles, k))
    rows = (len(frames) + cols - 1) // cols
    sheet = Image.new("LA", (size * cols, size * rows), CLEAR)
    for i, img in enumerate(frames):
        sheet.paste(img, ((i % cols) * size, (i // cols) * size))
    sheet.save(os.path.join(OUT, "%s-new-table-%d-%d.png" % (name, size, size)))


def grenade_table():
    size = 17
    frames = [rotated(grenade_shape, size, i * 22.5, lit) for lit in (0, 1) for i in range(16)]
    sheet = Image.new("LA", (size * 16, size * 2), CLEAR)
    for i, img in enumerate(frames):
        sheet.paste(img, ((i % 16) * size, (i // 16) * size))
    sheet.save(os.path.join(OUT, "grenade-new-table-%d-%d.png" % (size, size)))


def puffs():
    """1-8 a puff of exhaust, 9-11 a spark"""
    size = 16
    c = (size - 1) / 2
    frames = []

    def disc(r, fill, ring=False):
        img = Image.new("LA", (size, size), CLEAR)
        for y in range(size):
            for x in range(size):
                d = math.hypot(x - c, y - c)
                if d > r:
                    continue
                if ring and d > r - 1.1:
                    img.putpixel((x, y), BLACK)
                else:
                    col = fill(x, y)
                    if col:
                        img.putpixel((x, y), col)
        return img

    white = lambda x, y: WHITE
    checker = lambda x, y: BLACK if (x + y) % 2 else WHITE

    def dither(level):
        return lambda x, y: BLACK if BAYER[y % 4][x % 4] < level else None

    frames.append(disc(3.0, white, ring=True))      # hot
    frames.append(disc(4.0, white, ring=True))
    frames.append(disc(4.6, checker, ring=True))    # grey, outlined
    frames.append(disc(5.4, checker, ring=True))
    frames.append(disc(6.0, dither(8)))             # thinning out
    frames.append(disc(6.5, dither(5)))
    frames.append(disc(7.0, dither(3)))
    frames.append(disc(7.4, dither(1)))
    for r, ring in ((1.6, True), (1.0, False), (0.6, False)):
        img = disc(r, lambda x, y: BLACK)
        if ring:
            for (x, y) in [(7, 6), (8, 6), (6, 7), (9, 7), (6, 8), (9, 8), (7, 9), (8, 9)]:
                if img.getpixel((x, y)) == CLEAR:
                    img.putpixel((x, y), WHITE)
        frames.append(img)
    sheet = Image.new("LA", (size * len(frames), size), CLEAR)
    for i, img in enumerate(frames):
        sheet.paste(img, (i * size, 0))
    sheet.save(os.path.join(OUT, "puff-new-table-%d-%d.png" % (size, size)))


def main():
    looks = [machinegun(), uzi(), shotgun(), grenadelauncher(), bazooka(), abombgun(), railgun()]
    shot_table("rocket", rocket_shape, 33, 72, 3, 12)
    shot_table("abomb", abomb_shape, 27, 72, 2, 12)
    grenade_table()
    puffs()
    if "lua" in sys.argv:
        for look in looks:
            print("%-16s %dx%d  shift %+.1f  muzzleInset %.1f" % (
                look["name"], look["size"][0], look["size"][1], look["shift"], look["muzzleInset"]))


if __name__ == "__main__":
    main()
