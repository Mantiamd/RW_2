"""
Renders an RW_2 road network export (RW_fnc_rnExportBuild output) to an SVG image.

Usage: python render_road_network.py <export.txt> [output.svg] [--nodes] [--fit]

--nodes  draws node markers coloured by kind.
--fit    crops to the area covered by roads instead of the whole world.

Standard library only, so it runs on a stock Python install. The export's str() output
is valid JSON, which is why it can be parsed directly.
"""
import json
import sys
from pathlib import Path

IMAGE_SIZE = 4096

# Drawn in this order so major roads sit on top of minor ones.
TYPE_STYLES = [
    ("HIDE", "#c060ff", 1.5),
    ("TRAIL", "#3a9a3a", 1.0),
    ("TRACK", "#8b5a2b", 1.5),
    ("ROAD", "#e0c020", 2.5),
    ("MAIN ROAD", "#ff7f00", 4.0),
]
BRIDGE_COLOR = "#2080ff"
NODE_COLORS = {
    "junction": "#ffffff",
    "deadEnd": "#ff3030",
    "mapEdge": "#ff00ff",
    "typeChange": "#00e0e0",
    "loop": "#a0a0a0",
}


def main():
    args = [a for a in sys.argv[1:] if not a.startswith("--")]
    show_nodes = "--nodes" in sys.argv
    fit = "--fit" in sys.argv
    if not args:
        print(__doc__)
        sys.exit(1)

    source = Path(args[0])
    target = Path(args[1]) if len(args) > 1 else source.with_suffix(".svg")
    data = dict(json.loads(source.read_text(encoding="utf-8-sig")))
    header = dict(data["header"])
    nodes = [dict(n) for n in data["nodes"]]
    lines = [dict(l) for l in data["lines"]]

    min_x, min_y, max_x, max_y = 0, 0, header["worldSize"], header["worldSize"]
    if fit:
        # Some maps only have roads in a small part of the world, which is unreadable at full-world scale.
        xs = [p[0] for l in lines for p in l["points"]]
        ys = [p[1] for l in lines for p in l["points"]]
        pad = max(max(xs) - min(xs), max(ys) - min(ys)) * 0.15
        min_x, min_y, max_x, max_y = min(xs) - pad, min(ys) - pad, max(xs) + pad, max(ys) + pad

    scale = IMAGE_SIZE / max(max_x - min_x, max_y - min_y)
    width = round((max_x - min_x) * scale)
    height = round((max_y - min_y) * scale)

    # Arma Y grows northwards, SVG Y grows downwards.
    def point(p):
        return f"{(p[0] - min_x) * scale:.1f},{(max_y - p[1]) * scale:.1f}"

    def polyline(l, color, width):
        pts = " ".join(point(p) for p in l["points"])
        return f'<polyline points="{pts}" stroke="{color}" stroke-width="{width}"/>'

    out = [
        f'<svg xmlns="http://www.w3.org/2000/svg" width="{width}" height="{height}" '
        f'viewBox="0 0 {width} {height}">',
        f'<rect width="100%" height="100%" fill="#1b2430"/>',
        '<g fill="none" stroke-linecap="round" stroke-linejoin="round">',
    ]
    counts = {}
    for road_type, color, width in TYPE_STYLES:
        typed = [l for l in lines if l["type"] == road_type]
        counts[road_type] = len(typed)
        out.extend(polyline(l, color, width) for l in typed)
    out.extend(polyline(l, BRIDGE_COLOR, 5) for l in lines if l["bridge"])
    out.append("</g>")

    if show_nodes:
        out.append("<g>")
        for n in nodes:
            x, y = point(n["pos"]).split(",")
            out.append(f'<circle cx="{x}" cy="{y}" r="3" fill="{NODE_COLORS.get(n["kind"], "#ffffff")}"/>')
        out.append("</g>")

    legend = [(f"{t} ({counts[t]})", c) for t, c, _ in reversed(TYPE_STYLES)]
    legend.append(("Bridge", BRIDGE_COLOR))
    if show_nodes:
        legend.extend((kind, color) for kind, color in NODE_COLORS.items())
    out.append(f'<g font-family="sans-serif" font-size="36" fill="#ffffff">')
    out.append(f'<text x="40" y="70" font-size="56">{header["map"]} road network: '
               f'{len(lines)} lines, {len(nodes)} nodes</text>')
    for i, (label, color) in enumerate(legend):
        y = 130 + i * 50
        out.append(f'<rect x="40" y="{y - 28}" width="40" height="30" fill="{color}"/>')
        out.append(f'<text x="95" y="{y}">{label}</text>')
    out.append("</g></svg>")

    target.write_text("\n".join(out), encoding="utf-8")
    print(f"Wrote {target}")


if __name__ == "__main__":
    main()
