"""
Renders an RW_2 building index (RW_fnc_biScan output) to an SVG map. Buildings are coloured by role
and each village is a ring at its centre.

Usage: python render_buildings.py <index.txt> [output.svg] [--roads=<road export.txt>]

Standard library only, so it runs on a stock Python install. The export's str() output is valid JSON.
"""
import html
import json
import sys
from pathlib import Path

IMAGE_SIZE = 4096
BACKGROUND = "#1b2430"
ROLES = {
    "home": "#e6c35c",
    "worship": "#c47bff",
    "well": "#4aa3df",
    "market": "#e07a3d",
    "storage": "#8d6e63",
    "military": "#d64545",
    "ruin": "#8a8f98",
    "other": "#5c6b7a",
}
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
    buildings = [dict(row) for row in data["buildings"]]
    villages = [dict(row) for row in data["villages"]]

    world = header["worldSize"]
    scale = IMAGE_SIZE / world

    def point(p):
        return (p[0] * scale, (world - p[1]) * scale)

    out = [
        f'<svg xmlns="http://www.w3.org/2000/svg" width="{IMAGE_SIZE}" height="{IMAGE_SIZE}" viewBox="0 0 {IMAGE_SIZE} {IMAGE_SIZE}">',
        f'<rect width="100%" height="100%" fill="{BACKGROUND}"/>',
    ]

    if "roads" in options:
        roads = load(options["roads"])
        road_map = dict(roads["header"])["map"]
        if road_map.lower() != header["map"].lower():
            print(f"Warning: road export is for {road_map}, index is for {header['map']}.")
        out.append('<g fill="none" stroke-linecap="round" stroke-linejoin="round" opacity="0.35">')
        for line in (dict(item) for item in roads["lines"]):
            style = ROAD_STYLES.get(line["type"])
            if style:
                pts = " ".join(f"{x:.1f},{y:.1f}" for x, y in map(point, line["points"]))
                out.append(f'<polyline points="{pts}" stroke="{style[0]}" stroke-width="{style[1]}"/>')
        out.append("</g>")

    counts = {role: 0 for role in ROLES}
    out.append('<g>')
    for building in buildings:
        role = building["role"]
        counts[role] = counts.get(role, 0) + 1
        x, y = point(building["pos"])
        out.append(f'<circle cx="{x:.1f}" cy="{y:.1f}" r="3" fill="{ROLES.get(role, ROLES["other"])}"/>')
    out.append("</g>")

    out.append('<g fill="none" stroke="#ffffff" stroke-width="1.5">')
    for village in villages:
        x, y = point(village["pos"])
        out.append(f'<circle cx="{x:.1f}" cy="{y:.1f}" r="10"/>')
        if village["name"]:
            out.append(f'<text x="{x + 12:.1f}" y="{y:.1f}" fill="#ffffff" stroke="none" font-family="sans-serif" font-size="14">{html.escape(village["name"])}</text>')
    out.append("</g>")

    shown = [role for role in ROLES if counts.get(role, 0)]
    out.append('<g font-family="sans-serif" font-size="32" fill="#ffffff">')
    out.append(f'<rect x="20" y="10" width="980" height="{150 + len(shown) * 42}" fill="{BACKGROUND}" opacity="0.85"/>')
    out.append(f'<text x="40" y="70" font-size="48">{html.escape(header["map"])} buildings: {len(buildings)} in {len(villages)} villages</text>')
    out.append(f'<text x="40" y="115">Join distance {header["joinDistance"]:g} m</text>')
    for i, role in enumerate(shown):
        y = 165 + i * 42
        out.append(f'<circle cx="55" cy="{y - 10}" r="10" fill="{ROLES[role]}"/>')
        out.append(f'<text x="80" y="{y}">{role} ({counts[role]})</text>')
    out.append("</g></svg>")

    target.write_text("\n".join(out), encoding="utf-8")
    print(f"Wrote {target}: {len(buildings)} buildings, {len(villages)} villages.")


if __name__ == "__main__":
    main()
