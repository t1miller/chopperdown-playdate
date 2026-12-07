#!/bin/bash
# Copies the performance log (perflog.json, written by src/perf.lua) off a
# Playdate plugged in over USB (unlocked), or from the Simulator with
# --sim, and prints what's been slow.
#
#   tools/perflog.sh          # from the Playdate
#   tools/perflog.sh --sim    # from the Simulator's data folder
set -eu
cd "$(dirname "$0")/.."

SDK=${PLAYDATE_SDK_PATH:-$HOME/Developer/PlaydateSDK}
BUNDLE_ID=$(sed -n 's/^bundleID=//p' src/pdxinfo)
OUT=perflog.json

if [ "${1:-}" = "--sim" ]; then
    cp "$SDK/Disk/Data/$BUNDLE_ID/perflog.json" "$OUT"
else
    VOLUME=/Volumes/PLAYDATE
    DEVICE=$(ls /dev/cu.usbmodemPD* 2>/dev/null | head -n 1 || true)
    [ -n "$DEVICE" ] || { echo "No Playdate found: plug it in and unlock it." >&2; exit 1; }
    "$SDK/bin/pdutil" "$DEVICE" datadisk
    for _ in $(seq 1 30); do [ -d "$VOLUME/Data" ] && break; sleep 1; done
    if [ -f "$VOLUME/Data/$BUNDLE_ID/perflog.json" ]; then
        cp "$VOLUME/Data/$BUNDLE_ID/perflog.json" "$OUT"
    else
        echo "no perflog.json on the Playdate yet (it's saved when the menu opens, at game over, or from the debug panel)" >&2
    fi
    diskutil eject "$VOLUME" >/dev/null
    for _ in $(seq 1 40); do [ -e "$DEVICE" ] && break; sleep 1; done
    sleep 2
    "$SDK/bin/pdutil" "$DEVICE" run /Games/ChopperDown.pdx >/dev/null || true
    [ -f "$OUT" ] || exit 1
fi

python3 - "$OUT" <<'PY'
import json, sys, collections
log = json.load(open(sys.argv[1]))
s = log.get("summary", {})
frames = s.get("frames", log.get("frames", 0))
print(f"{frames} frames timed: {s.get('slowFrames', 0)} slow ({s.get('slowPercent', 0):.1f}%), "
      f"{s.get('overBudget', 0)} over the 33 ms budget, average {s.get('avgWorkMS', 0):.1f} ms, worst {s.get('worstMS', 0):.1f} ms")
print("\nwhere the time goes (average / worst ms per frame):")
for p in s.get("parts", []):
    print(f"  {p['name']:<14} {p['avg']:6.2f}   {p['worst']:6.1f}")
slow = log.get("slow", [])
if slow:
    by_level = collections.Counter(e.get("level", "?") for e in slow)
    print("\nslow frames by level:", ", ".join(f"{k} {v}" for k, v in by_level.most_common()))
    print(f"\nthe last {min(len(slow), 10)} slow frames:")
    for e in slow[-10:]:
        top = max(e["sections"].items(), key=lambda kv: kv[1]) if e["sections"] else ("-", 0)
        print(f"  frame {e['frame']:>6}  {e['workMS']:5.1f} ms (gap {e['gapMS']} ms)  {e.get('level','?')} wave {e.get('wave','?')}"
              f"  slowest: {top[0]} {top[1]} ms  sprites {e['sprites']}  +{e['allocKB']}KB")
        print(f"          {e['kinds']}")
PY
