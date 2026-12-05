# Reference Library Guide

Use this guide only when the user asks to build or expand the design knowledge base.

## Purpose
Create compact, reusable design lessons from legitimate reference material. This is pseudo-training through persistent notes and examples, not model fine-tuning or a change to Claude's model weights.

## Source handling
- Prefer user-provided screenshots, plans, gameplay captures, and notes.
- Publicly accessible sources may be researched for analysis. Record source title, URL, access date, and what was learned.
- Respect copyright and site terms. Do not redistribute extracted commercial map files, game assets, textures, or large reproductions.
- Use references to infer principles; do not trace or recreate exact Tarkov layouts.
- Distinguish observed facts from interpretation and design recommendations.

## Efficient analysis
For each selected map, produce one concise analysis covering:
- macro structure and landmark hierarchy;
- route hierarchy, loops, shortcuts, and vertical connections;
- building/space functions and architectural logic;
- combat spaces, sightlines, cover, and flanking;
- environmental storytelling and visual identity;
- loot/exploration incentives and pacing;
- transferable lessons for Last Haul;
- what should not be copied or may not transfer.

Do not create a huge image dump or analyze every room. Select a small set of representative examples that demonstrate different principles. Annotate why each example matters.

## Library structure
The library lives in `Design References/Tarkov/` (note the space in the folder name):
- `design-principles.md`, `cross-map-synthesis.md`, `sources.md`
- `maps/<map-name>.md`, with images under `maps/<Map>/images/`

Its `README.md` explains how to add analyses. Keep the canonical principles file short. Map analyses should be loaded selectively, only when relevant to the current task.

## Quality control
- Compare lessons across multiple maps; do not generalize from one example.
- Label confidence as `observed`, `inferred`, or `hypothesis`.
- Avoid claims about exact measurements unless supported by reliable source data.
- Convert useful lessons into actionable checks for Last Haul.
- Update the skill's principles only when a lesson is reusable across tasks, not just because one map uses it.
