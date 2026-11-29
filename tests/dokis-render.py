#!/usr/bin/env python3
"""Render the club in a real browser and hold it to the behaviour the sheet promises.

The stylesheet is generated, so a check of its text cannot tell whether a girl is drawn at all.
A browser can: this serves dist/ over loopback, mounts the script's own container, and reads the
result — the box the sheet gives a girl, the picture on the floor of that box, the walk, the hop
the pointer asks for, and the silence a reader who asks for less motion gets. The hop's height
is read off the pixels, not off a declaration.

Firefox and Chromium both run, because a sheet can work in one and draw nothing in the other: a
`calc()` that divides one length by another is accepted by Chromium alone, and the girls
collapsed to nothing in Firefox while every string in the sheet still read as right.
"""

import asyncio
import http.server
import sys
import tempfile
import threading
from pathlib import Path

from PIL import Image
from playwright.async_api import async_playwright

BROWSERS = ("chromium", "firefox")

PAGE = """<!doctype html>
<html lang="en">
<head>
<meta charset="utf-8">
<title>the club</title>
<link rel="stylesheet" href="ddlc-dokis.css">
<script type="module">
  import { mountDokis } from "./ddlc-dokis.js"
  mountDokis(document.getElementById("club"))
</script>
</head>
<body style="margin:0">
  <div data-ddlc-dokis id="club" style="width:756px"></div>
  <div data-ddlc-dokis id="byhand" style="width:756px">
    <span class="ddlc-doki" data-girl="sayori"><i></i></span>
    <span class="ddlc-doki" data-girl="monika"><i></i></span>
    <span class="ddlc-doki" data-girl="natsuki"><i></i></span>
    <span class="ddlc-doki" data-girl="yuri"><i></i></span>
  </div>
</body>
</html>
"""


class Handler(http.server.SimpleHTTPRequestHandler):
    def __init__(self, *args, **kwargs):
        super().__init__(*args, directory=str(DIST), **kwargs)

    def do_GET(self):
        if self.path in ("/", "/index.html"):
            body = PAGE.encode()
            self.send_response(200)
            self.send_header("Content-Type", "text/html; charset=utf-8")
            self.send_header("Content-Length", str(len(body)))
            self.end_headers()
            self.wfile.write(body)
            return
        super().do_GET()

    def log_message(self, *args):
        pass


def serve():
    # A browser opens more than one connection at a time, and a single-threaded server answers
    # the first while the rest wait until it times out
    httpd = http.server.ThreadingHTTPServer(("127.0.0.1", 0), Handler)
    threading.Thread(target=httpd.serve_forever, daemon=True).start()
    return httpd


