#!/usr/bin/env python3
"""Hold the club's two outputs to the one profile they come from.

ddlc-dokis.css and ddlc-dokis.qml are written by separate parts of generate.sh, and nothing else
would notice if one of them drifted. This check reads them as a reader does: the numbers in the
Qt Quick file against the custom properties of the stylesheet, the bounces and the keyframe
moments against the profile's own numbers, the frames against their PNG signature, and every name
a rule reads against the names something defines.
"""

import base64
import binascii
import re
import sys

GIRLS = ("sayori", "monika", "natsuki", "yuri")
POSES = ("calm", "excited")

# What the stylesheet takes from a host: the place of a girl in the row and her two frames
HOSTED = {"i", "calm", "excited"}

# The custom property of the stylesheet and the property of the Qt Quick file that carry one
PROFILE = {
    "canvas-w": ("canvasWidth", "px"),
    "canvas-h": ("canvasHeight", "px"),
    "hop-rise": ("hopRise", "px"),
    "hop-up": ("hopUp", "ms"),
    "hop-fall": ("hopFall", "ms"),
    "hop": ("hopDuration", "ms"),
    "leg": ("leg", "ms"),
    "leg-step": ("legStep", "ms"),
    "inset": ("inset", "px"),
}


def fail(message):
    print(f"dokis: {message}", file=sys.stderr)
    sys.exit(1)


def read(path):
    with open(path, encoding="utf-8") as handle:
        return handle.read()


def keyframes(css, name):
    match = re.search(r"^@keyframes %s \{(.*?)^\}" % re.escape(name), css, re.S | re.M)
    if not match:
        fail(f"the stylesheet has no @keyframes {name}")
    return match.group(1)


def moments(body):
    """Every stop of a keyframe block, as (share of the block, height as a share of the canvas)."""
    stops = []
    for line in body.splitlines():
        share = re.match(r"\s*([\d.]+)%", line)
        if not share:
            continue
        height = re.search(r"background-position-y: bottom 0\b", line)
        ratio = re.search(r"bottom calc\(([\d.]+) \*", line)
        stops.append((float(share.group(1)), 0.0 if height else float(ratio.group(1)) if ratio else None))
    return stops


def number(props, name, unit=""):
    value = props.get(f"sticker-{name}")
    if value is None:
        fail(f"the stylesheet declares no --ddlc-sticker-{name}")
    match = re.fullmatch(r"(\d+(?:\.\d+)?)%s" % unit, value)
    if not match:
        fail(f"--ddlc-sticker-{name} is {value!r}, not a number in {unit or 'nothing'}")
    return float(match.group(1))


