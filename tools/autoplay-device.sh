#!/bin/bash
# Installs the autoplay bot (tests/autoplay) on a Playdate plugged in over
# USB, as its own game ("Chopper Down Autoplay", beside the real one), and
# starts it: it plays by itself, invincible, with every gun, touring every
# map a minute at a time. The performance logger's live lines (PERF ...)
# come over the USB cable: read them with tools/serial.py.
#
#   tools/autoplay-device.sh
#   AUTOPLAY_OPTIONS='invincible = true, layers = true' tools/autoplay-device.sh
#   tools/autoplay-device.sh --pull [file]   copies its log off the Playdate
#   USER_DATA=data.json tools/autoplay-device.sh   plays with that save's settings
set -eu
cd "$(dirname "$0")/.."

SDK=${PLAYDATE_SDK_PATH:-$HOME/Developer/PlaydateSDK}
PDUTIL="$SDK/bin/pdutil"
VOLUME=/Volumes/PLAYDATE
BUNDLE_ID="com.trent.chopperdown.autoplay"
DEVICE=$(ls /dev/cu.usbmodemPD* 2>/dev/null | head -n 1 || true)
[ -n "$DEVICE" ] || { echo "No Playdate found: plug it in and unlock it." >&2; exit 1; }

# --pull: copy the bot's log (autoplay.log) off the Playdate instead
if [ "${1:-}" = "--pull" ]; then
    "$PDUTIL" "$DEVICE" datadisk
    for _ in $(seq 1 30); do [ -d "$VOLUME/Data" ] && break; sleep 1; done
    cp "$VOLUME/Data/$BUNDLE_ID/autoplay.log" "${2:-autoplay.log}"
    diskutil eject "$VOLUME" >/dev/null
    echo "copied to ${2:-autoplay.log}"
    exit 0
fi

WORK=$(mktemp -d "${TMPDIR:-/tmp}/chopperdown-autoplay-device.XXXXXX")
cp -R src "$WORK/src"
cp tests/autoplay/main.lua "$WORK/src/main.lua"
cp tests/autoplay/autoplay_bot.lua "$WORK/src/autoplay_bot.lua"
OPTS=${AUTOPLAY_OPTIONS:-"invincible = true, allguns = true, tour = true"}
echo "AUTOPLAY_OPTIONS = {$OPTS}" > "$WORK/src/autoplay_options.lua"
sed -i '' -e "s/^bundleID=.*/bundleID=$BUNDLE_ID/" -e "s/^name=.*/name=Chopper Down Autoplay/" "$WORK/src/pdxinfo"
echo "building..."
"$SDK/bin/pdc" "$WORK/src" "$WORK/ChopperDownAutoplay.pdx"

echo "mounting the Playdate's disk..."
"$PDUTIL" "$DEVICE" datadisk
for _ in $(seq 1 30); do [ -d "$VOLUME/Games" ] && break; sleep 1; done
[ -d "$VOLUME/Games" ] || { echo "the Playdate's disk didn't mount" >&2; exit 1; }
rsync -a --delete "$WORK/ChopperDownAutoplay.pdx/" "$VOLUME/Games/ChopperDownAutoplay.pdx/"
# USER_DATA=path/to/data.json: the bot plays with that save (your settings)
if [ -n "${USER_DATA:-}" ]; then
    mkdir -p "$VOLUME/Data/$BUNDLE_ID"
    cp "$USER_DATA" "$VOLUME/Data/$BUNDLE_ID/data.json"
fi
sync
diskutil eject "$VOLUME"

echo "launching..."
for _ in $(seq 1 40); do [ -e "$DEVICE" ] && break; sleep 1; done
sleep 2
"$PDUTIL" "$DEVICE" run /Games/ChopperDownAutoplay.pdx
echo "autoplay running on the Playdate"
