# Interface, interaction and notification standard

[Review and journey](README.md) · [Evidence](validation.md) · [FIELD OS controls](../../FieldOS/README.md)

## Common structure

Give every surface an identity, a current selection, the consequence of the available action and a place for its outcome. The primary level answers what is here and what can be done. The secondary level reports the selected item, region, mount or service and its requirements. Put dense comparisons, modifiers, technical values and records behind a deliberate inspection or a scroll. Preserve the established composition of the locker, clinical instrument, desk and tablet.

| Element | Implementation and behavior |
|---|---|
| Theme | [UITheme](../../../scripts/ui/ui_theme.gd) creates one cached Godot Theme applied at the window. Use the existing instruments face for display and the kit's readable body font. Defaults are 16 for body, 22 for section titles, 32 for headlines and 21 for menu items. Reserve smaller numerals for terse labels with context. |
| Spacing | The default rhythm uses 5 vertical and 8 horizontal units. Use 10 × 6 inner margins for a field, 14 × 6 for buttons, 14 × 12 for panel interiors and 16 × 7 for tabs. Align labels left and comparable quantities right. Keep paired values in the same unit. |
| Palette | Background #101714, panel #1B2521, line #48564B, body #E7EBDF, secondary #ADBBB0. Amber #F4B963 denotes selection. Warning #F6CB74, danger #FF8C7A and success #9BD69C must have words or symbols. Medical cyan and HELIX pink identify instruments. |
| Buttons and tabs | Name the verb or destination. Use a hover rail, focus underline, selected tab underline or filled active control. Disabled text stays readable. [Workflow.require](../../../scripts/ui/workflow.gd) can put the blocking reason on compact actions. Use wrapped neighboring text for long requirements. |
| Fields and lists | [Workflow.search](../../../scripts/ui/workflow.gd) supplies a clearable 64-character line, Enter to finish and matching across whitespace-separated terms. Keep the matching count or an empty state visible. Search filters display only. Save per-app or per-counter offsets and restore after layout. Keep long lists in a scroll container with a visible thumb and wheel access. |
| Drop-downs, menus and tooltips | Use the same focus and popup styles. Display the selected option, give a clipped specialist label a full tooltip and keep costs visible. A context menu acts on one physical stack. End editing or cancel a drag before closing its parent. A tooltip supplements a visible restriction. |
| Images and icons | Use real silhouettes from the item model, category text, counts and condition. Keep installed and previewed gear distinct. Pair unfamiliar icons with names, action text or a legend. The desktop and tablet can use different densities. |
| Waiting | Use the actual stage or transfer progress, remaining time and paused state. Wake the tablet only on request. Stop offscreen rendering and media on stow. Never block travel with an information-only popup. |
| Motion and audio | Keep the existing short reveal, launch and stow transitions. Respect Reduced motion and the separate head motion option. Leave master, effects, ambience, radio volume and radio subtitle controls independent. Do not suppress physical actions or their timing. |
| Layout | Review 1024 × 600 with maximum scale, the normal 1600 × 900 desktop and a wide viewport. The desktop control covers 85–105%. Tablet reading distance covers 100–130% with the same 1360 × 800 active surface and projected pointer. Avoid putting a critical action beyond the scrollable extent. |

## Input and ownership

Use [Game](../../../scripts/core/game.gd) for device defaults, binding labels, collision checks and grouped remaps. The current register contains 78 rows across foot, weapons, HELIX, construction, flight, driving and shared actions. Search accepts the action name, group or rendered input. Pad buttons use the standard Godot layout names. Flight axes are displayed and remain analog. This does not add stick movement on foot.

* Leave a binding capture with Escape. Report the conflicting action where the key was requested. Check an individual reset against the live map. A device preference refresh reapplies [character shortcuts](../../../scripts/field_os/store.gd) last.
* Treat on-foot movement, driving, flying and construction as distinct contexts where the underlying control actually switches. Preserve existing pairs such as sprint and breath, reload and item rotation, and inventory and build catalog. Reserve the console and dedicated squad keys. No extra game action is permitted while editing a text field.
* Read the actual action for the prompt. Show a Hold prefix for time-based interactions and the existing progress display during the hold. Present a blocker without an invitation to retry an impossible action. No persistent object highlights, objective arrows or automatic navigation.
* On the glass, use [Shell](../../../scripts/field_os/shell.gd) for Back and the mouse thumb button. The last 12 app transitions are available during the session. A refresh or active app reselect must not push a duplicate history entry. Stow and app history are separate. The first Escape belongs to text entry, a pending edit or an open menu.
* Use [InvGrid](../../../scripts/inventory/inv_grid.gd) constraints for refusals and the actual equipment and part rules for slots. A failure must not move, duplicate or discard a stack. Do not add automatic packing, sorting or equipping on behalf of a player in a raid.

## Feedback and confirmation

| Class | Channel and lifetime | Examples |
|---|---|---|
| Critical | Keep ahead of ordinary lines. HUD danger uses an exclamation and six seconds. Keep the active FIELD OS emergency banner ahead of routine notices. Respect the urgent audio preference. | Extraction aborted, invisible equipment failure, lost connection with immediate consequences |
| Contextual | At the control, focus prompt or recent activity area. HUD text normally lasts four seconds. Include an actual constraint or outcome. | Needs 2 cells, cells occupied, missing funds, no authorization, order submitted |
| Informational | Voluntary records, history, status header or a brief local acknowledgement. No interruption. | New evidence, completed transfer, sale receipt |
| Redundant | Suppress duplicate lines and prompts that repeat an immediately visible result. Retain the source event, sound, physical reaction and underlying state. | Repeated door lock text, repeated notices during a single failed action, unsolicited build instructions |

[Feedback](../../../scripts/ui/feedback.gd) filters repeats per display, message and severity for 2.5 seconds or 5.5 seconds for danger. Each cache holds at most 48 keys. Escalation passes immediately. The [HUD](../../../scripts/ui/hud.gd) displays up to four messages. The [tablet service](../../../scripts/field_os/service.gd) retains its own bounded history and event rules. Keep distinct failures distinguishable. Timers apply to presentation only.

Use confirmation for replacement of a save, commitment of an expensive order or bulk removal. For salvage, quote the complete eligible set, including stack count and total, and clear the pending confirmation when rebuilding the list or changing the search. A single purchase, sale, category change or inspection stays direct.

## Optional knowledge

[The live manual](../../../scripts/field_os/manual.gd) is available at Field Guide → Reference. Controls, bunker services, packing, arms, exposure, HELIX, navigation, motors and network trade are general operating notes. Rebuild control text from the player's bindings. Keep those entries out of serialized discoveries. Equipment descriptions and authored field notes continue to accumulate separately. Records retain discovered copies and playback. Never open a manual in response to a symptom or a failed action.

Use only published assignment data and titles the character has learned. A known location can center the map when the player selects it. A title without coordinates remains text. Do not manufacture completion steps, undiscovered puzzle content, a global faction score, a route, a loadout ranking or a medical recommendation.
