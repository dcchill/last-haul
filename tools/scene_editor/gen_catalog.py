"""
Extracts all 200 props, categories, and Last Haul materials
to generate catalog_items.json and materials.json for the web scene editor.
"""
import json
import re

with open("data/props.json", "r", encoding="utf-8") as f:
    data = json.load(f)

# Material palette based on scripts/art/mats.gd
MATERIALS = {
    "concrete": {"name": "Concrete", "color": "#7f7f7a", "roughness": 0.92, "metalness": 0.0},
    "concrete_dark": {"name": "Concrete Dark (Stained)", "color": "#575957", "roughness": 0.94, "metalness": 0.0},
    "concrete_panel": {"name": "Concrete Panel", "color": "#949287", "roughness": 0.9, "metalness": 0.0},
    "brick": {"name": "Red Brick", "color": "#704738", "roughness": 0.95, "metalness": 0.0},
    "brick_pale": {"name": "Pale Brick", "color": "#8c7262", "roughness": 0.95, "metalness": 0.0},
    "plaster": {"name": "Plaster / Drywall", "color": "#a39980", "roughness": 0.95, "metalness": 0.0},
    "plaster_green": {"name": "Green Plaster", "color": "#73856e", "roughness": 0.95, "metalness": 0.0},
    "siding_white": {"name": "White Siding", "color": "#b8b8b0", "roughness": 0.9, "metalness": 0.0},
    "wood": {"name": "Weathered Wood", "color": "#634c38", "roughness": 0.9, "metalness": 0.0},
    "wood_dark": {"name": "Dark Wood", "color": "#3d2e22", "roughness": 0.9, "metalness": 0.0},
    "plywood": {"name": "Plywood", "color": "#947b59", "roughness": 0.85, "metalness": 0.0},
    "wood_floor": {"name": "Wood Floor Planks", "color": "#735c42", "roughness": 0.8, "metalness": 0.0},
    "metal_grey": {"name": "Grey Steel", "color": "#5e6369", "roughness": 0.65, "metalness": 0.6},
    "metal_galv": {"name": "Galvanized Metal", "color": "#808891", "roughness": 0.55, "metalness": 0.7},
    "metal_olive": {"name": "Military Olive Metal", "color": "#4a523b", "roughness": 0.7, "metalness": 0.5},
    "metal_red": {"name": "Industrial Red Metal", "color": "#8a362a", "roughness": 0.65, "metalness": 0.5},
    "metal_yellow": {"name": "Warning Yellow Metal", "color": "#c29e2f", "roughness": 0.65, "metalness": 0.5},
    "rust": {"name": "Corroded Rust", "color": "#6e3a24", "roughness": 0.95, "metalness": 0.2},
    "tile": {"name": "Ceramic Tile", "color": "#99998c", "roughness": 0.45, "metalness": 0.0},
    "tile_white": {"name": "White Subway Tile", "color": "#c2c2ba", "roughness": 0.4, "metalness": 0.0},
    "lino": {"name": "Linoleum Floor", "color": "#616b66", "roughness": 0.6, "metalness": 0.0},
    "asphalt": {"name": "Road Asphalt", "color": "#333636", "roughness": 0.95, "metalness": 0.0},
    "dirt": {"name": "Ground Dirt", "color": "#544a38", "roughness": 1.0, "metalness": 0.0},
    "gravel": {"name": "Gravel", "color": "#6b6961", "roughness": 1.0, "metalness": 0.0},
    "sandbag": {"name": "Burlap Sandbag", "color": "#82785c", "roughness": 0.95, "metalness": 0.0},
    "glass": {"name": "Window Glass", "color": "#5b8c9e", "roughness": 0.1, "metalness": 0.2, "opacity": 0.45},
}

with open("tools/scene_editor/materials.json", "w", encoding="utf-8") as f:
    json.dump(MATERIALS, f, indent=2)

