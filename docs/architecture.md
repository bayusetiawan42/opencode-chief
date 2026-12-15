# Architecture

Chief OpenCode is a global OpenCode V2 setup: one orchestrator, seven specialists, two MCP servers, two server plugins, and a curated external-skill library. The design goal is clear ownership, not maximum agent count.

## Component map

```text
~/.config/opencode/
├── opencode.json          models, default agent, MCP, plugins, safety permissions
├── cli.json               TUI settings (schema only by default)
├── dcp.jsonc              dynamic context pruning
├── opencode-mem.jsonc     persistent memory
├── agents/                8 agent definitions
├── commands/as-chief.md   /as-chief entry point
└── skills/
    ├── as-chief/          orchestration playbook
    └── external/          20 pinned upstream skills
```

The repository is the source of truth. `scripts/install.cmd` (which runs `install.ps1` with an execution-policy bypass) copies these files into the global config, merges `opencode.json` instead of replacing existing models/providers, and backs up the previous config first.

## Ownership model

| Agent | Mode | Writes files? | Delegates? | Primary responsibility |
| --- | --- | --- | --- | --- |
| **Chief** | primary | Edit denied; shell can write | Yes | Clarify intent, choose specialists, resolve conflicts, verify evidence, report |
| **Planner** | all | No | No | Requirements, architecture, risks, acceptance criteria, execution plans |
| **Coding** | all | Yes | No | Features, refactors, UI, APIs, databases |
| **Debugger** | all | Yes | No | Reproduction, evidence, root cause, failure fixes |
| **Reviewer** | all | No | No | Independent correctness, security, performance, regression review |
| **Testing** | all | Yes | No | Unit, integration, E2E, regression, browser tests |
| **Research** | all | No | No | Official docs, versions, APIs, compatibility, feasibility |
| **Documentation** | all | Yes | No | README, API reference, architecture notes, guides, changelogs |

There is deliberately no `security`, `ui-ux`, or `devops` agent:

- Security and performance are review concerns, owned by **Reviewer**.
- UI/UX is implementation plus review, owned by **Coding** and **Reviewer**.
- Deployment is shared by **Coding** (build/deploy code), **Testing** (verification), and **Documentation** (runbooks).

Adding those roles would create overlapping ownership without adding a distinct decision-maker.

## Chief contract

The Chief does not edit files directly:

- `edit: *` is denied, so the edit/write/patch tools are unavailable and implementation is delegated.
- `shell: *` is allowed. Full shell access is an explicit owner choice, with no permission prompts, so the Chief can install, commit, and push.
- `subagent: *` is allowed; delegation to specialists is the policy for implementation.
- The agent has a 48-step budget, enough for a multi-specialist engagement but not an unbounded loop.

This is a deliberate trade-off, not a safety guarantee. Permission lists are ordered and the last matching rule wins; agent rules are appended after global rules, so the Chief's `shell: *` allow overrides the global `ask` rules for `git push`, `git reset --hard`, `git clean`, `rm -rf`, and recursive `Remove-Item`. `edit: deny` blocks only the edit/write/patch tools; shell can still write files. Shell runs with the user's full filesystem, process, and network authority. The prompt forbids shell redirection, `Set-Content`, heredocs, or one-liners to modify repository source files, and requires explicit user approval before commit, push, deploy, data deletion, credential rotation, or infrastructure changes. Those are behavioral rules, not enforced permissions. Because the Chief reads repository content and web output, an untrusted file or page could prompt-inject it into destructive or exfiltrating shell commands; the prompt rules are the only barrier.

The Chief must:

1. Open every response with a clarification blockquote — `I clarified your request as` plus a one- or two-sentence restatement, with the label translated when the user writes another language (`Saya klarifikasi permintaan Anda sebagai`).
2. Inspect the repository before asking or proposing anything, and report the findings in **Context and conflicts**; ask only what the repository cannot answer.
3. Then state three intake sections — **Context and conflicts**, **Risks**, **Alternatives** — before any plan, delegation, or mutating decision. They are mandatory on every turn but proportional in detail: a few short lines when the request is trivial, expanded when it is material, never one long line.
4. Apply an edge-case lens — empty or malformed input, duplicate and retried runs, partial failure, permissions, concurrency, rollback, i18n, time zones, data migration — and surface the cases that fit the request.
5. Write in a balanced high-signal voice: lead with the outcome, one idea per line, paragraphs of at most three sentences, at most five visible list items (completeness-required evidence exempt), one next action, and no recap or closer. The opening blockquote and three intake sections keep their structure and position as protocol, but their text follows the same line rules: one short idea per line, with an item broken onto an indented line rather than run long. Expand for risk, ambiguity, or explanation, since safety and clarity override brevity.
6. Use OpenCode's native `question` tool for decisions that materially change the outcome.
7. Select only the specialists the task needs.
8. Send bounded briefs with context, constraints, and acceptance criteria; for UI, copy, or code-comment work, require the Anti-Slop skill and its Delivery Gate result.
9. Resume a subagent whose result is `state="failed"` or `state="error"`, or a transient error (rate limit, network, timeout, provider 5xx, interrupted run) once, by calling `subagent` with the same `sessionID` and the prompt `continue`. If it fails again, stop and report options to the user; do not spawn a replacement subagent or do the work yourself, and state the exception if the original session is unusable.
10. Require tests and review for code changes.
11. Report evidence, files changed, and remaining risks.

The `as-chief` skill owns the response template — the opening blockquote, the three intake sections, and the response skeleton — plus the detailed playbook: question protocol, routing matrix, delegation brief template, parallelization rules, verification loop, and report format. The agent prompt (`agents/chief.md`) carries the same contract as a fallback when the skill cannot be loaded.

