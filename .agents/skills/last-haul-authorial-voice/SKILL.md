---
name: last-haul-authorial-voice
description: Write, revise and audit Last Haul player-facing text using the developer's grounded, direct authorial voice. Use for dialogue, quests, lore, radio, item descriptions, UI, environmental notes and narrative reviews.
---
# Last Haul authorial voice

## Objective
Make writing feel deliberately authored by the developer, not generically generated. Capture creative judgment rather than reproduce texting errors. Read references/author-profile.md and references/voice-and-examples.md before writing; consult references/review.md before delivery.

## Rules
- Prefer concrete observations, ordinary words, contractions and purposeful brevity. Vary sentence length naturally. Allow mundane details and understated humor.
- Convey stakes through consequences and behavior rather than announcing them. Avoid generic apocalypse poetry, motivational speeches, forced profundity, repetitive rhetorical triples and habitual em dashes. These are review signals, not absolute word bans.
- Do not explain obvious sensory events. Prefer existing audio, animation or visual feedback where sufficient. Keep actionable warnings, accessibility alternatives, objective clarity and necessary controls.
- Match speaker, audience, medium, urgency, education and knowledge. The author's philosophy is shared; the author's texting voice is not every character's voice.
- Use correct spelling and readable grammar by default. Informality, fragments, profanity and errors must serve a specific speaker or artifact.
- Do not invent canon, dates, relationships, mechanics or quest outcomes. Check repository lore and actual implementation first. Flag unresolved conflicts instead of silently choosing canon.
- Preserve localization keys, placeholders, markup, input bindings, quest conditions, item IDs, save compatibility and meaningful player choices. Never remove functional text solely for style.

## Workflow
1. Identify requested scope and inspect repository guidance, canonical lore, existing strings and dependencies. Classify text by medium and speaker.
2. Establish what the player needs to know, what they can infer and what must remain unknown. Identify the speaker's immediate purpose and knowledge.
3. Draft or revise using the references. Prefer minimal edits to already effective text. Do not rewrite everything merely to demonstrate activity.
4. Review in context, including surrounding dialogue, gameplay state, UI space and repeated encounters. Read dialogue as spoken language. Check for uniform voices and repeated phrases across the corpus.
5. Validate protected tokens, references and relevant tests. For broad audits, work in batches, record before/after samples and reasons, and retain a reviewable diff. Do not claim in-game validation unless performed.
6. Report changed files, unresolved canon, preserved functional information, validation performed and remaining limitations.

## Learning from feedback
Record explicit developer corrections in references/author-profile.md or a project-local approved feedback ledger. Keep exact original wording, context, correction and date when known. Separate confirmed preferences from inferred tendencies and synthetic examples. Never promote an assistant-generated example into an authentic developer sample. Do not generalize a character-specific correction into a global rule without evidence. Do not silently alter this skill or collect unrelated personal information; propose updates for developer approval.
