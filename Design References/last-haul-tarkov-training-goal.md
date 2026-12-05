# Claude Code Goal: Build the Last Haul Tarkov-Informed Level-Design Knowledge Base

## Objective

Create a compact, reusable level-design knowledge base that helps Claude design better original maps for **Last Haul** by studying the overall level-design philosophy demonstrated by Escape from Tarkov.

This is pseudo-training through persistent reference notes, structured analysis, and selective visual examples. It does **not** fine-tune Claude or change model weights. The finished system should make future map-generation and map-revamp tasks better without requiring Claude to re-research Tarkov every time.

## Core requirement

Study the design philosophy across these seven disciplines:

1. Macro-level composition: map structure, districts, landmarks, route hierarchy, spatial contrast.
2. Architecture and interiors: believable building functions, room adjacency, circulation, infrastructure, and construction logic.
3. Combat design: sightlines, cover, concealment, flanking, chokepoints, engagement distances, and tactical positioning.
4. Navigation and connectivity: loops, shortcuts, alternate routes, dead ends with purpose, verticality, and orientation.
5. Environmental storytelling: prop logic, abandoned workflows, damage, barricades, evidence of events, and memorable authored spaces.
6. Loot and exploration: risk/reward, high-value locations, optional routes, hidden areas, and location identity.
7. Atmosphere and pacing: lighting, sound, spatial transitions, tension, relief, and visual landmarks.

## Reference maps

Use these as a study set, not as templates to copy:

- Reserve: military infrastructure, underground facilities, interconnected service spaces, and vertical links.
- Customs: industrial compounds, warehouses, outdoor/indoor transitions, and tactical route choices.
- Interchange: large interior architecture, public/commercial spaces, service areas, and circulation.
- Streets of Tarkov: dense urban fabric, interconnected buildings, alleys, and layered navigation.
- Shoreline: large-scale navigation, landmarks, points of interest, and travel between distinct areas.

If reliable visual or textual references for a map are unavailable, record the limitation and continue with available sources. Do not invent observations.

## Constraints and usage budget

Work in **Lean Mode**:
- First inspect the repository instructions, current skill, and existing design-reference folders. Do not scan the entire project.
- Reuse existing notes and assets. Do not duplicate a knowledge base that already exists.
- Research only enough to create useful, evidence-grounded principles. Avoid broad, repeated web searches.
- Prefer a small, representative sample of references over exhaustive room-by-room analysis.
- Do not generate long transcripts, giant reports, or large image collections.
- Do not repeatedly reread source material once a concise analysis has been recorded.
- Do not build a new editor, plugin, map generator, or asset pipeline. This task is knowledge-base creation only.
- Do not modify existing maps or gameplay systems.
- If Claude's usage is constrained, prioritize: (1) canonical principles, (2) analyses of Reserve and Customs, (3) one-page cross-map synthesis, then stop and report what remains.

## Research and copyright rules

- Prefer user-supplied images, plans, screenshots, and notes where available.
- You may use publicly accessible sources for analysis, while respecting copyright, licenses, and website terms.
- Do not redistribute commercial game map files, extracted game assets, textures, or large copyrighted reproductions.
- Do not trace or recreate exact Tarkov maps, room layouts, loot routes, or distinctive set pieces.
- Record source title, URL, access date, and the specific lesson supported.
- Separate `OBSERVED` details from `INFERRED` interpretations and `HYPOTHESES`.
- Do not claim exact dimensions or measurements without reliable evidence.

## Deliverables

Create or update this structure in the Last Haul repository:

```text
DesignReferences/
└── Tarkov/
    ├── README.md
    ├── design-principles.md
    ├── cross-map-synthesis.md
    ├── sources.md
    └── maps/
        ├── reserve.md
        ├── customs.md
        ├── interchange.md
        ├── streets.md
        └── shoreline.md
```

Each map analysis should be concise (ideally 1–2 pages) and contain:
- Map identity and spatial structure.
- Route hierarchy, connectivity, and verticality.
- Architectural/functional logic.
- Combat spaces and tactical choices.
- Environmental storytelling and atmosphere.
- Loot/exploration and pacing, where evidence supports it.
- Transferable principles for Last Haul.
- Elements that should not be copied or may not transfer.
- Sources and confidence labels.

`design-principles.md` is the canonical, short reference that future tasks can load. `cross-map-synthesis.md` should identify recurring principles, meaningful differences, and lessons that appear across more than one map. Keep source notes concise.

## Last Haul integration

1. Inspect the existing `.claude/skills/last-haul-level-generation/` skill.
2. Update it so that:
   - It points to `DesignReferences/Tarkov/design-principles.md` as the canonical reference when present.
   - It loads a specific map analysis only when relevant to the current design problem.
   - It never loads the entire reference library automatically.
   - It applies Tarkov-inspired principles without copying Tarkov geometry or content.
   - It retains Lean Mode and all preservation-first behavior for existing-map revamps.
3. Keep `SKILL.md` compact. Put detailed guidance in optional reference files.
4. Add a short README explaining how Claude should consult the library and how future analyses should be added.
5. Do not break the existing `/last-haul-level-generation` invocation.

## Acceptance criteria

- The seven disciplines are represented in the canonical principles.
- At least two map analyses (Reserve and Customs) are completed with grounded sources; complete the other three if sufficient evidence can be gathered within the usage budget.
- The cross-map synthesis distinguishes recurring lessons from map-specific characteristics.
- Sources and uncertainty are clearly recorded.
- The skill references the knowledge base selectively and remains usage-conscious.
- No exact Tarkov map is copied or recreated.
- No existing Last Haul map, gameplay system, or unrelated project file is modified.
- Provide a concise final report listing created files, maps studied, sources used, any incomplete research, and confirmation that the skill invocation remains intact.

## Execution behavior

Autonomously complete the task within the stated scope. Do not ask for approval for routine research or documentation. Ask only if a required source or project location is unavailable and cannot be resolved safely. Stop when the acceptance criteria are met or when the usage budget requires a clear, documented partial completion.
