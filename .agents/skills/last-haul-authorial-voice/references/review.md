# Review and audit protocol

For each changed passage, assess the following as pass, revise or not applicable:
1. Canon and mechanics: supported by current project evidence.
2. Speaker: recognizable purpose, knowledge and register.
3. Naturalness: believable spoken or written language for the medium.
4. Economy: no redundant exposition or obvious sensory narration.
5. Specificity: concrete details rather than generic filler.
6. Player agency: necessary information remains clear without needless solution disclosure.
7. Technical integrity: protected tokens, localization, branching and UI constraints preserved.
8. Emotional authenticity: stakes and tone fit the situation, not artificially heightened or flattened.
9. Corpus variation: no repeated catchphrases or uniform cadence across speakers.

Canon and technical integrity failures block acceptance. Revise other failures or document a deliberate exception. These are qualitative checks, not a scientifically validated authorship score.

## Broad audit
Inventory player-facing strings and narrative resources; exclude third-party licenses, generated data and internal debug text unless requested. Identify high-impact issues first. Review representative examples before sweeping changes. Apply small batches, inspect diffs, run available tests and verify UI/dialogue in-game where possible. Do not remove warnings or accessibility features without a functional replacement. Report untested areas explicitly.

## Feedback calibration
When the developer provides a rewrite, preserve both versions and identify what changed. Ask whether ambiguous corrections are global or context-specific. Prefer explicit developer decisions over inferred style. Maintain a small held-out set of developer-approved examples for future regression review; do not claim authorship accuracy percentages without meaningful evaluation.
