# External skills

Chief OpenCode deliberately does **not** ship a bespoke skill collection for every role. The agents already own their responsibilities. External skills are curated, pinned, and attributed so the team gets proven workflows without a second layer of overlapping prompts.

## What is installed

| Source | Commit | License | Skills |
| --- | --- | --- | --- |
| [Superpowers](https://github.com/obra/superpowers) | `522986d` | MIT | `brainstorming`, `writing-plans`, `executing-plans`, `systematic-debugging`, `test-driven-development`, `requesting-code-review`, `verification-before-completion`, `using-git-worktrees` |
| [Anthropic Skills](https://github.com/anthropics/skills) | `c82f95b` | Apache-2.0 | `frontend-design`, `webapp-testing`, `mcp-builder`, `skill-creator`, `doc-coauthoring` |
| [Anti-Slop](https://github.com/miqdadbadjuber/anti-slop) | `823aa67` | MIT | `antislop`, `antislop-ui`, `antislop-copywriting`, `antislop-human`, `antislop-layoutmobile`, `antislop-code`, `antislop-pixel` |

20 skills total.

## Why these

- **Planning and debugging:** Superpowers' planning, TDD, systematic debugging, and verification skills are small, opinionated, and compatible with the Chief's delegation model.
- **Review discipline:** `requesting-code-review` and `verification-before-completion` reinforce the rule that "done" needs evidence.
- **Frontend and browser work:** `frontend-design` and `webapp-testing` pair naturally with the Playwright MCP server.
- **Platform work:** `mcp-builder` and `skill-creator` cover extension work without adding another agent role.
- **Documentation:** `doc-coauthoring` complements the Documentation agent for long-form work.
- **UI, copy, and code-comment quality:** Anti-Slop is a filter, not a style guide. The Chief must load `antislop` before producing or reviewing UI, web pages, user-facing copy, or code comments, and add the matching `antislop-*` skill for the medium.

**Not installed:** Superpowers' orchestration plugin and its `using-superpowers`, `dispatching-parallel-agents`, and `subagent-driven-development` skills. They duplicate or conflict with the Chief's own orchestration contract. The skills are installed individually; the plugin is not.

**Anti-Slop gate:** the mandatory load-and-gate rule lives in the Chief contract (`agents/chief.md` and the `as-chief` skill), not in a plugin. Only the skills are installed.

## How installation works

[`scripts/install-external-skills.ps1`](../scripts/install-external-skills.ps1) downloads each repository at the pinned commit, copies the selected skill directories, and installs them under:

```text
~/.config/opencode/skills/external/superpowers/<skill>/SKILL.md
~/.config/opencode/skills/external/anthropic-skills/<skill>/SKILL.md
~/.config/opencode/skills/external/anti-slop/<skill>/SKILL.md
```

Each source's license and an attribution file are copied next to the skills. OpenCode discovers each `SKILL.md`; the grouping directories are not skills themselves.

## Updating

1. Review the upstream repository and license.
2. Update the commit and skill list in [`manifest.json`](manifest.json).
3. Refresh the license files in [`licenses/`](licenses/).
4. Run the installer with `-Force` and re-run the discovery checks.
5. Test the skills you actually use; upstream changes can alter assumptions.

Pinned commits make installs reproducible. Do not replace a commit with `main` in the manifest.
