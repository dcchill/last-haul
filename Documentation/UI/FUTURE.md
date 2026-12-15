# Phase G   ·   Equipment and data dependencies

Only the presentation boundary is present. [Display feeds](../../scripts/field_os/display_feeds.gd) accepts a named channel and asks an explicitly supplied display provider for a public snapshot. An unknown channel, missing provider, invalid result or result without explicit visibility returns an empty dictionary. Data is copied. The provider must own all gating and pass only already-visible data. [Tests](../../tests/test_ui_overhaul.gd) check these defaults and copy isolation. No player equipment, currency, item state, input binding or save field is created by this interface.

| Decisions | Later owner and minimum data | Current fallback |
| --- | --- | --- |
| 075–077 | Equipment and character services would supply a wearable display type, visible measurements and an authorized readout format. | Hide wrist and optical displays. Keep the existing condition alerts, ordinary map and real Whiteout probe gate. |
| 070, 072, 082, 088–089 | World, equipment and ability owners would authorize a presentation and expiry for each already-disclosed marker. | No speculative location, target, outline or confirmation. Existing earned cues continue to work. |
| 079, 147 | A future device owner would publish an approved read-only display packet and a display surface. | No simulated hardware or new item interface. |
| 081, 106–107, 112, 148 | A future device owner would supply cosmetic condition and normalized display fault. | Present existing radio interference. No invented degradation, battery, failure timer or interactive power controls. |
| 056, 159–162 | Market owner must supply listings, permitted filters, seller metadata, receipts and thread permissions. | Use the real PC gate and provider hook. Show offline state and local receipt count. No buyers, stock, prices or reputations are invented. |
| 059, 166 | Any separate production owner must supply available plans, ingredients, progress, blockers and legal actions. | Existing construction and upgrade jobs remain authoritative. |
| 078, 144–148, 156, 172–176 | Corresponding content owners must provide device identity, available views, approved speech, discoveries and narrative triggers. | Keep existing authored stations, encounters, local counters, dossiers and mail. Reveal only existing records. No new terminal interaction modes or narrative events. |

Any extension requires separate authorization. When a provider becomes available, validate disconnect, revocation, device loss, stale data, loading old saves and dismissal in every supported player state before enabling its UI.
