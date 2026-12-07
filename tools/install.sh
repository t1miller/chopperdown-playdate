#!/bin/bash
# Builds the game and installs it on a Playdate plugged in over USB (and
# unlocked), then launches it. Every install starts the creatures' bands
# over: the saved count of creatures in each map's cave goes back to 0 (the
# rest of the save, high score and settings, is kept).
#
#   tools/install.sh
set -eu
cd "$(dirname "$0")/.."

SDK=${PLAYDATE_SDK_PATH:-$HOME/Developer/PlaydateSDK}
PDUTIL="$SDK/bin/pdutil"
BUNDLE_ID=$(sed -n 's/^bundleID=//p' src/pdxinfo)
VOLUME=/Volumes/PLAYDATE

DEVICE=$(ls /dev/cu.usbmodemPD* 2>/dev/null | head -n 1 || true)
if [ -z "$DEVICE" ]; then
    echo "No Playdate found: plug it in and unlock it." >&2
    exit 1
fi

echo "building..."
pdc src ChopperDown.pdx

echo "mounting the Playdate's disk..."
"$PDUTIL" "$DEVICE" datadisk
for _ in $(seq 1 30); do [ -d "$VOLUME/Games" ] && break; sleep 1; done
[ -d "$VOLUME/Games" ] || { echo "the Playdate's disk didn't mount" >&2; exit 1; }

echo "copying the game..."
rsync -a --delete ChopperDown.pdx/ "$VOLUME/Games/ChopperDown.pdx/"

# the band starts over with each install
SAVE="$VOLUME/Data/$BUNDLE_ID/data.json"
if [ -f "$SAVE" ]; then
    python3 - "$SAVE" <<'PY'
import json, sys
path = sys.argv[1]
with open(path) as f:
    data = json.load(f)
for key in list(data):
    if key == "band" or key.startswith("band_"):   # every map's band
        data[key] = 0
data["band"] = 0
with open(path, "w") as f:
    json.dump(data, f)
PY
    echo "band reset to 0 creatures"
else
    echo "no save yet (the band starts at 0)"
fi

sync
diskutil eject "$VOLUME"

echo "launching..."
for _ in $(seq 1 40); do [ -e "$DEVICE" ] && break; sleep 1; done
sleep 2
"$PDUTIL" "$DEVICE" run /Games/ChopperDown.pdx
echo "installed and running"
