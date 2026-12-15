# Validation

Validation performed on Windows on 2026-12-14/15 with OpenCode 2.5.1, Node.js 26.12.1, git 2.56.1, and GitHub CLI 2.106.1.

Overall result: **pass**, with the limitations listed below.

## Checklist

| Area | Check | Result |
| --- | --- | --- |
| Config | `opencode.json` parses; default agent is `build`; default model is free DeepSeek Flash | PASS |
| Agents | 8 agents discovered: chief, planner, coding, debugger, reviewer, testing, research, documentation | PASS |
| Command | `commands/as-chief.md` exists and expands | PASS |
| Skill | `as-chief` skill exists and is loaded by the Chief | PASS |
| External skills | 13 skills present with licenses/attribution | PASS |
| Plugins | `opencode-dcp 3.2.2` and `opencode-mem 3.1.0` loaded | PASS |
| MCP | Context7 connected; Playwright connected | PASS |
| Free model | Probe returned `PROBE_OK` | PASS |
| Paid models | Probes returned HTTP 402 (empty balance) | EXPECTED |
| Chief delegation | `/as-chief` launched a Research subagent; Research returned `opencode v2.5.1` | PASS |
| Chief question | Native `question` tool invoked; non-interactive run cancelled it as expected | PASS |
| Memory CRUD | Add, search, forget round trip; UI returned HTTP 200 | PASS |
| Playwright browser | Navigated to a data URL; found `PLAYWRIGHT_OK`; closed browser | PASS |
| Context7 query | Connected, but query returned monthly quota exceeded | LIMITED |
| DCP pruning | Plugin loaded and configured; not stress-tested on a long session | NOT EXERCISED |
| Auto-capture | Configured for 120s idle; not awaited end-to-end | NOT EXERCISED |

## Evidence

### Full verification

`.\scripts\verify.cmd` passed all offline and runtime checks. It confirmed:

- 8 agent files with descriptions, modes, and models.
- `/as-chief` command and `as-chief` skill.
- `default_agent: build`, free DeepSeek Flash default, DCP and memory plugins.
- Context7 URL and pinned Playwright package `@playwright/mcp@0.0.87`.
- `git push` approval permission.
- All 13 external skills.
- `opencode debug agents` discovery for all 8 agents.
- Free model probe `PROBE_OK`.
- `Context7 reports connected` and `Playwright reports connected`.
- `plugin list shows opencode-dcp` and `plugin list shows opencode-mem`.

### `/as-chief` delegation

Command used:

```powershell
opencode.cmd run --format json --archived "/as-chief Do not ask questions. Delegate exactly one read-only task to the research agent: determine the installed OpenCode version using opencode.cmd --version. Then report its answer. Do not edit files."
```

Observed:

- The command expanded and selected the Chief.
- The Chief loaded the `as-chief` skill.
- The Chief called `subagent` with `agent: research`.
- Research initially hit a shell permission denial; its allowlist was extended for `opencode.cmd --version`, and a direct retry returned `opencode v2.5.1`.
- The Chief stayed read-only.

### Native question tool

Command used:

```powershell
opencode.cmd run --format json --archived "/as-chief Use the native question tool to ask exactly one clarifying question ... Do not delegate, do not edit files ..."
```

Observed JSON event:

```json
{"type":"tool_use","part":{"type":"tool","tool":"question","state":{"status":"error", ...}}}
```

The non-interactive harness cancelled the question, and the Chief's final text correctly reported that the question tool was invoked but cancelled. This proves the native mechanism is wired; interactive TUI behavior still needs a human click-through.

### Memory

After the Windows compatibility work described below:

- `list` returned `{"success":true,"count":0,"memories":[]}`.
- `add` returned id `mem_1797308012735_fnpwpna2q` with tags `["validation","opencode-chief"]`.
- `search` returned the memory with similarity `70`.
- `forget` returned `{"success":true,"message":"Memory removed"}`.
- A follow-up list/search returned zero results.
- The loopback UI at `http://127.0.0.1:4747` returned HTTP 200 with title `OpenCode Memory Explorer`.
- The embedding worker produced a 384-dimension vector with `Xenova/all-MiniLM-L6-v2` q8.

