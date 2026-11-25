"""
Renders an RW_2 flat area scan (RW_fnc_faScan output) to an SVG heat map. Each scanned spot is a
square coloured by the largest circle that fits there; hotter colours mean room for bigger compositions.

Usage: python render_flat_areas.py <scan.txt> [output.svg] [--max-height=N] [--roads=<road export.txt>]

--max-height=N  only counts fits whose height difference is at most N meters, to preview a stricter
                limit than the scan used without rescanning.
--roads=FILE    draws a road network export of the same map on top, for orientation.

Standard library only, so it runs on a stock Python install. The export's str() output
is valid JSON, which is why it can be parsed directly.
"""
import json
import sys
from pathlib import Path

IMAGE_SIZE = 4096
BACKGROUND = "#1b2430"
# Cool to hot, picked by the radius' position in the scan's radius list.
RAMP = ["#2c7bb6", "#00a6ca", "#00ccbc", "#90eb9d", "#ffff8c", "#f9d057", "#f29e2e", "#e76818", "#d7191c"]
ROAD_STYLES = {"MAIN ROAD": ("#ffffff", 3.0), "ROAD": ("#d0d0d0", 2.0), "TRACK": ("#909090", 1.2)}


def load(path):
    return dict(json.loads(Path(path).read_text(encoding="utf-8-sig")))


def site_fits(site):
    # Format 1 stored only the largest passing radius.
    if "fits" in site:
        return site["fits"]
    return [[site["radius"], site["heightDiff"], site["slope"]]]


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
    sites = [dict(s) for s in data["sites"]]
    radii = sorted(header["radii"])
    max_height = float(options.get("max-height", header["maxHeightDiff"]))

    world = header["worldSize"]
    step = header["step"]
    scale = IMAGE_SIZE / world
    size = round(world * scale)
    cell = step * scale
    # Format 3 scans keep only spaced-out sites; older scans list every passing grid spot.
    thinned = header.get("spacing", 0) > 0

    if len(radii) == 1:
        colors = {radii[0]: RAMP[-1]}
    else:
        colors = {r: RAMP[round(i * (len(RAMP) - 1) / (len(radii) - 1))] for i, r in enumerate(radii)}

    # Arma Y grows northwards, SVG Y grows downwards.
    def point(p):
        return (p[0] * scale, (world - p[1]) * scale)

    out = [
        f'<svg xmlns="http://www.w3.org/2000/svg" width="{size}" height="{size}" viewBox="0 0 {size} {size}">',
        f'<rect width="100%" height="100%" fill="{BACKGROUND}"/>',
        '<g shape-rendering="crispEdges">',
    ]
    counts = {r: 0 for r in radii}
    for site in sites:
        fitting = [f[0] for f in site_fits(site) if f[1] <= max_height]
        if not fitting:
            continue
        radius = max(fitting)
        counts[radius] += 1
        x, y = point(site["pos"])
        if thinned:
            # Thinned sites are spread out, so each is drawn as the circle that fits there (at least 2 px).
            out.append(f'<circle cx="{x:.1f}" cy="{y:.1f}" r="{max(radius * scale, 2):.1f}" fill="{colors[radius]}"/>')
        else:
            out.append(f'<rect x="{x - cell / 2:.1f}" y="{y - cell / 2:.1f}" width="{cell:.1f}" height="{cell:.1f}" '
                       f'fill="{colors[radius]}"/>')
    out.append("</g>")

    if "roads" in options:
        roads = load(options["roads"])
        road_map = dict(roads["header"])["map"]
        if road_map.lower() != header["map"].lower():
            print(f"Warning: road export is for {road_map}, scan is for {header['map']}.")
        out.append('<g fill="none" stroke-linecap="round" stroke-linejoin="round" opacity="0.6">')
        for line in (dict(l) for l in roads["lines"]):
            style = ROAD_STYLES.get(line["type"])
            if style:
                pts = " ".join(f"{x:.1f},{y:.1f}" for x, y in map(point, line["points"]))
                out.append(f'<polyline points="{pts}" stroke="{style[0]}" stroke-width="{style[1]}"/>')
        out.append("</g>")

    shown = sum(counts.values())
    out.append(f'<g font-family="sans-serif" font-size="36" fill="#ffffff">')
    out.append(f'<rect x="20" y="10" width="1180" height="{160 + len(radii) * 50}" fill="{BACKGROUND}" opacity="0.8"/>')
    out.append(f'<text x="40" y="70" font-size="56">{header["map"]} flat areas: {shown} sites</text>')
    out.append(f'<text x="40" y="120">Height difference max {max_height:g} m, slope max {header["maxSlope"]:g} deg, '
               f'step {step:g} m</text>')
    for i, r in enumerate(reversed(radii)):
        y = 180 + i * 50
        out.append(f'<rect x="40" y="{y - 28}" width="40" height="30" fill="{colors[r]}"/>')
        out.append(f'<text x="95" y="{y}">Fits {r:g} m radius ({counts[r]})</text>')
    out.append("</g></svg>")

    target.write_text("\n".join(out), encoding="utf-8")
    print(f"Wrote {target}: {shown} sites shown.")


if __name__ == "__main__":
    main()