def main(css_path, qml_path):
    css = read(css_path)
    qml = read(qml_path)

    props = {}
    for name, value in re.findall(r"^\s*--ddlc-([a-z0-9-]+):\s*([^;]+);", css, re.M):
        props.setdefault(name, value.strip())

    # The Qt Quick file carries the same numbers as the stylesheet
    qml_values = {name: float(value) for name, value in
                  re.findall(r"readonly property (?:int|real) (\w+):\s*(-?\d+(?:\.\d+)?)", qml)}
    if not qml_values:
        fail(f"{qml_path} declares no numbers")
    for prop, (name, unit) in PROFILE.items():
        sheet = number(props, prop, unit)
        if name not in qml_values:
            fail(f"the Qt Quick file declares no {name}")
        # Qt Quick takes integer milliseconds; the sheet keeps the arithmetic's decimals
        if round(sheet) != round(qml_values[name]):
            fail(f"--ddlc-sticker-{prop} is {sheet:g} and {name} is {qml_values[name]:g}")

    # The profile's own arithmetic
    hop_up = number(props, "hop-up", "ms")
    fall = number(props, "hop-fall", "ms")
    hop = number(props, "hop", "ms")
    rise = number(props, "hop-rise", "px")
    height = number(props, "canvas-h", "px")
    width = number(props, "canvas-w", "px")
    inset = number(props, "inset", "px")
    round_ = number(props, "round", "ms")
    bounce = number(props, "bounce-ratio")
    idle_min, idle_max = qml_values.get("idleMin"), qml_values.get("idleMax")
    if idle_min is None or idle_max is None:
        fail("the Qt Quick file declares no idle gap")
    if hop != hop_up + fall:
        fail(f"a hop of {hop:g}ms is not {hop_up:g}ms up and {fall:g}ms down")
    if round_ != 2 * (idle_min + idle_max):
        fail(f"a round of {round_:g}ms is not four mean gaps of {idle_min:g}..{idle_max:g}ms")
    if hop > round_:
        fail(f"a hop of {hop:g}ms does not fit the round of {round_:g}ms")
    if not 0 < bounce < 1:
        fail(f"--ddlc-sticker-bounce-ratio is {bounce}, not between 0 and 1")

    # The ratios the host scales the canvas with are the profile's sizes over its height
    for name, want in (
        ("width-ratio", width / height),
        ("box-ratio", (height + rise) / height),
        ("rise-ratio", rise / height),
        ("inset-ratio", inset / height),
        ("span-ratio", (width + 2 * inset) / height),
    ):
        try:
            got = float(props.get(f"sticker-{name}", ""))
        except ValueError:
            fail(f"--ddlc-sticker-{name} is not a number")
        if abs(got - want) > 1e-6:
            fail(f"--ddlc-sticker-{name} is {got}, not {want:.6f}")

    # The drop splits the way a ball's bounces split it: the first fall lasts as long as the rest
    # of a geometric series whose ratio is the bounce, and every arc follows from that
    drop = fall / (1 + 2 * bounce + 2 * bounce**2)
    times = [
        0,
        hop_up,
        hop_up + drop,
        hop_up + drop + bounce * drop,
        hop_up + drop + 2 * bounce * drop,
        hop_up + drop + 2 * bounce * drop + bounce**2 * drop,
        hop_up + fall,
    ]
    heights = [0, rise, 0, rise * bounce**2, 0, rise * bounce**4, 0]

    # The Qt Quick file's bounces are the same heights and the up legs of the same arcs
    # Qt Quick keeps whole milliseconds and two decimals of a pixel, so a slack of that size is
    # the question "the same number", not a weaker one
    for name, want, slack in (
        ("hopDrop", drop, 0.5),
        ("bounceRatio", bounce, 0.01),
        ("bounce1Rise", heights[3], 0.01),
        ("bounce1Up", bounce * drop, 0.5),
        ("bounce2Rise", heights[5], 0.01),
        ("bounce2Up", bounce**2 * drop, 0.5),
    ):
        if name not in qml_values:
            fail(f"the Qt Quick file declares no {name}")
        if abs(qml_values[name] - want) > slack:
            fail(f"{name} is {qml_values[name]:g}, not {want:g}")

    # Every moment of both hop keyframes, and the height of every stop
    for name, span in (("ddlc-sticker-hop", round_), ("ddlc-sticker-jump", hop)):
        stops = moments(keyframes(css, name))
        if len(stops) != len(times):
            fail(f"{name} has {len(stops)} stops, not {len(times)}")
        for (share, ratio), time, want in zip(stops, times, heights):
            if abs(share - time * 100 / span) > 1e-3:
                fail(f"{name} has a stop at {share}%, not {time * 100 / span:.4f}%")
            if ratio is None:
                fail(f"{name} has a stop at {share}% with no height")
            if abs(ratio - want / height) > 1e-5:
                fail(f"{name} rises {ratio} of the canvas at {share}%, not {want / height:.6f}")

    # Every frame, as a PNG, once per girl and pose
    frames = dict(((girl, pose), data) for girl, pose, data in re.findall(
        r"--ddlc-(\w+)-sticker-(calm|excited): url\(\"data:image/png;base64,([A-Za-z0-9+/=]+)\"\);",
        css))
    for girl in GIRLS:
        for pose in POSES:
            data = frames.get((girl, pose))
            if data is None:
                fail(f"the stylesheet carries no {girl} {pose} frame")
            try:
                png = base64.b64decode(data, validate=True)
            except binascii.Error:
                fail(f"the {girl} {pose} frame is not base64")
            if not png.startswith(b"\x89PNG\r\n\x1a\n"):
                fail(f"the {girl} {pose} frame is not a PNG")

    # Every name a rule reads, something defines
    defined = set(re.findall(r"--ddlc-([a-z0-9-]+):", css))
    defined |= set(re.findall(r"@property --ddlc-([a-z0-9-]+)", css))
    for name in sorted(set(re.findall(r"var\(--ddlc-([a-z0-9-]+)", css))):
        if name not in defined and name not in HOSTED:
            fail(f"a rule reads --ddlc-{name}, which nothing defines")

    print(f"dokis: the profile, its bounces, the keyframe moments and {len(frames)} frames agree")


if __name__ == "__main__":
    if len(sys.argv) != 3:
        print("usage: dokis.py ddlc-dokis.css ddlc-dokis.qml", file=sys.stderr)
        sys.exit(2)
    main(sys.argv[1], sys.argv[2])
