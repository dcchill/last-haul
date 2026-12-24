"""Bind a Richmond parcel survey to the inner edges of four imported street corridors.

Run as a module from the project root with the tools/geo environment. The trace
selects vertices of the original GeoWorld lines. It cannot supply coordinates.
"""

from __future__ import annotations

import argparse
import json
import math
import re
from dataclasses import dataclass
from hashlib import sha256
from html import escape
from pathlib import Path

from shapely import LineString, Point, Polygon, box, union_all

from tools.geo.geoworld.grid import GridSpec

from .parcel import _by_id, _corridors, _numbers, _require, validate_block

# Order follows the perimeter clockwise in map view (+z south). Accept local
# abbreviated street names, including N/S on either side of Main.
SIDES = {
    "north": ("East Broad Street", r"(?:east|e) broad st(?:reet)?"),
    "east": ("21st Street", r"(?:(?:north|south|n|s) )?21st st(?:reet)?"),
    "south": ("East Canal Street", r"(?:east|e) canal st(?:reet)?"),
    "west": ("9th Street", r"(?:(?:north|south|n|s) )?9th st(?:reet)?"),
}


def _digest(doc):
    data = json.dumps(doc, sort_keys=True, separators=(",", ":"), allow_nan=False)
    return sha256(data.encode("utf-8")).hexdigest()


def _survey_hash(roads):
    return _digest(
        {
            "coordinates": roads["coordinate_system"],
            "fixture": roads.get("fixture", False),
            "roads": _by_id(roads["roads"], "road"),
        }
    )


@dataclass(frozen=True)
class Boundary:
    polygon: Polygon
    survey: str
    fixture: bool
    id: str
    record: dict

    def check_survey(self, roads):
        _require(_survey_hash(roads) == self.survey, "boundary belongs to a different road survey")

    def check_polygon(self, points, label):
        for p in points:
            _numbers(list(p), 2, label)
        shape = Polygon(points)
        _require(shape.is_valid and shape.area > 0, f"{label} invalid polygon")
        # A concave street bend can cut an edge even if all corners are inside.
        _require(self.polygon.covers(shape), f"{label} crosses the Richmond boundary")

    def check_features(self, features):
        """Check map-space points, routes, and polygons in x,z metres without clipping them."""
        for label, feature in _by_id(features, "feature").items():
            kind, coords = feature["kind"], feature["xz"]
            if kind == "polygon":
                self.check_polygon(coords, label)
                continue
            if kind == "point":
                shape = Point(_numbers(coords, 2, label))
            else:
                _require(kind == "route" and len(coords) >= 2, f"{label} invalid route or unknown kind")
                shape = LineString([_numbers(p, 2, label) for p in coords])
            _require(shape.is_valid and self.polygon.covers(shape), f"{label} outside Richmond boundary")


def _alignment(roads, manifest):
    cs = roads["coordinate_system"]
    _require(
        manifest.get("schema") == "lasthaul-geo-manifest/1"
        and manifest.get("validation", {}).get("passed") is True,
        "need a validated GeoWorld package",
    )
    _require(cs == manifest["coordinate_system"], "coordinate system differs from survey")
    grid = GridSpec.from_dict(manifest["grid"])
    source, transform = manifest["source"], manifest["transform"]
    _require(
        grid.crs.is_projected
        and grid.crs.axis_info[0].unit_name == "metre"
        and source["projected_crs"]["wkt"] == grid.work_crs
        and source["source_crs"],
        "missing or inconsistent source CRS",
    )
    _require(
        list(grid.local_bounds()) == cs["local_bounds"]
        and grid.origin == cs["origin"]["mode"]
        and transform["origin_mode"] == grid.origin
        and transform["offset_ox_oz"] == list(grid.offset)
        and transform["sx"] == grid.sx
        and transform["sz"] == grid.sz
        and grid.sx > 0
        and math.isclose(grid.sx, grid.sz),
        "inconsistent or stretched map transform",
    )
    _numbers([cs["vertical_scale"], cs["y_offset_elevation_m"]], 2, "height transform")
    _require(cs["vertical_scale"] > 0, "invalid vertical scale")
    _require(
        manifest["layers"]["counts"]["roads"] == sum(r["category"] == "road" for r in roads["roads"]),
        "road count differs from survey",
    )
    _require(
        manifest["sources"]["elevation"] and manifest["sources"]["openstreetmap"],
        "missing street or elevation provenance",
    )
    return {
        "grid": grid.to_dict(),
        "transform": transform,
        "coordinate_system": cs,
        "source_crs": source["source_crs"],
        "licensing": manifest["licensing"],
        "elevation": [{"file": s["file"], "sha256": s["sha256"]} for s in manifest["sources"]["elevation"]],
        "streets": [
            {k: v for k, v in s.items() if k in ("provider", "url", "acquired_utc", "bbox_lonlat")}
            for s in manifest["sources"]["openstreetmap"]
        ],
    }


