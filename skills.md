# skills.md — Hades Co-op Mod

Skill configuration for coding agents in this repository. It lists the skills that are really installed and available where this project runs, when to use each one, and what is missing. Checked on 2026-12-31.

Read `AGENTS.md` first for the project rules. This file only covers skills.

## How skills work in Freebuff (short)

- Account skills live in J's Freebuff account and are offered in every chat, on every device.
- Project skills live in this repo under `.agents/skills/<name>/SKILL.md` (Freebuff also reads `.claude/skills/`). Each needs YAML frontmatter; the `name` must match the folder.
- Both levels are discovered at the start of a session. The agent loads one by name with its skill tool; loading it makes the agent follow that written procedure.
- For subagents: give the subagent the skill name and the path to its `SKILL.md` so it can read it itself.
- A skill is a written procedure. It does not add tools or a compiler.

## Project skills (this repository)

### `hades-coop-test-verify` — mandatory before reporting any change done

- Location: `.agents/skills/hades-coop-test-verify/SKILL.md` (versioned in this repo).
- Purpose: runs what can be checked without Hades on Windows: `bash tools/lua_check.sh`, `bash tests/run.sh`, coverage judgement for modules that need the real game, and the honest report format (VERIFIED, LIKELY, UNKNOWN, DISPROVEN).
- When to use it: after every Lua or C++ change, and before saying a task is finished.
- Limits: it cannot test in-game behaviour. Anything that needs Hades running is listed in `docs/coop-test-checklist.md` and `docs/test-sheet-0.5.0.md` and stays UNKNOWN until J runs it on his Windows PC.

## Account skills relevant to this project

These are installed on J's account and offered in every chat. Use them as written; do not copy them into the repo.

| Skill | Mandatory? | Use it when |
|---|---|---|
| `test-driven-development` | mandatory for code changes | Writing a regression case for a Lua fix or new behaviour before changing the hook code. |
| `systematic-debugging` | mandatory for bugs | A test fails, a hook errors, or Player 2 behaviour is wrong. Find the cause before editing. |
| `verification-before-completion` | mandatory | Before reporting a task done or committing: run the commands, read the output, claim only what it shows. |
| `requesting-code-review` | optional, recommended for larger changes | Before merging or finishing a change that touches shared hooks, the menu or the C++ layer. |
| `writing-plans` | optional | A task has several steps or touches more than one module. |
| `executing-plans` | optional | A written plan exists and you implement it yourself. |
| `brainstorming` | optional | J asks for a new feature or option. Keep new options off by default and justify them. |
| `superpowers-core` | reference | Code-reviewer prompt template and the writing-good-tests reference used by the skills above. |
| `security-review` | optional, low value here | Only if a change touches file paths, archive extraction or external tooling; the mod has no network or account surface. |
| `improve-codebase-architecture` | optional, rare | Only if J asks for an architecture review. Do not start refactors on your own. |
| `find-skills` | optional | When J asks for a skill that is not listed here, or to check whether one exists. |

## Installed skills that do not fit this project

- `frontend-design` and `impeccable`: for web and app interfaces. This mod's UI is Hades menu screens in `.sjson` plus Lua. Do not load them for menu text or config work. Use `docs/` and the existing menu checks instead.
- BookTracker design skills (`design`, `brand`, `design-system`, `ui-styling`, `slides`, `banner-design`): they live only in the BookTracker repo and are not available here.

## Not installed, do not assume

No Lua, C++, Windows DLL, Hades reverse-engineering or game-modding skill is installed. Do not name one as available. If J asks for such a skill, use `find-skills` to look for a trusted one, report what you find, and add it only with J's approval. Until then, follow `AGENTS.md`, `.clang-format`, `tools/cpp_syntax_check.md` and the docs in `docs/`.

## Keeping this file current

Update this file when a skill is added, removed or renamed in this repo or on J's account, or when a workflow here changes. Do not list a skill that you have not seen installed. State the date of the last check at the top.