### Playwright

```text
browser_navigate  -> data URL loaded
browser_find      -> heading "PLAYWRIGHT_OK" [level=1]
browser_close     -> browser closed
```

The test wrote `.playwright-mcp\page-*.yml` snapshots under the workspace root; these are test artifacts and are not part of the repository.

### Context7

`opencode mcp list` reports Context7 connected. A real query returned:

```text
Monthly quota exceeded. Create a free API key at context7.com/dashboard for more requests.
```

No retry was attempted. Add a free API key or wait for the quota reset to exercise Context7 queries.

## Windows memory compatibility

This machine initially failed to initialize opencode-mem's local ONNX embeddings. The failure chain was:

1. The Visual C++ runtime DLLs were missing from the system path used by the ONNX binding.
2. `C:\Windows\System32\onnxruntime.dll` (version 1.17.1, Windows ML) shadowed the plugin's newer runtime.
3. After making DLLs discoverable, the binding still failed because the newer binding requested an ORT API version the system DLL did not support.
4. The first successful runtime load then hit the plugin's 60-second embedding-subprocess request timeout during the initial model download.

The working local configuration is:

- `opencode-mem@3.1.0` pinned; auto-update disabled.
- Plugin cache `onnxruntime-node` and `onnxruntime-common` replaced with **1.17.3** (napi-v3), matching the Windows ORT API.
- Compatible VC runtime DLLs copied next to the napi-v3 binding; `dxil.dll` copied from VS Code.
- `dist\embedding\onnxruntime-resolve.js` patched so the binding directory is prepended to the worker's `PATH`; the original is saved as `onnxruntime-resolve.js.bak`.
- Embeddings switched to `Xenova/all-MiniLM-L6-v2` q8 and pre-warmed through the plugin's own worker with a longer timeout. The model is cached under `~/.opencode-mem/data/.cache`.
- Old runtime backup: `C:\Users\bayus\AppData\Local\Temp\opencode-mem-ort-backup-20261214-224755`.

This is a **machine-local cache patch**, not something the repository installer performs automatically. Do not delete or modify `C:\Windows\System32\onnxruntime.dll`. On another Windows machine, the portable options are:

- Install the Microsoft Visual C++ Redistributable and reproduce the pinned 1.17.3 runtime + PATH patch, or
- Use remote embeddings by setting `embeddingApiUrl` and `embeddingApiKey` in `opencode-mem.jsonc` and pruning the local ONNX stack.

The repo's default memory file uses the working local model and q8 dtype. A plugin upgrade can overwrite the cache patch, so re-check memory after upgrading `opencode-mem`.

## Known limitations

- **Context7 quota:** connected but not query-capable until a key is added or quota resets.
- **Auto-capture:** enabled with a 120-second idle delay and the free DeepSeek Flash model, but the end-to-end capture was not awaited during validation. The manual CRUD path is verified.
- **Interactive question UI:** the native tool call is verified; the TUI answer flow was not automated.
- **DCP:** loaded and configured, but a long-session pruning stress test was not performed.
- **Statusline plugin:** evaluated and removed. It is TUI-only and could not be validated non-interactively; keeping it would add risk without being required.
- **Paid models:** unavailable until credit is added; the router is free-only.
- **Single memory owner:** on Windows, only one OpenCode session should use the memory database at a time.
- **Plugin cache patch:** machine-local and not portable; see the compatibility section.

## Reproduce

```powershell
cd C:\Users\bayus\Projects\opencode-chief
.\scripts\verify.cmd
opencode.cmd debug agents
opencode.cmd mcp list
opencode.cmd plugin list
```

Expected: all verification checks pass, 8 custom agents are listed, Context7 and Playwright are connected, and both plugins are present.
