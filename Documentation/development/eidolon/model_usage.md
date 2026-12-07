# EIDOLON — Model Usage (Milestone 1)

Goal-mandated routing vs this session's actual capability.

| Agent | Goal model id | Provider/endpoint | Free? | Role | This session status |
|---|---|---|---|---|---|
| ERNIE (orchestrator) | baidu/ernie-5.5-flash-preview:free | OpenRouter | free | PM, final authority, coding | ACTIVE (this model). Cannot read images. |
| Flint (coder) | recursive/flint-v1.1:free | OpenRouter | free | GDScript, generation, tests | NOT AVAILABLE — no API key/config. Work done by ERNIE. |
| Nemotron Ultra (planner) | nvidia/nemotron-3-ultra-550b-a55b:free | OpenRouter | free | planning/review | NOT AVAILABLE. |
| Nemotron Super VL (vision QA) | nvidia/nemotron-3.5-super-vl:free | OpenRouter | free | screenshot/reference analysis | NOT AVAILABLE + orchestrator can't read images. BLOCKER for visual QA. |
| Gemma (support) | google/gemma-4-31b-it:free | OpenRouter | free | review/docs/tests | NOT AVAILABLE. |
| Sonnet (3D assets ONLY) | claude-sonnet via Claude Code | Anthropic | PAID (authorized exception) | 3D asset creation only | NOT AVAILABLE — no ANTHROPIC_API_KEY; Claude Code not invoked from here. |

## Routing/cost enforcement
- No paid OpenRouter endpoints used. No silent fallback. No spend incurred.
- Model IDs above are recorded as specified by goal.md; they could NOT be verified
  against OpenRouter (no key). Availability/pricing must be re-verified when keys exist.
- Fallback list (free, to verify): qwen/qwen3-coder:free, deepseek/deepseek-chat-v3:free,
  llama-3.3-70b:free for coding; a free VL model (e.g. qwen2.5-vl:free) for vision.

## Sonnet invocations
- None yet. Per goal §8, Sonnet is BLOCKED until greybox is built, reviewed, and
  ERNIE-approved in progress.md. No 3D asset deliverable authorized to date.

## Consequence
Because the specialized free models + vision + Sonnet are unreachable in this
session, ERNIE performs audit/design/code/QA directly. Items that genuinely need
vision (reference confirmation, screenshot critique) or Sonnet (custom 3D assets)
are flagged in progress.md as requiring those agents before the milestone can be
fully accepted per goal §15.