items = []
for p in data.get("props", []):
    key = p.get("key", "")
    name = p.get("name", key)
    cat = p.get("category", "props")
    kind = p.get("kind") or key
    gameplay = p.get("gameplay", "decorative")
    height = float(p.get("height", 1.0))
    if height <= 0:
        height = 1.2
    
    # Accurate bounding geometry estimates based on category & name
    sx, sy, sz = 1.0, height, 1.0
    color = "#888888"
    icon = "📦"

    if cat == "vehicles":
        icon = "🚗"
        color = "#556677"
        if "bus" in key:
            sx, sy, sz = 2.8, 3.2, 11.0
            icon = "🚌"
        elif "truck" in key or "tanker" in key:
            sx, sy, sz = 2.4, 2.8, 6.5
            icon = "🚛"
        elif "forklift" in key:
            sx, sy, sz = 1.4, 2.2, 2.6
            icon = "🚜"
        elif "motorcycle" in key or "bicycle" in key:
            sx, sy, sz = 0.8, 1.1, 1.8
            icon = "🏍️"
        elif "police" in key or "ambulance" in key:
            sx, sy, sz = 2.0, 1.6, 4.8
            icon = "🚓"
        else:
            sx, sy, sz = 2.0, 1.5, 4.6
            icon = "🚗"

    elif cat == "nature":
        color = "#337744"
        if "tree" in key:
            sx, sy, sz = 1.6, max(height, 6.0), 1.6
            icon = "🌲"
        elif "rock" in key:
            sx, sy, sz = 2.4, max(height, 1.6), 2.4
            color = "#666666"
            icon = "🪨"
        elif "trunk" in key or "log" in key:
            sx, sy, sz = 0.8, 0.8, 4.5
            color = "#5c4832"
            icon = "🪵"
        elif "bush" in key or "grass" in key or "vegetation" in key:
            sx, sy, sz = 1.6, max(height, 0.9), 1.6
            icon = "🌿"
        elif "stump" in key:
            sx, sy, sz = 1.0, 0.6, 1.0
            icon = "🪵"

    elif cat == "streets" or cat == "exteriors":
        color = "#777788"
        icon = "🚧"
        if "barrier" in key or "jersey" in key or "roadblock" in key:
            sx, sy, sz = 2.0, 0.9, 0.6
        elif "pole" in key or "streetlight" in key or "traffic_light" in key:
            sx, sy, sz = 0.4, max(height, 6.0), 0.8
            icon = "💡"
        elif "fence" in key or "guardrail" in key:
            sx, sy, sz = 3.0, max(height, 1.8), 0.2
            icon = "⛓️"
        elif "shelter" in key or "canopy" in key:
            sx, sy, sz = 3.5, 2.6, 2.0
            icon = "🏠"
        elif "door" in key or "shutter" in key:
            sx, sy, sz = 1.2, 2.2, 0.2
            icon = "🚪"
        elif "stair" in key or "ladder" in key:
            sx, sy, sz = 1.2, max(height, 3.0), 2.5
            icon = "🪜"

    elif cat == "containers":
        color = "#aa8844"
        icon = "📦"
        if "crate" in key:
            sx, sy, sz = 1.2, 1.0, 1.2
        elif "shipping" in key:
            sx, sy, sz = 2.4, 2.6, 6.0
            icon = "🚢"
        elif "dumpster" in key or "bin" in key:
            sx, sy, sz = 1.8, 1.2, 1.1
            icon = "🗑️"
        elif "locker" in key or "cabinet" in key:
            sx, sy, sz = 0.8, 1.9, 0.6
            icon = "🗄️"
        elif "safe" in key:
            sx, sy, sz = 0.8, 1.0, 0.8
            icon = "🔒"

    elif cat == "military":
        color = "#445533"
        icon = "🛡️"
        if "sandbag" in key or "barricade" in key:
            sx, sy, sz = 2.0, 1.0, 0.8
        elif "booth" in key or "checkpoint" in key:
            sx, sy, sz = 2.4, 2.6, 2.4
            icon = "🏠"
        elif "searchlight" in key:
            sx, sy, sz = 1.0, 1.5, 1.0
            icon = "🔦"

    elif cat == "medical":
        color = "#cc4444"
        icon = "💉"
        if "bed" in key or "stretcher" in key or "table" in key:
            sx, sy, sz = 1.0, 1.0, 2.2
            icon = "🛏️"

    elif cat == "industrial" or cat == "utilities":
        color = "#886644"
        icon = "⚙️"
        if "generator" in key or "transformer" in key:
            sx, sy, sz = 1.8, 1.6, 1.2
            icon = "⚡"
        elif "barrel" in key or "drum" in key:
            sx, sy, sz = 0.7, 0.95, 0.7
            icon = "🛢️"
        elif "pallet" in key:
            sx, sy, sz = 1.2, 0.4 if "stack" not in key else 1.2, 1.0
            icon = "🪵"
        elif "shelf" in key or "rack" in key:
            sx, sy, sz = 2.0, 2.2, 0.8
            icon = "🗄️"

    elif cat == "interiors":
        color = "#778899"
        icon = "🛋️"
        if "desk" in key or "table" in key:
            sx, sy, sz = 1.6, 0.75, 0.9
            icon = "🪑"
        elif "chair" in key:
            sx, sy, sz = 0.6, 0.9, 0.6
            icon = "🪑"
        elif "sofa" in key:
            sx, sy, sz = 2.2, 0.85, 0.9
            icon = "🛋️"
        elif "bed" in key:
            sx, sy, sz = 1.6, 0.9, 2.1
            icon = "🛏️"

    items.append({
        "id": key,
        "name": name,
        "category": cat,
        "kind": kind,
        "type": "prop",
        "size": [round(sx, 2), round(sy, 2), round(sz, 2)],
        "color": color,
        "icon": icon,
        "gameplay": gameplay
    })

print(f"Generated {len(items)} catalog items and {len(MATERIALS)} materials")
with open("tools/scene_editor/catalog_items.json", "w", encoding="utf-8") as f:
    json.dump(items, f, indent=2)
