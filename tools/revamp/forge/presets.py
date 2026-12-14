"""Finishes any asset may name without defining them. An asset that needs its own colour or wear
story calls Asset.mat with a factory from surface.py instead."""
from .surface import painted, bare, rusted, plastic, rubber, wood, ply, fabric, leather, concrete, ceramic, paper, card, glow

FINISHES = {
    # Metals
    "steel": lambda: bare("8a8c8b", 0.42, rust=0.30, dirt=0.45),
    "zinc": lambda: bare("9a9d9c", 0.50, rust=0.16, dirt=0.45, brushed=0.05),
    "chrome": lambda: bare("b7babb", 0.17, rust=0.18, dirt=0.35, brushed=0.0),
    "stainless": lambda: bare("a2a5a4", 0.30, rust=0.03, dirt=0.40, brushed=0.9),
    "alu": lambda: bare("a7a9a8", 0.42, rust=0.0, dirt=0.40, brushed=0.5),
    "iron": lambda: bare("4c4a47", 0.58, rust=0.55, dirt=0.5, brushed=0.1),
    "brass": lambda: bare("8e733f", 0.36, rust=0.0, dirt=0.5, brushed=0.2),
    "copper": lambda: bare("8d5638", 0.38, rust=0.0, dirt=0.5, brushed=0.2),
    "rust": lambda: rusted(),
    "darkmetal": lambda: painted("2b2d2e", wear=0.5, rust=0.35, rough=0.55, dirt=0.5),
    # Polymers
    "void": lambda: plastic("0a0a0a", 0.95, wear=0.0, dirt=0.0, bleach=0.0),
    "rubber": lambda: rubber(dirt=0.6),
    "black": lambda: plastic("1c1d1e", 0.5, wear=0.4, dirt=0.4),
    "charcoal": lambda: plastic("35383a", 0.55, wear=0.4, dirt=0.45),
    "gray": lambda: plastic("6c6f6d", 0.52, wear=0.4, dirt=0.45),
    "ivory": lambda: plastic("bfb69c", 0.46, wear=0.35, dirt=0.5),
    "white": lambda: plastic("c9c6ba", 0.45, wear=0.3, dirt=0.45),
    "red": lambda: plastic("92241c", 0.42, wear=0.35, dirt=0.35),
    "orange": lambda: plastic("b5561d", 0.45, wear=0.4, dirt=0.4),
    "yellow": lambda: plastic("b98a22", 0.45, wear=0.35, dirt=0.4),
    "green": lambda: plastic("2f6b3c", 0.42, wear=0.3, dirt=0.3),
    "blue": lambda: plastic("2c4c6d", 0.45, wear=0.35, dirt=0.4),
    "screen": lambda: plastic("0d1112", 0.10, wear=0.15, dirt=0.25, texture=0.0, bleach=0.0),
    # Timber, board, cloth
    "pine": lambda: wood("b08a5a", "7a5430", 0.1, wear=0.5, dirt=0.5),
    "oak": lambda: wood("a17a4c", "634322", 0.55, wear=0.45, dirt=0.4),
    "walnut": lambda: wood("6b4327", "351e10", 0.65, wear=0.45, dirt=0.4),
    "grey_wood": lambda: wood("8d7c63", "57462f", 0.0, wear=0.6, dirt=0.6, grey=0.8),
    "ply": lambda: ply(),
    "mdf": lambda: paper("7f6c50", 0.9, 0.4),
    "card": lambda: card(),
    "paper": lambda: paper(),
    "lining": lambda: fabric("24221d", weave=0.004, wear=0.1, dirt=0.4, stain=0.1),
    "webbing": lambda: fabric("2a2b28", weave=0.0026, wear=0.4, dirt=0.4, stain=0.1, fuzz=0.3),
    "canvas": lambda: fabric("6d6a4c", weave=0.0026, wear=0.5, dirt=0.55, stain=0.5, fuzz=0.4),
    "leather": lambda: leather(),
    "concrete": lambda: concrete(),
    "ceramic": lambda: ceramic(),
    # Lamps
    "lamp_warm": lambda: glow("ffd9a0", 1.0),
    "lamp_cool": lambda: glow("d7e6ec", 1.0),
    "led_red": lambda: glow("ff3a22", 1.0),
    "led_green": lambda: glow("49ff7a", 1.0),
    "led_amber": lambda: glow("ffa52c", 1.0),
}

PANES = {
    "pane": dict(color=(0.20, 0.23, 0.22), alpha=0.16, rough=0.08),
    "pane_dirty": dict(color=(0.17, 0.17, 0.145), alpha=0.34, rough=0.30),
    "pane_dark": dict(color=(0.05, 0.06, 0.06), alpha=0.62, rough=0.08),
    "pane_green": dict(color=(0.30, 0.42, 0.36), alpha=0.30, rough=0.10),
    "bottle": dict(color=(0.45, 0.25, 0.08), alpha=0.65, rough=0.10),
    "clear": dict(color=(0.75, 0.78, 0.76), alpha=0.16, rough=0.05),
}