def _canal_alignment(rows):
    """No through street east of 14th. Keep the cut north of Canal's 9th–12th bearing."""

    def crossing(number, street="East Canal Street"):
        def points(name):
            return {
                (x, z)
                for r in rows.values()
                if r["name"] == name and r["category"] == "road"
                for x, _, z in r["points_original"]
            }

        matches = points(street) & points("South " + number + " Street")
        _require(len(matches) == 1, f"unresolved {street} at South {number}")
        return list(matches.pop())

    a, b, c, d = crossing("9th"), crossing("12th"), crossing("14th"), crossing("21st", "East Cary Street")
    _require(
        a[0] < b[0] < c[0] < d[0] and (d[1] - c[1]) * (b[0] - a[0]) <= (b[1] - a[1]) * (d[0] - c[0]),
        "continuation would expand beyond East Canal alignment",
    )
    # Inherit the terminal half-width as a conservative setback. No road is created.
    terminal = [
        r
        for r in rows.values()
        if r["name"] == "East Canal Street" and any([x, z] == c for x, _, z in r["points_original"])
    ]
    _require(
        len(terminal) == 1 and c in [terminal[0]["points_original"][i][::2] for i in (0, -1)],
        "Canal no longer terminates at 14th, retrace the southern boundary",
    )
    return [d, c], terminal[0]["width"]["game_m"]


def compile_boundary(roads: dict, manifest: dict, trace: dict) -> Boundary:
    _corridors(roads)
    alignment = _alignment(roads, manifest)
    rows = _by_id(roads["roads"], "road")
    _require(trace.keys() == SIDES.keys(), "trace needs north, east, south and west")
    center, spans, reserved = [], [], []
    for side, (label, pattern) in SIDES.items():
        _require(isinstance(trace[side], list) and trace[side], f"missing {label} trace")
        for entry in trace[side]:
            if entry == "canal_alignment" and side == "south":
                path, span = _canal_alignment(rows)
                _require(center[-1] == path[0], "align Canal only from South 21st at East Cary")
                spans.append(
                    {
                        "side": side,
                        "road": None,
                        "name": "Canal alignment",
                        "xz": path,
                        "game_m": span,
                        "width_source": "terminal setback",
                    }
                )
                center.append(path[1])
                reserved.append(LineString(path).buffer(span / 2))
                continue
            _require(isinstance(entry, list) and len(entry) == 3, f"{label} needs [id, start, end]")
            key, start, end = entry
            _require(key in rows, f"missing {label} road {key}")
            row = rows[key]
            name = " ".join((row.get("name") or "").lower().replace(".", "").split())
            _require(
                row["category"] == "road" and re.fullmatch(pattern, name),
                f"{key} is not on {label}, resolve the corridor before placing parcels",
            )
            line = row["points_original"]
            _require(
                all(type(i) is int and 0 <= i < len(line) for i in (start, end)) and start != end,
                f"{key} invalid original vertex range",
            )
            step = 1 if start < end else -1
            path = [[line[i][0], line[i][2]] for i in range(start, end + step, step)]
            _require(not center or center[-1] == path[0], f"unresolved gap before {key}")
            center.extend(path[1:] if center else path)
            width = row["width"]
            spans.append(
                {
                    "side": side,
                    "road": key,
                    "name": row["name"],
                    "vertices": [start, end],
                    "xz": path,
                    "game_m": width["game_m"],
                    "width_source": width["source"],
                }
            )
            reserved.append(LineString(path).buffer(width["game_m"] / 2, join_style="mitre"))

    _require(center[0] == center[-1], "trace does not close on the same surveyed vertex")
    outer = Polygon(center)
    _require(
        outer.is_valid and outer.area > 0 and outer.exterior.is_ccw,
        "trace must be simple and clockwise on the x,z map",
    )
    _require(box(*roads["coordinate_system"]["local_bounds"]).covers(outer), "trace beyond survey")
    inner = outer.difference(union_all(reserved))
    _require(
        isinstance(inner, Polygon) and inner.area > 0 and inner.is_valid and not inner.interiors,
        "street widths leave a split, empty or perforated area",
    )
    fixture = bool(roads.get("fixture") or manifest.get("fixture"))
    survey = _survey_hash(roads)
    estimated = sorted({s["road"] for s in spans if s["road"] and s["width_source"] != "tag"})
    record = dict(
        schema="puas-richmond-boundary/1",
        fixture=fixture,
        roads_sha256=survey,
        **alignment,
        corridors=spans,
        polygon_xz=[list(p) for p in inner.exterior.coords],
        area_m2=inner.area,
        estimated_widths=estimated,
    )
    record["id"] = _digest(record)
    return Boundary(inner, survey, fixture, record["id"], record)


