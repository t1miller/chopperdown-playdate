#!/bin/bash
# Opens the game in its own Simulator window with a bot playing forever, so
# you can watch for problems. Press any button to take over for 5 seconds.
#
#   tests/run_autoplay.sh               normal: the bot dies and restarts
#   tests/run_autoplay.sh invincible    the bot never dies
#   tests/run_autoplay.sh allguns       the bot always has every weapon
#   tests/run_autoplay.sh invincible allguns
#
# Stats print to the Simulator console every 10 s and to
#   ~/Developer/PlaydateSDK/Disk/Data/com.trent.chopperdown.autoplay/autoplay.log
# A Lua error stops the game and shows in the Simulator as usual.
# Close the Simulator window (or Ctrl-C here) to stop.
set -u
cd "$(dirname "$0")/.." || exit 1

SDK=${PLAYDATE_SDK_PATH:-$HOME/Developer/PlaydateSDK}
PDC="$SDK/bin/pdc"
APP="$SDK/bin/Playdate Simulator.app"
BUNDLE_ID="com.trent.chopperdown.autoplay"

# catch a crash-on-launch before opening the Simulator
LUA=$(command -v lua5.4 || command -v lua)
if [ -n "$LUA" ] && ! "$LUA" tests/unit/load_order_test.lua > /dev/null; then
    "$LUA" tests/unit/load_order_test.lua | grep FAIL
    exit 1
fi

WORK=$(mktemp -d "${TMPDIR:-/tmp}/chopperdown-autoplay.XXXXXX")
cp -R src "$WORK/src"
cp tests/autoplay/main.lua "$WORK/src/main.lua"
cp tests/autoplay/autoplay_options.lua "$WORK/src/autoplay_options.lua"
cp tests/autoplay/autoplay_bot.lua "$WORK/src/autoplay_bot.lua"
sed -i '' -e "s/^bundleID=.*/bundleID=$BUNDLE_ID/" -e "s/^name=.*/name=Chopper Down Autoplay/" "$WORK/src/pdxinfo"

if ! "$PDC" -k "$WORK/src" "$WORK/ChopperDownAutoplay.pdx" > "$WORK/pdc.log" 2>&1; then
    echo "BUILD FAILED"
    cat "$WORK/pdc.log"
    exit 1
fi

echo "Autoplay running in a new Simulator window. Press any button to take over for 5 s."
echo "Log: $SDK/Disk/Data/$BUNDLE_ID/autoplay.log"
# -n: a new Simulator instance (leaves any other one alone); -W: wait for it to close
open -n -W -a "$APP" --args "$WORK/ChopperDownAutoplay.pdx" "$@"