def bottom(path):
    """The lowest row of the first band that differs from the page's own colour."""
    image = Image.open(path).convert("RGB")
    width, height = image.size
    pixels = image.load()
    ground = pixels[2, 2]
    for y in range(height - 1, -1, -1):
        for x in range(0, width // 4, 2):
            if max(abs(pixels[x, y][c] - ground[c]) for c in range(3)) > 24:
                return y
    return -1


def check(name, condition, detail=""):
    print(f"{'PASS' if condition else 'FAIL'}  {name}{('  ' + detail) if detail else ''}")
    if not condition:
        raise SystemExit(1)


async def run(browser_name, url, workdir):
    async with async_playwright() as playwright:
        browser = await getattr(playwright, browser_name).launch()
        page = await browser.new_page(viewport={"width": 800, "height": 700})
        errors = []
        page.on("pageerror", lambda error: errors.append(str(error)))
        page.on("console", lambda m: errors.append(m.text) if m.type == "error" else None)
        await page.goto(url)
        await page.wait_for_timeout(400)

        check(f"{browser_name}: the page loads a module and a sheet with no error", not errors, str(errors))

        girls = await page.evaluate("""() => [...document.querySelectorAll('#club .ddlc-doki')].map((host) => {
          const sprite = host.querySelector('i')
          const hs = getComputedStyle(host), box = host.getBoundingClientRect()
          return { girl: host.dataset.girl, width: Math.round(box.width), height: Math.round(box.height),
                   host: hs.animationName, sprite: getComputedStyle(sprite).animationName,
                   frame: getComputedStyle(sprite).backgroundImage.slice(0, 19) }
        })""")
        check(f"{browser_name}: the script fills the row with the four girls",
              [g["girl"] for g in girls] == ["sayori", "monika", "natsuki", "yuri"])
        check(f"{browser_name}: a girl's box is the canvas and a hop",
              {g["height"] for g in girls} == {215} and {g["width"] for g in girls} == {141},
              f"{girls[0]['width']}x{girls[0]['height']}")
        check(f"{browser_name}: the walk and the mirror run on the host, the hop and the pose on the picture",
              all("ddlc-sticker-walk" in g["host"] and "ddlc-sticker-face" in g["host"] for g in girls)
              and all("ddlc-sticker-hop" in g["sprite"] and "ddlc-sticker-pose" in g["sprite"] for g in girls))
        check(f"{browser_name}: the frames are embedded PNGs", all(g["frame"] == 'url("data:image/png' for g in girls))

        # A girl hops now and then, so the standing picture is taken with the sheet's animations
        # off, which is also the state a reader who asks for less motion sees
        await page.emulate_media(reduced_motion="reduce")
        await page.wait_for_timeout(100)
        rest = Path(workdir) / f"{browser_name}-rest.png"
        await page.locator("#club").screenshot(path=str(rest))
        check(f"{browser_name}: the picture stands on the row's bottom edge", bottom(rest) >= 210,
              f"lowest drawn row {bottom(rest)} of 214")
        await page.emulate_media(reduced_motion="no-preference")
        await page.wait_for_timeout(100)

        box = await page.locator("#club .ddlc-doki").first.bounding_box()
        point = (box["x"] + box["width"] / 2, box["y"] + box["height"] - 30)
        await page.mouse.move(*point)
        await page.wait_for_timeout(60)
        jumping = """() => getComputedStyle(document.querySelector('#club .ddlc-doki i')).animationName"""
        check(f"{browser_name}: the pointer starts the jump", "ddlc-sticker-jump" in await page.evaluate(jumping),
              await page.evaluate(jumping))

        # A hop finishes after the pointer leaves, and the latch keeps it playing that long
        await page.mouse.move(2, 2)
        await page.wait_for_timeout(250)
        held = await page.evaluate(jumping)
        check(f"{browser_name}: the hop plays on after the pointer leaves", "ddlc-sticker-jump" in held, held)
        await page.wait_for_timeout(700)
        ended = await page.evaluate(jumping)
        check(f"{browser_name}: the hop ends and the picture settles", "ddlc-sticker-jump" not in ended, ended)

        # The row written out by hand needs no script to hop, though its hop is cut when the
        # pointer leaves, which is what the sheet can do on its own
        hand = await page.locator("#byhand .ddlc-doki").first.bounding_box()
        await page.mouse.move(hand["x"] + hand["width"] / 2, hand["y"] + hand["height"] - 30)
        await page.wait_for_timeout(60)
        byhand = """() => getComputedStyle(document.querySelector('#byhand .ddlc-doki i')).animationName"""
        check(f"{browser_name}: the hand-written row hops from the sheet alone",
              "ddlc-sticker-jump" in await page.evaluate(byhand), await page.evaluate(byhand))
        check(f"{browser_name}: a hand-written girl is never caught",
              not await page.evaluate("""() => document.querySelector('#byhand .ddlc-doki').classList.contains('is-caught')"""))
        await page.mouse.move(2, 2)
        await page.wait_for_timeout(800)

        # The hop's height, read off the pixels: the jump frozen at its apex and at its landing.
        # Both moments come from the sheet, so a slower hop needs no change here
        apex_at, landing_at = await page.evaluate("""() => {
          const style = getComputedStyle(document.querySelector('#club'))
          return [parseFloat(style.getPropertyValue('--ddlc-sticker-hop-up')),
                  parseFloat(style.getPropertyValue('--ddlc-sticker-hop'))] }""")
        await page.mouse.move(*point)
        await page.wait_for_timeout(60)

        async def frozen(at, name):
            await page.evaluate("""(at) => {
              for (const a of document.getAnimations()) { a.pause(); a.currentTime = at }
              const jump = document.getAnimations().find((a) => a.animationName === 'ddlc-sticker-jump')
              if (jump) jump.currentTime = at }""", at)
            path = Path(workdir) / f"{browser_name}-{name}.png"
            await page.locator("#club").screenshot(path=str(path))
            return path

        apex = await frozen(apex_at, "apex")
        land = await frozen(landing_at - 1, "land")
        rise = bottom(rest) - bottom(apex)
        check(f"{browser_name}: the picture rises by the profile's hop", 33 <= rise <= 47, f"{rise}px of 42px")
        check(f"{browser_name}: it lands where it stood", abs(bottom(land) - bottom(rest)) <= 3,
              f"rest {bottom(rest)}, land {bottom(land)}")

        calm = await browser.new_page(reduced_motion="reduce")
        await calm.goto(url)
        await calm.wait_for_timeout(300)
        still = await calm.evaluate("""() => {
          const host = document.querySelector('#club .ddlc-doki')
          return [getComputedStyle(host).animationName, getComputedStyle(host.querySelector('i')).animationName] }""")
        check(f"{browser_name}: a reader who asks for less motion gets no animation",
              still == ["none", "none"], str(still))
        await browser.close()


def main(dist):
    global DIST
    DIST = Path(dist)
    for name in ("ddlc-dokis.css", "ddlc-dokis.js"):
        if not (DIST / name).is_file():
            print(f"dokis-render: {DIST / name} is missing", file=sys.stderr)
            sys.exit(1)
    httpd = serve()
    url = f"http://127.0.0.1:{httpd.server_address[1]}/"
    with tempfile.TemporaryDirectory() as workdir:
        for browser_name in BROWSERS:
            asyncio.run(run(browser_name, url, workdir))
    httpd.shutdown()
    httpd.server_close()
    print("dokis-render: both browsers draw the club")


if __name__ == "__main__":
    if len(sys.argv) != 2:
        print("usage: dokis-render.py DIR", file=sys.stderr)
        sys.exit(2)
    main(sys.argv[1])
