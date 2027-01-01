#!/usr/bin/env python3
# SPDX-License-Identifier: LGPL-2.1-or-later
"""Try the browser in an Android emulator: media.html with each clip, tabs, fullscreen, and some sites.

Writes pictures, results.json, summary.md and the device log to the output directory. Only the tests in REQUIRED can
fail the run. The others show what works.
"""

import argparse
import functools
import http.server
import json
import subprocess
import threading
import time
from pathlib import Path

ACTIVITY = "org.wpewebkit.tools.minibrowser.MainActivity"
PORT = 8000
CLIPS = ["h264", "hevc", "av1", "vp9"]
SOUNDS = ["ac3", "dts"]
REQUIRED = ["file.h264", "mse.h264"]
GST_DEBUG = "*:WARNING,webkitmse:INFO,webkitmediaplayer:INFO,webkitregistryscanner:DEBUG"

results = {}
arrived = threading.Condition()


class Handler(http.server.SimpleHTTPRequestHandler):
    extensions_map = {**http.server.SimpleHTTPRequestHandler.extensions_map, ".mp4": "video/mp4", ".webm": "video/webm"}

    def do_POST(self):
        result = json.loads(self.rfile.read(int(self.headers["Content-Length"])))
        self.send_response(204)
        self.end_headers()
        with arrived:
            results[result["id"]] = result
            arrived.notify_all()

    def log_message(self, *args):
        pass


def adb(*args, check=True, **kwargs):
    return subprocess.run(["adb", *args], check=check, timeout=120, stdout=subprocess.PIPE, **kwargs).stdout


def shell(command, check=True):
    return adb("shell", command, check=check).decode(errors="replace").strip()


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("apk")
    parser.add_argument("clips", type=Path, help="directory with media.html and the clips")
    parser.add_argument("out", type=Path)
    parser.add_argument("--package", required=True)
    parser.add_argument("--site", action="append", default=[], help="name=address")
    args = parser.parse_args()
    args.out.mkdir(parents=True, exist_ok=True)

    server = http.server.ThreadingHTTPServer(
        ("127.0.0.1", PORT), functools.partial(Handler, directory=str(args.clips)))
    threading.Thread(target=server.serve_forever, daemon=True).start()

    def picture(name):
        (args.out / f"{name}.png").write_bytes(adb("exec-out", "screencap", "-p"))

    def open_page(url):
        shell(f"am start -W -a android.intent.action.VIEW -d '{url}' -n {args.package}/{ACTIVITY}")

    def test(name):
        open_page(f"http://10.0.2.2:{PORT}/media.html?{name}")
        # Sound needs a touch, which a page that is still loading misses.
        for _ in range(20):
            if not name.endswith(".muted"):
                shell(f"input tap {width // 2} {height // 2}")
            with arrived:
                if arrived.wait_for(lambda: name in results, timeout=3):
                    break
        picture(name)
        print(name, json.dumps(results.get(name)), flush=True)

    width, height = map(int, shell("wm size").split()[-1].split("x"))
    # Android's hint about fullscreen would cover the pictures.
    shell("settings put secure immersive_mode_confirmations confirmed")
    adb("logcat", "-G", "16M")
    adb("logcat", "-c")
    log = (args.out / "logcat.txt").open("wb")
    recorder = subprocess.Popen(["adb", "logcat", "-v", "threadtime"], stdout=log)

    adb("install", "-r", args.apk)
    # The web process makes the directory for gstreamer.props on its first start, and reads the file on the next.
    open_page(f"http://10.0.2.2:{PORT}/media.html?file.h264.muted")
    time.sleep(20)
    files = f"/sdcard/Android/data/{args.package}/files"
    shell(f"mkdir -p {files} && printf 'debugLevels = {GST_DEBUG}\\nnoColor = true\\n' > {files}/gstreamer.props",
          check=False)
    shell(f"am force-stop {args.package}")
    results.clear()

    for clip in CLIPS:
        test(f"file.{clip}")
        test(f"mse.{clip}")
    test("mse.h264.muted")
    for clip in SOUNDS:
        test(f"file.{clip}")

    for name in ["fullscreen.h264.muted", "cover.h264.muted"]:
        test(name)
        shell(f"input tap {width // 2} {height * 6 // 10}")
        time.sleep(4)
        picture(f"{name}-after")
        shell("input keyevent BACK")
        time.sleep(2)

    shell("cmd uimode night yes")
    time.sleep(3)
    picture("dark")
    shell("cmd uimode night no")

    for site in args.site:
        name, url = site.split("=", 1)
        print("Opening", name, flush=True)
        shell(f"log -t emulator-test 'Opening {name}'")
        open_page(url)
        time.sleep(25)
        picture(f"site-{name}-1-loaded")
        # On phones the player is near the top of the page. In a list of videos this opens one.
        shell(f"input tap {width // 2} {height // 5}")
        time.sleep(15)
        picture(f"site-{name}-2-touched")
        # The last two differ if a video plays.
        time.sleep(5)
        picture(f"site-{name}-3-later")
        shell(f"input tap {width // 2} {height // 5}")
        time.sleep(10)
        picture(f"site-{name}-4-touched-again")
        time.sleep(5)
        picture(f"site-{name}-5-later")

    recorder.terminate()
    (args.out / "results.json").write_text(json.dumps(results, indent=2))
    lines = ["| Test | Played | Size | Frames (dropped) | Error |", "|---|---:|---|---:|---|"]
    played = {}
    for name in [f"{kind}.{clip}" for clip in CLIPS for kind in ("file", "mse")] + ["mse.h264.muted"] + [f"file.{clip}" for clip in SOUNDS]:
        result = results.get(name)
        if not result:
            lines.append(f"| {name} | no answer | | | |")
            continue
        played[name] = result["time"] > 3 and (result["size"][0] > 0 or name.split(".")[1] in SOUNDS)
        lines.append(f"| {name} | {result['time']:.1f} s | {result['size'][0]}x{result['size'][1]} "
                     f"| {result['frames']} ({result['dropped']}) | {result['error'] or ''} |")
    first = next(iter(results.values()), None)
    if first:
        lines += ["", f"`{first['userAgent']}`", "", "| Type | MediaSource | canPlayType |", "|---|---|---|"]
        lines += [f"| {name} | {mse} | {file or 'no'} |" for name, (mse, file) in first["supported"].items()]
    (args.out / "summary.md").write_text("\n".join(lines) + "\n")
    print("\n".join(lines))

    failed = [name for name in REQUIRED if not played.get(name)]
    if failed:
        raise SystemExit(f"Did not play: {', '.join(failed)}")


if __name__ == "__main__":
    main()
