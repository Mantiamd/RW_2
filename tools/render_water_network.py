"""
Renders an RW_2 water network export (RW_fnc_wnExportBuild output) to an SVG image. Centerlines are drawn
at their measured channel width and coloured by the kind of water body they belong to.

Usage: python render_water_network.py <export.txt> [output.svg] [--nodes] [--fit] [--min-width=N] [--min-depth=N]

--nodes        draws node markers coloured by kind, and road bridge crossings.
--fit          crops to the area covered by centerlines instead of the whole world.
--min-width=N  greys out lines narrower than N meters at their narrowest point, to preview what a boat type
               could use without rescanning.
--min-depth=N  greys out lines shallower than N meters at their shallowest point.

Standard library only, so it runs on a stock Python install. The export's str() output
is valid JSON, which is why it can be parsed directly.
"""
import json
import math
import sys
from pathlib import Path

IMAGE_SIZE = 4096
BACKGROUND = "#1b2430"
BODY_COLORS = {"sea": "#2f7fd0", "inland": "#30c0b0"}
FILTERED_COLOR = "#4a5260"
CROSSING_COLOR = "#ffd020"
NODE_COLORS = {
    "junction": "#ffffff",
    "deadEnd": "#ff3030",
    "mapEdge": "#ff00ff",
    "loop": "#a0a0a0",
}


def main():
    args = [a for a in sys.argv[1:] if not a.startswith("--")]
    options = dict(a[2:].split("=", 1) for a in sys.argv[1:] if a.startswith("--") and "=" in a)
    show_nodes = "--nodes" in sys.argv
    fit = "--fit" in sys.argv
    min_width = float(options.get("min-width", 0))
    min_depth = float(options.get("min-depth", 0))
    if not args:
        print(__doc__)
        sys.exit(1)

    source = Path(args[0])
    target = Path(args[1]) if len(args) > 1 else source.with_suffix(".svg")
    data = dict(json.loads(source.read_text(encoding="utf-8-sig")))
    header = dict(data["header"])
    bodies = {b["id"]: b for b in (dict(b) for b in data["bodies"])}
    nodes = [dict(n) for n in data["nodes"]]
    lines = [dict(l) for l in data["lines"]]
    crossings = [dict(c) for c in data["crossings"]]

    min_x, min_y, max_x, max_y = 0, 0, header["worldSize"], header["worldSize"]
    if fit and lines:
        # Water often covers a small part of the world, which is unreadable at full-world scale.
        xs = [p[0] for l in lines for p in l["points"]]
        ys = [p[1] for l in lines for p in l["points"]]
        pad = max(max(xs) - min(xs), max(ys) - min(ys), 1) * 0.15
        min_x, min_y, max_x, max_y = min(xs) - pad, min(ys) - pad, max(xs) + pad, max(ys) + pad

    scale = IMAGE_SIZE / max(max_x - min_x, max_y - min_y)
    width = round((max_x - min_x) * scale)
    height = round((max_y - min_y) * scale)

    # Arma Y grows northwards, SVG Y grows downwards.
    def point(p):
        return (p[0] - min_x) * scale, (max_y - p[1]) * scale

    out = [
        f'<svg xmlns="http://www.w3.org/2000/svg" width="{width}" height="{height}" '
        f'viewBox="0 0 {width} {height}">',
        f'<rect width="100%" height="100%" fill="{BACKGROUND}"/>',
    ]

    # Body markers are circles of the body's area, so the relative size of each body is visible.
    out.append('<g fill-opacity="0.18">')
    for body in bodies.values():
        x, y = point(body["pos"])
        r = max(math.sqrt(body["area"] / math.pi) * scale, 2)
        out.append(f'<circle cx="{x:.1f}" cy="{y:.1f}" r="{r:.1f}" fill="{BODY_COLORS.get(body["kind"], "#ffffff")}"/>')
    out.append("</g>")

    usable = 0
    out.append('<g fill="none" stroke-linecap="round">')
    for line in lines:
        passes = line["minWidth"] >= min_width and line["minDepth"] >= min_depth
        usable += passes
        kind = bodies.get(line["body"], {}).get("kind", "")
        color = BODY_COLORS.get(kind, "#ffffff") if passes else FILTERED_COLOR
        pts = line["points"]
        # Each segment is drawn at the narrower of its two ends, so the stroke never overstates the channel.
        for a, b in zip(pts, pts[1:]):
            ax, ay = point(a)
            bx, by = point(b)
            stroke = max(min(a[2], b[2]) * scale, 1.5)
            out.append(f'<line x1="{ax:.1f}" y1="{ay:.1f}" x2="{bx:.1f}" y2="{by:.1f}" '
                       f'stroke="{color}" stroke-width="{stroke:.1f}"/>')
    out.append("</g>")

    if show_nodes:
        out.append("<g>")
        for n in nodes:
            x, y = point(n["pos"])
            out.append(f'<circle cx="{x:.1f}" cy="{y:.1f}" r="4" fill="{NODE_COLORS.get(n["kind"], "#ffffff")}"/>')
        for c in crossings:
            x, y = point(c["pos"])
            out.append(f'<rect x="{x - 5:.1f}" y="{y - 5:.1f}" width="10" height="10" fill="{CROSSING_COLOR}"/>')
        out.append("</g>")

    kinds = sorted({b["kind"] for b in bodies.values()})
    legend = [(f"{kind} ({sum(1 for b in bodies.values() if b['kind'] == kind)} bodies)", BODY_COLORS.get(kind, "#ffffff"))
              for kind in kinds]
    if min_width or min_depth:
        legend.append((f"narrower than {min_width:g} m or shallower than {min_depth:g} m", FILTERED_COLOR))
    if show_nodes:
        legend.extend((kind, color) for kind, color in NODE_COLORS.items())
        legend.append((f"road bridge ({len(crossings)})", CROSSING_COLOR))
    out.append('<g font-family="sans-serif" font-size="36" fill="#ffffff">')
    out.append(f'<text x="40" y="70" font-size="56">{header["map"]} water network: '
               f'{len(lines)} lines ({usable} usable), {len(nodes)} nodes, cell {header["cellSize"]} m</text>')
    for i, (label, color) in enumerate(legend):
        y = 130 + i * 50
        out.append(f'<rect x="40" y="{y - 28}" width="40" height="30" fill="{color}"/>')
        out.append(f'<text x="95" y="{y}">{label}</text>')
    out.append("</g></svg>")

    target.write_text("\n".join(out), encoding="utf-8")
    print(f"Wrote {target}")


if __name__ == "__main__":
    main()
