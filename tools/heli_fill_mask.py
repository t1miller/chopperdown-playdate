"""Makes src/images/helicopter-fill-table-136-75.png: for each frame of the
helicopter art, the pixels inside its outline (white), everything else
clear. HeliArt (src/helicopter/art.lua) fills these in so the body isn't
see-through.

    python3 tools/heli_fill_mask.py src/images/helicopter-table-136-75.png \
        src/images/helicopter-fill-table-136-75.png preview.png 1

The last argument closes gaps in the outline up to that many pixels wide
before filling (1 is what the tilted frames need).
"""
import sys
from PIL import Image
from collections import deque
src, out, preview = sys.argv[1], sys.argv[2], sys.argv[3]
im = Image.open(src).convert('LA')
W, H = 136, 75
cols, rows = im.size[0] // W, im.size[1] // H
n = cols * rows
mask = Image.new('LA', im.size, (0, 0))
prev = Image.new('RGB', (im.size[0], im.size[1]), (255, 120, 120))
for f in range(n):
    ox, oy = (f % cols) * W, (f // cols) * H
    def solid(x, y):
        l, a = im.getpixel((ox + x, oy + y))
        return a > 128
    R = int(sys.argv[4]) if len(sys.argv) > 4 else 0
    sol = [[solid(x, y) for x in range(W)] for y in range(H)]
    def wall(x, y):   # solid, or within R of solid: closes small gaps in the outline
        for dy in range(-R, R + 1):
            for dx in range(-R, R + 1):
                xx, yy = x + dx, y + dy
                if 0 <= xx < W and 0 <= yy < H and sol[yy][xx]:
                    return True
        return False
    outside = [[False] * W for _ in range(H)]
    q = deque()
    for x in range(W):
        for y in (0, H - 1):
            if not wall(x, y) and not outside[y][x]:
                outside[y][x] = True; q.append((x, y))
    for y in range(H):
        for x in (0, W - 1):
            if not wall(x, y) and not outside[y][x]:
                outside[y][x] = True; q.append((x, y))
    while q:
        x, y = q.popleft()
        for dx, dy in ((1,0),(-1,0),(0,1),(0,-1)):
            nx, ny = x + dx, y + dy
            if 0 <= nx < W and 0 <= ny < H and not outside[ny][nx] and not wall(nx, ny):
                outside[ny][nx] = True; q.append((nx, ny))
    for _ in range(R):
        grow = []
        for y in range(H):
            for x in range(W):
                if not outside[y][x] and not sol[y][x]:
                    for dx, dy in ((1,0),(-1,0),(0,1),(0,-1)):
                        nx, ny = x + dx, y + dy
                        if 0 <= nx < W and 0 <= ny < H and outside[ny][nx]:
                            grow.append((x, y)); break
        for x, y in grow: outside[y][x] = True
    for y in range(H):
        for x in range(W):
            if not outside[y][x] and not solid(x, y):
                mask.putpixel((ox + x, oy + y), (255, 255))
                prev.putpixel((ox + x, oy + y), (255, 255, 255))
            elif solid(x, y):
                l, a = im.getpixel((ox + x, oy + y))
                prev.putpixel((ox + x, oy + y), (l, l, l))
mask.save(out)
prev.resize((prev.size[0] * 2, prev.size[1] * 2), Image.NEAREST).save(preview)
print(n, "frames")
