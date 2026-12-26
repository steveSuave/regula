#!/usr/bin/env python3
"""Draws the app icon and writes every size the web, Android and iOS ship.

    python3 tool/icons/build_icons.py

The figure is the tangent-chord theorem: a chord from the point where the
circle touches its tangent, and the tangent is a ruler (a *regula*). Needs
Chrome (or $CHROME) to rasterize the SVG and ImageMagick to scale it.
"""
import os
import subprocess
import tempfile
from math import cos, radians, sin
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
CHROME = os.environ.get(
    'CHROME', '/Applications/Google Chrome.app/Contents/MacOS/Google Chrome')

RULER, SEGMENT, CIRCLE, GROUND, CHORD = (
    '#B5482F', '#7DB87A', '#1F5FA8', '#F7E8D8', '#2A211C')
CX, CY, R = 256, 226, 160  # the circle, in a 512 box
RULER_WIDTH = 356
CHORD_ANGLE = 60  # between the ruler and the chord, in degrees
# From this many pixels down, thicker strokes and no ruler markings.
BOLD_UP_TO = 60


def figure(bold, ruler):
    """The figure, with a ruler [ruler] units high, centred in the box."""
    stroke, mark = (26, 84) if bold else (14, 62)
    ty = CY + R  # the point of tangency is (CX, ty)
    a = radians(CHORD_ANGLE)
    ex, ey = CX + 2 * R * sin(a) * cos(a), ty - 2 * R * sin(a) ** 2
    mx, my = CX + mark * cos(a), ty - mark * sin(a)
    parts = [
        f'<path fill="{SEGMENT}" d="M{CX} {ty}'
        f'A{R} {R} 0 0 0 {ex:.2f} {ey:.2f}Z"/>',
        f'<path fill="{CIRCLE}" d="M{CX} {ty}L{mx:.2f} {my:.2f}'
        f'A{mark} {mark} 0 0 0 {CX - mark} {ty}Z"/>',
        f'<circle cx="{CX}" cy="{CY}" r="{R}" fill="none" stroke="{CIRCLE}" '
        f'stroke-width="{stroke}"/>',
        f'<path d="M{CX} {ty}L{ex:.2f} {ey:.2f}" stroke="{CHORD}" '
        f'stroke-width="{stroke}" stroke-linecap="round"/>',
        f'<rect x="{CX - RULER_WIDTH / 2:g}" y="{ty}" width="{RULER_WIDTH}" '
        f'height="{ruler}" rx="6" fill="{RULER}"/>',
    ]
    if not bold:
        for i in range(-4, 5):
            length = round(ruler * (.54 if i % 2 == 0 else .33))
            parts.append(
                f'<rect x="{CX + i * 36 - 4}" y="{ty + ruler - length}" '
                f'width="8" height="{length + 1}" fill="{GROUND}"/>')
    lift = 6 + (54 - ruler) / 2
    return f'<g transform="translate(0 {lift:g})">{"".join(parts)}</g>'


def svg(bold=False, ruler=30, corner=112, scale=1.0, crop=0):
    """One icon. [corner] 0 is a full square, for platforms that mask."""
    side = 512 - 2 * crop
    shift = 256 * (1 - scale)
    return (
        f'<svg xmlns="http://www.w3.org/2000/svg" '
        f'viewBox="{crop} {crop} {side} {side}">'
        f'<rect x="{crop}" y="{crop}" width="{side}" height="{side}" '
        f'rx="{corner}" fill="{GROUND}"/>'
        f'<g transform="translate({shift:g} {shift:g}) scale({scale:g})">'
        f'{figure(bold, ruler)}</g></svg>\n')


def rasterize(source, folder, name):
    page = folder / f'{name}.html'
    page.write_text(
        '<style>body{margin:0}svg{display:block;width:1024px}</style>' + source)
    out = folder / f'{name}.png'
    subprocess.run(
        [CHROME, '--headless', '--disable-gpu', '--hide-scrollbars',
         f'--user-data-dir={folder / "profile"}',
         '--default-background-color=00000000', '--window-size=1024,1024',
         f'--screenshot={out}', page.as_uri()],
        check=True, capture_output=True)
    return out


def write(master, path, size, opaque=False):
    flat = ['-background', GROUND, '-alpha', 'remove', '-alpha', 'off']
    subprocess.run(
        ['magick', master, '-resize', f'{size}x{size}',
         *(flat if opaque else []), '-strip',
         f'PNG{24 if opaque else 32}:{ROOT / path}'], check=True)


def main():
    (ROOT / 'tool/icons/icon.svg').write_text(svg())
    with tempfile.TemporaryDirectory(ignore_cleanup_errors=True) as tmp:
        def master(name, **options):
            return rasterize(svg(**options), Path(tmp), name)

        rounded = master('rounded')
        rounded_bold = master('rounded_bold', bold=True)
        square = master('square', corner=0)
        square_bold = master('square_bold', bold=True, corner=0)
        # A mask may keep only the middle 80%, as a circle.
        maskable = master('maskable', corner=0, scale=.82)
        # A thin ruler vanishes in a tab, and so does a wide margin.
        favicon = master('favicon', bold=True, ruler=54, corner=80, crop=36)

        write(favicon, 'web/favicon.png', 32)
        for size in (192, 512):
            write(rounded, f'web/icons/Icon-{size}.png', size)
            write(maskable, f'web/icons/Icon-maskable-{size}.png', size,
                  opaque=True)
        write(square, 'web/icons/apple-touch-icon.png', 180, opaque=True)

        for density, size in dict(
                mdpi=48, hdpi=72, xhdpi=96, xxhdpi=144, xxxhdpi=192).items():
            write(rounded_bold if size <= BOLD_UP_TO else rounded,
                  f'android/app/src/main/res/mipmap-{density}/ic_launcher.png',
                  size)

        folder = 'ios/Runner/Assets.xcassets/AppIcon.appiconset'
        for path in sorted((ROOT / folder).glob('Icon-App-*.png')):
            points, times = path.stem.removeprefix('Icon-App-').split('@')
            size = round(float(points.split('x')[0]) * int(times[:-1]))
            write(square_bold if size <= BOLD_UP_TO else square,
                  f'{folder}/{path.name}', size, opaque=True)


if __name__ == '__main__':
    main()
