<div align="center">

# Chief OpenCode

### One command. A full software engineering team.

A professional, multi-agent OpenCode ecosystem: one orchestrator, seven specialists, persistent memory, live library docs, real browser testing, and context pruning.

[![OpenCode](https://img.shields.io/badge/OpenCode-2.5%2B-111827?style=flat-square)](https://opencode.ai)
[![Agents](https://img.shields.io/badge/agents-8-0ea5e9?style=flat-square)](#the-team)
[![Skills](https://img.shields.io/badge/external%20skills-20-8b5cf6?style=flat-square)](#external-skills)
[![MCP](https://img.shields.io/badge/MCP-Context7%20%2B%20Playwright-10b981?style=flat-square)](#mcp-servers)
[![License](https://img.shields.io/badge/license-MIT-f59e0b?style=flat-square)](LICENSE)

</div>

```text
You ──▶ /as-chief ──▶ Chief
                        ├─ Planner      architecture, risks, acceptance criteria
                        ├─ Coding       implementation, refactors, UI/API/DB
                        ├─ Testing      unit, integration, E2E, Playwright
                        ├─ Reviewer     independent correctness + security review
                        ├─ Debugger     root cause, not symptom chasing
                        ├─ Research     official docs, versions, compatibility
                        └─ Docs         README, API, architecture, changelogs
```

## Why this exists

Most agent setups are either one generalist doing everything, or a swarm of overlapping agents with no clear ownership. Chief OpenCode takes the opposite approach:

- **Exactly one agent per role.** Planning lives in Planner. Debugging lives in Debugger. No `planner-frontend` / `coding-backend` sprawl.
- **The Chief coordinates, it does not code.** It clarifies intent and the edge cases around it, selects specialists, resolves conflicts, and verifies the result.
- **Evidence beats confidence.** Tests must actually run. Reviews cite files and lines. Research cites primary sources.
- **Free-model first.** The default router uses OpenCode's free models and keeps paid upgrade slots documented, not hard-coded.
- **Global by design.** Agents, commands, and the Chief skill are available in every project.

## Installation

The recommended installation path is agent-driven. Open OpenCode and send it this prompt:

> Read https://raw.githubusercontent.com/bayusetiawan42/opencode-chief/master/INSTALL.md and follow it to install OpenCode Chief globally on this machine. Back up my existing OpenCode configuration first, preserve my models, providers, and credentials, and verify the installation when done.

OpenCode will read `INSTALL.md` from the public repository and perform the installation. `INSTALL.md` is the source of truth for installation, verification, and troubleshooting.

Then open any project and run:

```text
/as-chief build a small notes API with tests and a browser smoke test
```

Or invoke a specialist directly:

```text
@planner plan the migration from REST to tRPC
@debugger find the root cause of the intermittent 502
@reviewer review the current branch for security regressions
```

## The team

| Agent | Owns | Default mode |
| --- | --- | --- |
| **Chief** | Intent, collaboration, delegation, quality, final report | primary |
| **Planner** | Requirements, architecture, risks, edge cases, roadmaps | all |
| **Coding** | Frontend, backend, full-stack, APIs, databases, refactors | all |
| **Debugger** | Reproduction, evidence, root cause, failure analysis | all |
| **Reviewer** | Correctness, security, performance, regressions, tests | all (read-only) |
| **Testing** | Unit, integration, E2E, regression, browser automation | all |
| **Research** | Official docs, libraries, APIs, versions, feasibility | all |
| **Documentation** | README, API docs, architecture, guides, changelogs | all |

No redundant `security`, `ui-ux`, or `devops` agents. Security and performance are part of Reviewer; UI/UX is part of Coding and Reviewer; deployment is shared by Coding, Testing, and Documentation. This keeps ownership clear.

## `/as-chief`

`/as-chief` is a command that switches the session to the **Chief** agent and loads the `as-chief` skill. The Chief:

1. Opens every response with a clarification blockquote — `I clarified your request as` plus a one- or two-sentence restatement of intent and expected outcome, flagging anything it inferred, and translated into your language (`Saya klarifikasi permintaan Anda sebagai` for Indonesian).
2. Inspects the project before asking or proposing anything, reports what it found in **Context and conflicts**, and asks only what the repository cannot answer.
3. Then states three intake sections — **Context and conflicts**, **Risks**, **Alternatives** — before delegating or acting: mandatory on every turn, a few short lines for a trivial request and expanded when the request is material.
4. Applies an edge-case lens: empty or malformed input, duplicate and retried runs, partial failure, permissions, concurrency, rollback, i18n, time zones, data migration.
5. Writes in a balanced high-signal style: outcome first, one idea per line, at most five visible list items (completeness-required evidence exempt), one next action, and no recap or closer. The blockquote and intake sections above stay mandatory and in place, but their text follows the same line rules; safety and clarity override brevity.
6. Uses OpenCode's native **`question` tool** for real decisions.
7. Selects only the specialists the task needs.
8. Delegates with bounded briefs and acceptance criteria.
9. Treats a failed or interrupted subagent as retryable once: it resumes the same session with the prompt `continue`, then escalates to you with options if that fails. It does not silently spawn a replacement or do the work itself.
10. Runs a test/review/fix loop for code changes.
11. Produces a final report with evidence and remaining risks.

The Chief does not edit files directly: `edit` is denied, so implementation goes to Coding and verification to Testing/Reviewer. It does have full shell access by explicit owner choice, including install, commit, and push, with no permission prompts.

That is a deliberate trade-off, not a safety guarantee. Permission rules are ordered and the last match wins; agent rules come after global rules, so the Chief's `shell: *` allow overrides the global `ask` rules for `git push`, `git reset --hard`, `git clean`, `rm -rf`, and recursive `Remove-Item`. Those asks do not protect Chief shell commands. The prompt forbids shell redirection, `Set-Content`, heredocs, or one-liners to modify repository source files, and requires explicit user approval before commit, push, deploy, data deletion, credential rotation, or infrastructure changes. Both are behavioral rules, not enforced permissions. Because the Chief reads repository content and web output (`read`, `webfetch`, `websearch`), an untrusted file or page could prompt-inject it into destructive or exfiltrating shell commands; the prompt rules are the only barrier.

## What is installed

### Global OpenCode components

```text
~/.config/opencode/
├── opencode.json          # models, MCP, plugins, safe permissions
├── cli.json               # TUI settings (schema only by default)
├── dcp.jsonc              # dynamic context pruning
├── opencode-mem.jsonc     # persistent memory
├── agents/                # 8 agent definitions
├── commands/as-chief.md   # /as-chief
└── skills/
    ├── as-chief/SKILL.md  # orchestration playbook
    └── external/          # curated upstream skills + attribution
```

### MCP servers

| Server | Purpose | Safety |
| --- | --- | --- |
| **Context7** | Current library/framework/API docs | Remote, read-only docs, no credentials stored |
| **Playwright** | Browser automation and E2E testing | Headless, isolated profile, workspace-scoped |

### Plugins

| Plugin | Purpose | Notes |
| --- | --- | --- |
| **opencode-dcp** | Compresses stale context, prunes duplicate/error tool output | Pin `3.2.2`; AGPL-3.0; subagents excluded |
| **opencode-mem** | Local persistent memory + profile + loopback UI | Turso vector store; all-MiniLM q8 embeddings; auto-capture on free model |

### External skills

Curated, pinned, attributed:

- **Superpowers** (MIT): brainstorming, writing plans, executing plans, systematic debugging, TDD, requesting code review, verification before completion, git worktrees.
- **Anthropic Skills** (Apache-2.0): frontend design, webapp testing, MCP builder, skill creator, doc co-authoring.
- **Anti-Slop** (MIT): a filter for UI, web pages, user-facing copy, and code comments, with the `antislop` core plus UI, copywriting, human, layout/mobile, code, and pixel variants; the Chief loads it for that work and requires its Delivery Gate result.

See [`external/README.md`](external/README.md) and [`external/manifest.json`](external/manifest.json) for exact repositories, commits, licenses, and installed skill IDs.

## Requirements and caveats

- **OpenCode 2.5+**, Node.js 20+, and PowerShell 7+ (or Windows PowerShell 5.1) for the installer.
- **Windows local memory:** `opencode-mem` uses a local ONNX embedding runtime. On some Windows systems the system `onnxruntime.dll` shadows the plugin's runtime, and the Visual C++ runtime may be missing. This machine was fixed by pinning a compatible ONNX runtime and warming the model; see [`docs/validation.md`](docs/validation.md#windows-memory-compatibility). If you do not want local ONNX, configure an OpenAI-compatible embeddings endpoint in `opencode-mem.jsonc` instead.
- **Context7 quota:** the anonymous Context7 endpoint can hit its monthly quota. If tools return a quota error, add a free API key at `context7.com/dashboard` or wait for the quota reset.
- **Paid models:** the default router is free-only because this OpenCode workspace has no balance. Paid models return HTTP 402 until you add credit.
- **Single memory owner on Windows:** only one OpenCode session should own the memory database at a time. `tursoMultiprocessWal` is disabled for this reason.

## Model routing

The router is intentionally free-first because this machine's OpenCode balance is empty. Paid models are documented as upgrade slots, never silently selected.

| Role | Model | Why |
| --- | --- | --- |
| Chief, Planner, Coding, Debugger, Testing, Documentation | `opencode/deepseek-v4.1-flash-free` | 200k context, tools, reasoning variants, zero cost |
| Reviewer | `opencode/muse-ember-1.1-free` | Independent model + 1M context |
| Research | `opencode/muse-ember-1.1-free` | 1M context for long documentation |

To use paid models later, edit the `model:` line in the relevant agent file. See [`docs/model-routing.md`](docs/model-routing.md).

## Repository layout

```text
opencode-chief/
├── INSTALL.md              # agent-executable installation guide
├── agents/                 # source of truth for every global agent
├── commands/as-chief.md
├── skills/as-chief/
├── config/                 # opencode.json, cli.json, dcp, mem
├── external/               # pinned skill manifest + attribution
├── scripts/install.cmd     # idempotent installer with backup
├── scripts/verify.cmd      # discovery + config checks
└── docs/                   # architecture, routing, validation notes
```

## Documentation

- [`docs/architecture.md`](docs/architecture.md) — ownership, delegation, permissions, MCP and plugin design.
- [`docs/model-routing.md`](docs/model-routing.md) — free-first routing, variants, and paid upgrade slots.
- [`docs/validation.md`](docs/validation.md) — what was tested, evidence, and known limitations.

## Verify

```powershell
.\scripts\verify.cmd
opencode.cmd debug agents
opencode.cmd mcp list
opencode.cmd plugin list
```

Expected: 8 custom agents, `/as-chief` command, `as-chief` skill, 20 external skills, Context7 connected, Playwright connected, DCP and opencode-mem loaded.

## Credits

Built on [OpenCode](https://opencode.ai). External skills are the work of their respective authors and remain under their original licenses. Plugin licenses are documented in [`docs/architecture.md`](docs/architecture.md).

## License

MIT for this repository's original agents, command, skill, configs, and scripts. External skills and plugins retain their own licenses.
