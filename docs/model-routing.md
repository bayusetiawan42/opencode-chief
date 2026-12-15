# Model routing

## Principles

1. **Free-first by default.** This OpenCode workspace has no paid balance. Paid probes return HTTP 402, so the committed router must work without credit.
2. **Explicit, not magic.** Every agent names its model in frontmatter. There is no silent paid fallback.
3. **Independent review.** Reviewer and Research use a different free model from the implementation agents, so review is not just the same model agreeing with itself.
4. **Variants are intentional.** The `#high` suffix requests the model's high reasoning variant where supported.

## Default routing

| Agent | Model | Context | Why |
| --- | --- | --- | --- |
| Chief | `opencode/deepseek-v4.1-flash-free#high` | 200k | Fast orchestration; tools; high reasoning |
| Planner | `opencode/deepseek-v4.1-flash-free#high` | 200k | Structured plans and acceptance criteria |
| Coding | `opencode/deepseek-v4.1-flash-free#high` | 200k | Implementation with tools and edits |
| Debugger | `opencode/deepseek-v4.1-flash-free#high` | 200k | Evidence-driven root cause analysis |
| Testing | `opencode/deepseek-v4.1-flash-free#high` | 200k | Test design and execution |
| Documentation | `opencode/deepseek-v4.1-flash-free#high` | 200k | README/API/architecture writing |
| Reviewer | `opencode/muse-ember-1.1-free#high` | 1M | Independent model; long diffs and logs |
| Research | `opencode/muse-ember-1.1-free#high` | 1M | Long documentation and source material |

Global default:

```json
{
  "model": "opencode/deepseek-v4.1-flash-free",
  "default_agent": "build"
}
```

`build` remains the default agent for fast direct edits. The Chief is opt-in through `/as-chief`, so a small one-line change does not pay the orchestration overhead.

## Verified model facts

From `opencode.cmd api get /api/model` on 2026-12-14:

| Model | Input / output cost per 1M tokens | Context | Variants |
| --- | --- | --- | --- |
| `deepseek-v4.1-flash-free` | $0 / $0 | 200,000 | low, high, max |
| `muse-ember-1.1-free` | $0 / $0 | 1,048,576 | minimal, low, medium, high, xhigh, max |
| `deepseek-v4.1-flash` | $0.12 / $0.48 | 1,000,000 | low, high, max |
| `deepseek-v4-pro` | $1.74 / $3.48 | 1,000,000 | high, max |
| `claude-sonnet-5-5` | $2.00 / $10.00 | 1,000,000 | low, medium, high, xhigh, max |
| `claude-opus-4-8` | $5.00 / $25.00 | 1,000,000 | low, medium, high, xhigh, max |
| `gpt-5.5` | $5.00 / $30.00 | 1,050,000 | none, low, medium, high, xhigh |
| `gpt-5.4` | $2.50 / $15.00 | 1,050,000 | none, low, medium, high, xhigh |

All listed models report `tools: true`. The free DeepSeek probe returned `PROBE_OK`; paid DeepSeek probes returned HTTP 402 with an empty-balance message.

## Changing a route

Edit the frontmatter of the relevant file in `agents/`:

```yaml
---
description: ...
mode: all
model: "opencode/deepseek-v4.1-flash-free#high"
---
```

Then copy the file into the global config (or rerun the installer):

```powershell
Copy-Item .\agents\reviewer.md "$HOME\.config\opencode\agents\reviewer.md" -Force
```

Rules:

- Format is `provider/model` or `provider/model#variant`.
- Use a variant only if the model lists it.
- Keep `default_agent: build` unless you deliberately want every session to start with the Chief.
- Do not add an automatic paid fallback; if a model returns 402, choose another model explicitly.

## Paid upgrade slots

When credit is available, sensible upgrades are:

| Role | Candidate | Trade-off |
| --- | --- | --- |
| Chief / Planner | `opencode/claude-sonnet-5-5#high` | Better planning and tool use; higher cost |
| Coding / Debugger | `opencode/deepseek-v4-pro#high` | Strong coding at lower cost than Claude/GPT |
| Reviewer | `opencode/claude-opus-4-8#high` | Strongest independent review; highest cost |
| Research | `opencode/gpt-5.5#high` | Long-context synthesis; high cost |

These are documented options, not defaults. Verify the current catalog and balance before switching:

```powershell
opencode.cmd api get /api/model
```

## Limitations

- Free models can be slower or temporarily unavailable; retry or switch explicitly.
- Context limits are model-specific; the 200k DeepSeek route is not suitable for very large repositories without retrieval or targeted reads.
- Reviewer independence is model-level, not a security boundary. It can still share the same blind spots as the implementer.
- Auto-capture uses `deepseek-v4.1-flash-free`; if that model is unavailable, memory capture is skipped and the error is reported.