def overhead(boundary, lots, planning=None):
    """Review sheet with north up, named corridors and proposed parcel footprints."""
    doc = boundary.record
    spans = doc["corridors"]
    lines = [LineString(s["xz"]) for s in spans]
    x0, z0, x1, z1 = union_all(lines).bounds
    scale = min(1024 / (x1 - x0), 676 / (z1 - z0))
    title = "ISOLATED TEST ONLY" if boundary.fixture else "Richmond  /  Eastern Downtown"

    def screen(x, z):
        return (640 + scale * (x - (x0 + x1) / 2), 436 + scale * (z - (z0 + z1) / 2))

    def pts(points):
        return " ".join(f"{u:.2f},{v:.2f}" for u, v in (screen(x, z) for x, z in points))

    svg = [
        '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 1280 896" font-family="sans-serif" fill="#17382e">',
        '<rect width="1280" height="896" fill="#faf8f4"/>',
        f'<text x="34" y="44" font-size="30" font-weight="bold">{title}</text>',
        f'<text x="36" y="74" font-size="16">Inner boundary · {boundary.polygon.area / 10000:.2f} ha · {boundary.id[:12]}</text>',
        '<text x="1180" y="49" font-size="22">↑ N</text>',
        f'<polygon id="crop" points="{pts(doc["polygon_xz"])}" fill="#e3ebdf" stroke="#144930" stroke-width="2"/>',
    ]
    if planning:
        svg.extend(['<clipPath id="clip"><use href="#crop"/></clipPath>', '<g clip-path="url(#clip)">'])
        for r in planning["context_roads"]:
            for segment in r["xz"]:
                svg.append(
                    f'<polyline points="{pts(segment)}" fill="none" stroke="#fff" '
                    f'stroke-width="{scale * r["width_m"]:.2f}"/>'
                )
        for site in planning["sites"]:
            color = "#b4b9b3" if site["exclude"] else "#749494"
            if site.get("rear") and "envelope_xz" in site:
                color = "#1a4c77"
            path = " ".join("M" + pts(ring) + "Z" for ring in [site["footprint_xz"], *site["holes"]])
            svg.append(
                f'<path d="{path}" fill="{color}" fill-rule="evenodd" stroke="#f9fbfa" stroke-width=".45">'
                f"<title>{escape(site['osm_id'])}</title></path>"
            )
        svg.append("</g>")
        counts = planning["summary"]
        svg.extend(
            [
                '<g font-size="16" transform="translate(878 130)">',
                '<text font-size="19" font-weight="bold">Planning survey</text>',
                f'<text y="29">{counts["whole"]} intact outlines inside the boundary</text>',
                f'<text y="52">{counts["crossings"]} crossing outlines omitted</text>',
                '<rect y="78" width="15" height="15" fill="#b4b9b3"/>',
                '<text x="24" y="91">Small, conflicting or excluded</text>',
                '<rect y="104" width="15" height="15" fill="#749494"/>',
                '<text x="24" y="117">Potential site</text>',
                '<rect y="130" width="15" height="15" fill="#1a4c77"/>',
                '<text x="24" y="143">Opposing approaches and 9 × 14 m fit</text>',
                '<text y="175">Grades and access need field review.</text></g>',
            ]
        )
    for s in spans:
        if not s["road"]:
            svg.append(
                f'<polyline points="{pts(s["xz"])}" fill="none" stroke="#973958" '
                'stroke-width="3.5" stroke-dasharray="9 4"/>'
            )
            continue
        color = "#76644e" if s["width_source"] == "tag" else "#c57829"
        svg.append(
            f'<polyline points="{pts(s["xz"])}" fill="none" stroke="{color}" '
            f'stroke-width="{scale * s["game_m"]:.2f}" stroke-linecap="round" opacity=".65"/>'
        )
    for key, lot in lots.items():
        svg.append(
            f'<polygon points="{pts(lot["footprint"])}" fill="#bd3b0a" stroke="#faf8ef">'
            f"<title>{escape(key)}</title></polygon>"
        )
        if key == "s19_wharf":
            x, y = screen(*Polygon(lot["footprint"]).centroid.coords[0])
            svg.extend(
                [
                    f'<circle cx="{x}" cy="{y}" r="12" fill="none" stroke="#bd3b0a" stroke-width="2"/>',
                    f'<path d="M{x - 8} {y + 9} L{x - 95} 761 H436" fill="none" stroke="#bd3b0a" stroke-width="1.5"/>',
                    '<text x="436" y="749" fill="#9d340e" font-size="17" font-weight="bold">South 19th · Wick &amp; Vale</text>',
                ]
            )
    for side, (name, _) in SIDES.items():
        path = LineString([p for s in spans if s["side"] == side and s["road"] for p in s["xz"]])
        m = path.interpolate(0.5, normalized=True)
        x, y = screen(m.x, m.y)
        offset = -30 if side == "north" else -27 if side == "west" else 30
        angle = -51 if side in ("east", "west") else 38
        svg.append(
            f'<text transform="translate({x} {y}) rotate({angle})" y="{offset}" '
            f'font-size="19" font-weight="bold" text-anchor="middle">{name}</text>'
        )
    for s in spans:
        if not s["road"]:
            a, b = [screen(*p) for p in s["xz"]]
            svg.append(
                f'<text transform="translate({(a[0] + b[0]) / 2} {(a[1] + b[1]) / 2}) rotate(36)" '
                'y="30" text-anchor="middle" font-size="18" fill="#973958">Canal alignment</text>'
            )
            for (x, y), name, offset in zip((a, b), ("21st at East Cary", "14th at East Canal"), (22, 35)):
                svg.append(f'<circle cx="{x}" cy="{y}" r="5" fill="#973958"/>')
                svg.append(f'<text x="{x - 12}" y="{y + offset}" font-size="15" text-anchor="end">{name}</text>')
    unit = 10 ** math.floor(math.log10(200 / scale))
    svg.extend(
        [
            f'<path d="M36 845 h{unit * scale}" stroke="#163427" stroke-width="4"/>',
            f'<text x="36" y="873">{unit:g} m</text>',
            (
                f'<text x="266" y="845">Orange · estimated width&#160;&#160;&#160; Dashed · southern limit&#160;&#160;&#160; '
                f"Lots checked · {len(lots)}</text>"
            ),
            (
                '<a href="https://www.openstreetmap.org/copyright"><text x="266" y="873">'
                "© OpenStreetMap contributors · ODbL 1.0 · openstreetmap.org/copyright     Elevation · USGS 3DEP</text></a>"
            ),
            "</svg>",
        ]
    )
    return "\n".join(svg)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("package", type=Path, help="GeoWorld package root")
    parser.add_argument("trace", type=Path)
    parser.add_argument("output", type=Path)
    parser.add_argument("--lots", type=Path)
    parser.add_argument("--features", type=Path, help="map-space points, routes and polygons")
    parser.add_argument("--sites", action="store_true", help="screen surveyed footprints and grade profiles")
    parser.add_argument("--wharf", action="store_true", help="fit the iron-front study at South 19th Street")
    args = parser.parse_args()

    def read(path):
        return json.loads(path.read_text(encoding="utf-8"))

    roads = read(args.package / "geometry/roads.json")
    manifest = read(args.package / "manifest.json")
    _require(read(args.package / "reports/validation.json")["passed"] is True, "GeoWorld validation failed")
    boundary = compile_boundary(roads, manifest, read(args.trace))
    lots = {}
    if args.lots or args.wharf:
        from .sites import load_terrain
        from .wharf_site import wharf

        terrain = load_terrain(args.package, manifest)
        existing = read(args.package / "geometry/buildings.json")
        _require(
            len(existing["buildings"]) == manifest["layers"]["counts"]["buildings"],
            "incomplete retained building data",
        )
        parcels = read(args.lots) if args.lots else []
        if args.wharf:
            study = wharf(roads, existing, boundary, terrain)
            parcels.append(study)
        lots = validate_block(roads, parcels, boundary=boundary, buildings=existing, terrain=terrain)
    if args.features:
        boundary.check_features(read(args.features))
    planning = None
    if args.sites:
        from .sites import screen_sites

        planning = screen_sites(args.package, roads, manifest, boundary)
    args.output.mkdir(parents=True, exist_ok=True)
    (args.output / "boundary.json").write_text(json.dumps(boundary.record, indent=2) + "\n", encoding="utf-8")
    (args.output / "boundary.svg").write_text(overhead(boundary, lots, planning), encoding="utf-8")
    (args.output / "lots.json").write_text(json.dumps(lots, indent=2) + "\n", encoding="utf-8")
    if args.wharf:
        (args.output / "wharf_lot.json").write_text(
            json.dumps(lots[study["id"]], indent=1) + "\n", encoding="utf-8"
        )
    if planning:
        (args.output / "sites.json").write_text(json.dumps(planning, indent=1) + "\n", encoding="utf-8")
        print(planning["summary"])
    print(boundary.id, len(lots), "lots checked")


if __name__ == "__main__":
    main()
