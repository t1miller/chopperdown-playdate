#!/bin/bash
# Records the README's GIF: builds the game with tests/showcase/showcase_main.lua
# in place of src/main.lua (the autoplay bot on a scripted tour of the game,
# with banners), plays it in the Simulator, and turns the frames it saves
# into a GIF.
#
#   tools/make_showcase.sh [output.gif]      (default docs/media/showcase.gif)
#
# Needs ffmpeg (brew install ffmpeg). SCALE=2 doubles the Playdate's 400x240.
set -euo pipefail
cd "$(dirname "$0")/.."
OUT=${1:-docs/media/showcase.gif}
SCALE=${SCALE:-1}
TIMEOUT_SECONDS=${SHOWCASE_TIMEOUT:-600}

command -v ffmpeg > /dev/null || { echo "ffmpeg not found (brew install ffmpeg)" >&2; exit 1; }
SDK=${PLAYDATE_SDK_PATH:-$HOME/Developer/PlaydateSDK}
SIM="$SDK/bin/Playdate Simulator.app/Contents/MacOS/Playdate Simulator"
BUNDLE_ID=com.trent.chopperdown.showcase
DATA_DIR="$SDK/Disk/Data/$BUNDLE_ID"

WORK=$(mktemp -d "${TMPDIR:-/tmp}/chopperdown-showcase.XXXXXX")
trap 'rm -rf "$WORK"' EXIT

cp -R src "$WORK/src"
cp tests/showcase/showcase_main.lua "$WORK/src/main.lua"
cp tests/autoplay/autoplay_bot.lua "$WORK/src/autoplay_bot.lua"
sed -i '' -e "s/^bundleID=.*/bundleID=$BUNDLE_ID/" -e "s/^name=.*/name=Chopper Down Showcase/" "$WORK/src/pdxinfo"
if ! "$SDK/bin/pdc" -k "$WORK/src" "$WORK/Showcase.pdx" > "$WORK/pdc.log" 2>&1; then
    echo "BUILD FAILED"
    cat "$WORK/pdc.log"
    exit 1
fi

rm -rf "$DATA_DIR"   # a fresh save: default settings
mkdir -p "$WORK/frames"
echo "recording the tour in the Simulator (about 2 minutes)..."
"$SIM" "$WORK/Showcase.pdx" "$WORK/frames" > "$WORK/sim.log" 2>&1 &
SIM_PID=$!
elapsed=0
while kill -0 $SIM_PID 2>/dev/null && [ ! -f "$DATA_DIR/done.txt" ] && [ $elapsed -lt "$TIMEOUT_SECONDS" ]; do
    sleep 1
    elapsed=$((elapsed + 1))
done
sleep 1
kill $SIM_PID 2>/dev/null || true

if [ ! -f "$DATA_DIR/done.txt" ]; then
    echo "the tour didn't finish (timed out or crashed)"
    tail -20 "$WORK/sim.log"
    exit 1
fi
if ! grep -q '^ok' "$DATA_DIR/done.txt"; then
    cat "$DATA_DIR/done.txt"
    exit 1
fi

# frames are f_<game frame>.png, every other frame at 30 fps; runs of
# identical frames become one longer frame
python3 - "$WORK/frames" "$WORK/frames.txt" <<'EOF'
import hashlib, os, sys
frames_dir, list_path = sys.argv[1], sys.argv[2]
frames = sorted(f for f in os.listdir(frames_dir) if f.startswith("f_") and f.endswith(".png"))
numbers = [int(f[2:-4]) for f in frames]
step = numbers[1] - numbers[0]
kept = []   # (file, first frame)
last_hash = None
for f, n in zip(frames, numbers):
    h = hashlib.md5(open(os.path.join(frames_dir, f), "rb").read()).hexdigest()
    if h != last_hash:
        kept.append((f, n))
        last_hash = h
end = numbers[-1] + step
with open(list_path, "w") as out:
    for i, (f, n) in enumerate(kept):
        nxt = kept[i + 1][1] if i + 1 < len(kept) else end
        out.write(f"file '{os.path.join(frames_dir, f)}'\nduration {(nxt - n) / 30:.3f}\n")
    out.write(f"file '{os.path.join(frames_dir, kept[-1][0])}'\n")
print(f"{len(frames)} frames, {len(kept)} different, {(end - numbers[0]) / 30:.0f} s")
EOF

mkdir -p "$(dirname "$OUT")"
ffmpeg -v error -y -f concat -safe 0 -i "$WORK/frames.txt" -fps_mode vfr \
    -vf "scale=iw*$SCALE:ih*$SCALE:flags=neighbor,split[a][b];[a]palettegen=max_colors=2:reserve_transparent=0[p];[b][p]paletteuse=dither=none:diff_mode=rectangle" \
    -loop 0 "$OUT"
echo "wrote $OUT ($(du -h "$OUT" | cut -f1))"
