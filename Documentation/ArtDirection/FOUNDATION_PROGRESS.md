> Historical reference only. Use the [current art bible](LAST_HAUL_ART_BIBLE.md) for new work. The original decisions and measurements below describe their own milestone.

# Art foundation progress

Scope: Project Eden benchmark only; all other maps frozen. Existing dirty-worktree changes are preserved. The art contract, not legacy skill aesthetics, is authoritative.

| Gate | State | Evidence / next action |
|---|---|---|
| Repository/reference audit | Complete | Contract, existing bible/standards, project settings, Eden generators/scenes, material/shader pipeline, asset workflows and lore inspected; HQ/greenhouse/Addition references viewed |
| Baseline | Captured; final matched rerun in progress | Graphical Forward+ on Intel Iris Xe at 1280×720; original production tests: 509 checks, 0 failures |
| Bible and material foundation | Implemented; visual review pending | v4 bible and v3 archive, 16 family adapters, condition/contamination separation, isolated quality profile and material test scene |
| Playable Eden stage | Implemented; smoke passed | Actual player moved 3.08 m with zero height drift; 50 doors, one searchable crate; original campus/terrain plus small reusable review specimens |
| Pipeline rules | Implemented; candidate warnings remain | Asset/building specification, read-only validator, 14 self-checks; measured GLBs and footprint metadata; Godot scene audits |
| Foundation regression | Passed | 50 headless checks; 51 graphical checks including renderer-backed batch transform storage |
| Visual evidence and performance comparison | In progress | Final baseline/after/gallery captures and review required before handoff |
| Human approval | Pending | Owner must approve matched Eden renders before any large-scale conversion |
| Production migration / frozen maps | Not authorized | No production scene, shader, material/import default or map layout changed by this batch |

Bounded iterations and findings:

- The first draft referenced an unavailable environment enum; removed it before final captures.
- The geometry guard initially included the sun's intentional rotation. It now fingerprints only world transforms and resource identities of meshes, batches and collision shapes; lighting changes are excluded by design.
- MultiMesh resource duplication and bulk-buffer copying could not be validated in headless Godot: the original renderer also returned identity for requested transforms. Unchanged batches were then tested successfully in graphical Godot. Bulk batch conversion is deferred, and existing batches remain unchanged.
- The first walkthrough lacked world terrain and searchable loot. Reusing existing Everglades terrain, starting inside the approved atrium and adding a crate on the existing counter fixed the smoke test. No production layout or collider was moved.

Known constraints: existing shutdown resource leaks and navigation synchronization warnings predate this work; full target-GPU, combat and multiplayer performance is unmeasured. This standalone stage has no loot-transfer/extraction UI. Existing weapon/character materials and MultiMesh vegetation retain legacy exceptions pending visual approval. Full acceptance is not claimed.
