# Tarkov-informed design library

Persistent notes for Last Haul level design. Not model training, and not a source of geometry.

## How to consult it
1. Read `design-principles.md` (canonical, short).
2. Only if the problem needs it, read **one** analysis in `maps/` (picker in `cross-map-synthesis.md`), or one file in `DesignDisciplines/` for its question list.
3. Open a few specific images from `maps/<Map>/images/` only when visual detail matters. Never load the whole library.

| File | Content |
|---|---|
| `design-principles.md` | seven disciplines and a zone review |
| `cross-map-synthesis.md` | recurrence, differences, which analysis to open |
| `maps/{reserve,customs,interchange,streets,shoreline}.md` | per-map analysis |
| `sources.md` | provenance, dates, unavailable sources |
| `Synthesis/last-haul-applications.md` | log of lessons tried in Last Haul |

## Adding an analysis
- Follow `../templates/map-analysis.md`; keep it to 1–2 pages at `maps/<name>.md`, with images under `maps/<Name>/images/`.
- Add every source to `sources.md` (title, URL, access date, lesson). Label `OBSERVED` / `INFERRED` / `HYPOTHESIS`.
- Use few images. Screenshots and community plans belong to their owners: do not ship or redistribute them.
- Change `design-principles.md` only for a lesson that holds across tasks, and update the synthesis table.
- Never trace layouts or claim unmeasured dimensions.
