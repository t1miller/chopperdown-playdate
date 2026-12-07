#!/usr/bin/env python3
# Reads the Playdate's console over USB serial (after "echo on"), printing
# each line; reconnects if the port drops (e.g. the game relaunching).
import os, sys, time, termios, select, glob
seconds = float(sys.argv[1]) if len(sys.argv) > 1 else 1e9
end = time.time() + seconds
while time.time() < end:
    devs = glob.glob("/dev/cu.usbmodemPD*")
    if not devs:
        time.sleep(1); continue
    try:
        fd = os.open(devs[0], os.O_RDWR | os.O_NOCTTY | os.O_NONBLOCK)
        attrs = termios.tcgetattr(fd)
        attrs[3] &= ~(termios.ICANON | termios.ECHO)
        termios.tcsetattr(fd, termios.TCSANOW, attrs)
        os.write(fd, b"echo on\n")
        buf = b""
        while time.time() < end:
            r, _, _ = select.select([fd], [], [], 0.5)
            if r:
                try:
                    chunk = os.read(fd, 4096)
                except BlockingIOError:
                    continue   # (nothing there after all)
                if not chunk:
                    raise OSError("closed")
                buf += chunk
                while b"\n" in buf:
                    line, buf = buf.split(b"\n", 1)
                    print(line.decode("utf-8", "replace").rstrip("\r"), flush=True)
    except OSError as e:
        print(f"[serial] {e}; reconnecting", file=sys.stderr, flush=True)
        try: os.close(fd)
        except Exception: pass
        time.sleep(1)
