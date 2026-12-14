> Historical reference only. Use the [current art bible](../Documentation/ArtDirection/LAST_HAUL_ART_BIBLE.md) for new work. The original decisions and measurements below describe their own milestone.

# Goal: Last Haul — Phase 2: Material Library and Modular Asset Prototypes

> Priority update 2026-12-07: unfinished project-wide migration is **Deferred**. Apply proven art standards first to the bounded Everglades benchmark; retain this brief and completed evidence. See [current policy/roadmap](../Documentation/EVERGLADES_ROADMAP.md).


## Objective

Implement the foundational visual production systems established in Phase 1.

Create a reusable PBR material library, modular architectural prototypes, and representative prop assets that demonstrate the new enhanced stylized realism direction.

This phase should establish practical production standards through working assets rather than documentation alone.

## 1. Review Phase 1 Documentation

Read and follow:

- LAST_HAUL_ART_BIBLE.md
- GEOMETRY_STANDARDS.md
- MATERIAL_STANDARDS.md
- LIGHTING_STANDARDS.md
- ARCHITECTURE_KIT.md
- ASSET_PIPELINE.md
- QUALITY_CHECKLIST.md

Do not independently redefine standards without documenting why a change is necessary.

## 2. Create the Core Material Library

Implement reusable materials for:

- Painted industrial metal.
- Bare steel.
- Stainless steel.
- Concrete.
- Painted drywall.
- Ceramic tile.
- Plastic.
- Rubber.
- Fabric.
- Glass.

Include material variations for:

- Clean.
- Aged.
- Dirty.
- Damaged.
- Weathered.
- Rusted.

Materials should be configurable and reusable across multiple assets.

## 3. Develop Modular Architecture Prototypes

Create a functional modular architecture kit.

Include:

- Multiple wall configurations.
- Interior and exterior corners.
- Floor sections.
- Ceiling sections.
- Door frames.
- Door modules.
- Window modules.
- Structural columns.
- Architectural trim.
- Basic industrial infrastructure.

Ensure grid compatibility, snapping consistency, and correct collision behavior.

Test the modules by constructing several different room configurations.

## 4. Develop Representative Props

Create a small but diverse asset collection.

Include:

- Medical cabinet.
- Office desk.
- Industrial workstation.
- Filing cabinet.
- Storage container.
- Laboratory equipment.
- Wall-mounted electrical panel.
- Industrial light fixture.
- Metal shelving.
- Medical cart.

Before creating each asset, search the existing project and approved free asset sources.

Prefer suitable free assets and adaptation over unnecessary original modeling.

Record all acquired assets in ASSET_ACQUISITION_CATALOG.xlsx.

## 5. Blender and Godot Integration

Establish a repeatable workflow for:

- Blender modeling.
- Applying reusable materials.
- UV mapping.
- LOD generation where appropriate.
- Collision generation.
- Exporting.
- Godot import configuration.
- Asset validation.

Automate repetitive operations where practical.

## 6. Performance Validation

Test representative assets in Godot.

Measure:

- Geometry complexity.
- Texture memory.
- Material count.
- Draw calls.
- Import performance.
- Visual quality.

Adjust standards if actual testing identifies problems.

## 7. Deliverables

- Working PBR material library.
- Initial modular architecture kit.
- Representative prop collection.
- Blender-to-Godot production workflow.
- Updated asset acquisition catalog.
- Performance evaluation.
- Phase 2 completion report.

## Constraints

- Do not rebuild existing maps.
- Do not replace existing project assets.
- Do not create large quantities of unnecessary props.
- Preserve gameplay compatibility.
- Reuse materials and geometry where practical.
- Prioritize reusable systems over isolated assets.

## Completion Criteria

The project must contain functional, reusable materials, architecture modules, and representative props that demonstrate the new visual direction.

All assets must be tested in Godot.
