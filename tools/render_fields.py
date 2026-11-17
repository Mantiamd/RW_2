"""
Renders an RW_2 field index (RW_fnc_fiScan output) to an SVG map. Each field is its fitted rectangle.

Usage: python render_fields.py <index.txt> [output.svg] [--roads=<road export.txt>] [--buildings=<building index.txt>]

Standard library only, so it runs on a stock Python install. The export's str() output is valid JSON.
"""
import html
import json
import sys
from pathlib import Path

IMAGE_SIZE = 4096
BACKGROUND = "#1b2430"
FIELD = "#d6c15a"
ROAD_STYLES = {"MAIN ROAD": ("#ffffff", 3.0), "ROAD": ("#d0d0d0", 2.0), "TRACK": ("#909090", 1.2)}


def load(path):
    return dict(json.loads(Path(path).read_text(encoding="utf-8-sig")))


def main():
    args = [a for a in sys.argv[1:] if not a.startswith("--")]
    options = dict(a[2:].split("=", 1) for a in sys.argv[1:] if a.startswith("--") and "=" in a)
    if not args:
        print(__doc__)
        sys.exit(1)

    source = Path(args[0])
    target = Path(args[1]) if len(args) > 1 else source.with_suffix(".svg")
    data = load(source)
    header = dict(data["header"])
    fields = [dict(row) for row in data["fields"]]

    world = header["worldSize"]
    scale = IMAGE_SIZE / world

    def point(p):
        return (p[0] * scale, (world - p[1]) * scale)

    def overlay(path, label):
        loaded = load(path)
        other = dict(loaded["header"])["map"]
        if other.lower() != header["map"].lower():
            print(f"Warning: {label} is for {other}, index is for {header['map']}.")
        return loaded

    out = [
        f'<svg xmlns="http://www.w3.org/2000/svg" width="{IMAGE_SIZE}" height="{IMAGE_SIZE}" viewBox="0 0 {IMAGE_SIZE} {IMAGE_SIZE}">',
        f'<rect width="100%" height="100%" fill="{BACKGROUND}"/>',
    ]

    if "roads" in options:
        roads = overlay(options["roads"], "road export")
        out.append('<g fill="none" stroke-linecap="round" stroke-linejoin="round" opacity="0.35">')
        for line in (dict(item) for item in roads["lines"]):
            style = ROAD_STYLES.get(line["type"])
            if style:
                pts = " ".join(f"{x:.1f},{y:.1f}" for x, y in map(point, line["points"]))
                out.append(f'<polyline points="{pts}" stroke="{style[0]}" stroke-width="{style[1]}"/>')
        out.append("</g>")

    if "buildings" in options:
        buildings = overlay(options["buildings"], "building index")
        out.append('<g fill="#8fb4d4">')
        for building in (dict(item) for item in buildings["buildings"]):
            x, y = point(building["pos"])
            out.append(f'<circle cx="{x:.1f}" cy="{y:.1f}" r="2.5"/>')
        out.append("</g>")

    out.append(f'<g fill="{FIELD}" fill-opacity="0.55" stroke="{FIELD}" stroke-width="1">')
    for field in fields:
        pts = " ".join(f"{x:.1f},{y:.1f}" for x, y in map(point, field["corners"]))
        out.append(f'<polygon points="{pts}"/>')
    out.append("</g>")

    surfaces = ", ".join(header.get("surfaces", [])) or "none"
    out.append('<g font-family="sans-serif" font-size="32" fill="#ffffff">')
    out.append(f'<rect x="20" y="10" width="1400" height="160" fill="{BACKGROUND}" opacity="0.85"/>')
    out.append(f'<text x="40" y="70" font-size="48">{html.escape(str(header["map"]))} fields: {len(fields)}</text>')
    out.append(f'<text x="40" y="120">Step {header["step"]:g} m. Detection {html.escape(str(header["detection"]))}. Surfaces {html.escape(surfaces)}</text>')
    out.append("</g></svg>")

    target.write_text("\n".join(out), encoding="utf-8")
    print(f"Wrote {target}: {len(fields)} fields.")


if __name__ == "__main__":
    main()