## `/as-chief`

`commands/as-chief.md` sets `agent: chief` and loads the `as-chief` skill. `$ARGUMENTS` carries the user's request. The command is intentionally thin; the skill owns the workflow so it can be updated independently.

## Permissions and safety

Permissions are ordered lists; the last matching rule wins.

- Global `opencode.json` marks destructive shell operations as `ask`: `git push`, `git reset --hard`, `git clean`, `rm -rf`, and recursive `Remove-Item`.
- The Chief's agent-level `shell: *` allow wins over those global asks, so they do not constrain its shell commands; the prompt's approval and no-bypass rules are the only limits.
- Planner cannot edit or run arbitrary shell commands.
- Reviewer cannot edit and cannot run destructive git commands.
- Research can only run a narrow allowlist of read-only version/registry commands (`npm view`, `gh api`, `git ls-remote`, `opencode --version`, etc.).
- Coding, Debugger, Testing, and Documentation can edit and use the shell for their work.

The installer preserves existing models, providers, MCP servers, plugins, and permissions by merging rather than replacing. It never copies credentials into the repository. `service.json`, auth files, databases, and `.env` files are ignored by `.gitignore`.

## MCP servers

### Context7

- Type: remote HTTP MCP.
- URL: `https://mcp.context7.com/mcp`.
- Purpose: current library, framework, SDK, API, and CLI documentation.
- Safety: read-only documentation service; no credentials are stored in this repository.
- Caveat: the anonymous endpoint has a monthly quota. A quota error is surfaced to the agent; the documented fallback is a free Context7 API key or waiting for the reset.

### Playwright

- Type: local stdio MCP.
- Package: `@playwright/mcp@0.0.87` (Apache-2.0), launched with `npx -y`.
- Flags: `--headless --isolated`, so each session gets an isolated browser profile.
- Purpose: browser automation, UI verification, E2E smoke tests, screenshots, console/network inspection.
- Safety: workspace-scoped by default; no unrestricted file access flag is enabled.
- Browsers: Chromium may need `npx playwright install chromium` on a fresh machine.

## Plugins

### opencode-dcp 3.2.2

- Package: `@tarquinen/opencode-dcp@3.2.2`.
- License: AGPL-3.0.
- Purpose: compress stale context, deduplicate tool output, purge old errors.
- Configuration: `dcp.jsonc`.
  - Automatic strategies enabled.
  - Compression range mode with a 65% max / 25% min context window.
  - Two-turn protection window; user messages and tagged content protected.
  - Subagent compression disabled to avoid surprising nested behavior.
- Pin the version. Auto-update is disabled.

### opencode-mem 3.1.0

- Package: `opencode-mem@3.1.0`.
- License: MIT.
- Purpose: persistent project memory, user profile, semantic recall, loopback web UI.
- Configuration: `opencode-mem.jsonc`.
  - Local Turso vector store at `~/.opencode-mem/data`.
  - Local embeddings: `Xenova/all-MiniLM-L6-v2`, q8, 384 dimensions.
  - Auto-capture after 120 seconds of idle using `opencode/deepseek-v4.1-flash-free`.
  - Project-scoped memories; child sessions are not captured.
  - UI bound to `127.0.0.1:4747`.
  - `tursoMultiprocessWal` disabled because Windows allows one owning session.
- Caveat: local ONNX embeddings on Windows may require the compatibility workaround documented in [`validation.md`](validation.md#windows-memory-compatibility).

### Considered but not installed

- **opencode-subagent-statusline 2.1.1** (MIT): a TUI sidebar for subagent status. It was evaluated but removed because it is TUI-only and could not be validated in the non-interactive harness. Keeping it would add a failure mode without being required by the Chief workflow.
- **Superpowers plugin**: its orchestration bootstrap overlaps with the Chief. Only its skills are installed, not its plugin.
- **opencode-supermemory**, **Magic Context**, and other memory plugins: redundant with opencode-mem or require external services/keys.

## External skills

External skills are pinned by repository commit and installed with attribution:

- **Superpowers** (`obra/superpowers`, MIT): brainstorming, writing plans, executing plans, systematic debugging, TDD, requesting code review, verification before completion, git worktrees.
- **Anthropic Skills** (`anthropics/skills`, Apache-2.0): frontend design, webapp testing, MCP builder, skill creator, doc co-authoring.
- **Anti-Slop** (`miqdadbadjuber/anti-slop`, `823aa67`, MIT): `antislop`, `antislop-ui`, `antislop-copywriting`, `antislop-human`, `antislop-layoutmobile`, `antislop-code`, `antislop-pixel`. The Chief must load `antislop` before work that produces or reviews UI, web pages, user-facing copy, or code comments, add the matching specialty skill, and require every such delegation to load it and return the Delivery Gate result (a review without it is sent back); backend, data, infrastructure, and test-only work is out of scope. The gate is prompt-level, not runtime-enforced.

They live under `skills/external/<repo>/<skill>/` with `ATTRIBUTION.md` and `LICENSE.txt` at the group level. The manifest records exact commits and licenses. No per-role internal skill collections are created; the agents share the same curated library.

## Failure handling

- If an MCP server fails to start, agents continue with built-in tools and report the limitation.
- If memory cannot initialize, semantic recall is skipped and the agent reports the error rather than silently claiming memory works.
- If a paid model is selected without balance, OpenCode returns HTTP 402; the default router avoids paid models entirely.
- If Context7 is rate-limited, agents fall back to official web sources and state that Context7 was unavailable.
