# Validation

Validation performed on Windows on 2026-12-14/15 with OpenCode 2.5.1, Node.js 26.12.1, git 2.56.1, and GitHub CLI 2.106.1. The Chief response protocol change, the Chief's full shell access, the subagent recovery contract, the Chief voice contract, and the anti-slop external skills and gate were installed and revalidated on 2026-12-15; evidence is in the Chief response protocol, Chief shell access, Subagent recovery, Chief voice, and Anti-slop gate subsections below.

Overall result: **pass**, with the limitations listed below.

## Checklist

| Area | Check | Result |
| --- | --- | --- |
| Config | `opencode.json` parses; default agent is `build`; default model is free DeepSeek Flash | PASS |
| Agents | 8 agents discovered: chief, planner, coding, debugger, reviewer, testing, research, documentation | PASS |
| Command | `commands/as-chief.md` exists and expands | PASS |
| Skill | `as-chief` skill exists and is loaded by the Chief | PASS |
| External skills | 20 skills present with licenses/attribution | PASS |
| Plugins | `opencode-dcp 3.2.2` and `opencode-mem 3.1.0` loaded | PASS |
| MCP | Context7 connected; Playwright connected | PASS |
| Free model | Probe returned `PROBE_OK` | PASS |
| Paid models | Probes returned HTTP 402 (empty balance) | EXPECTED |
| Chief delegation | `/as-chief` launched a Research subagent; Research returned `opencode v2.5.1` | PASS |
| Chief question | Native `question` tool invoked; non-interactive run cancelled it as expected | PASS |
| Chief response protocol | Installed agent, skill, and command define blockquote → inspect → intake, and that order is asserted; drift assertions proven by negative tests | PASS |
| Chief shell access | Full shell grant installed (`shell: *` allow, `edit: *` deny); one live `git status --short` ran with no permission prompt; assertions proven by negative tests | PASS |
| Subagent recovery | Installed agent and skill carry the one-`continue` recovery contract for `state="failed"`/`state="error"`, checked by 8 assertions; one live quota-error resume completed, autonomous adherence not tested | PASS |
| Chief voice | Installed agent and skill contain the 14-bullet voice contract with 14 anchor assertions, including that the intake sections follow the line rules and no file says "one line each"; rendered line length and readability not measured | PASS |
| Anti-slop | Manifest, MIT license, agent/skill gate text, and the 7 installed skills verified by 21 assertions; the skills are advertised in a live session, but no live turn was observed obeying the gate | PASS |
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
- All 13 external skills (that run predates the anti-slop skills).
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
- The Chief stayed read-only (at the time of that run).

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

### Chief response protocol

The protocol change touches `agents/chief.md`, `skills/as-chief/SKILL.md`, and `commands/as-chief.md`. Install for this round:

```powershell
powershell -ExecutionPolicy Bypass -File .\scripts\install.ps1 -SkipExternalSkills
```

Backup taken before install: `C:\Users\bayus\.config\opencode-backups\pre-chief-20261215-122904`. The installer's offline verify returned:

```text
OFFLINE_PASS=82
OFFLINE_FAIL=0
exit 0
```

After tightening `scripts/verify.ps1` for the ordering fix, the full check passed:

```text
PASS_COUNT=95
FAIL_COUNT=0
EXITCODE=0
```

The offline slice (`-SkipRuntime`) was 82 PASS / 0 FAIL. Runtime was 13 assertions, all passing: 8/8 agents discovered, `free model probe returned PROBE_OK`, Context7 connected, Playwright connected, both plugins listed. This run predates the `Chief shell access`, `Subagent recovery`, `Chief voice`, and anti-slop groups; the current full run is 150 PASS / 0 FAIL.

The `Chief response protocol` group has 21 assertions. Per file (`agents\chief.md` and `skills\as-chief\SKILL.md`): two clarification labels, three exact intake bullets (`- **Context and conflicts** —`, `- **Risks** —`, `- **Alternatives** —`), a structural heading, and a skeleton-order check. For `commands\as-chief.md`: two labels, three section names, the inspection step, and an order check.

The ordering assertions were added because an independent review found a P1 contradiction: the prose ordered blockquote, inspection, then intake, while the response skeleton and the command did not. Inside the fenced response skeleton, the label must precede the marker `<inspect the workspace now`, which must precede `**Context and conflicts** —` (em dash U+2014). The command must order `clarification blockquote`, then `Inspect the workspace`, then `three intake sections`.

Negative tests, each on a fresh temp copy with `-SkipRuntime`; the temp copy was deleted afterwards:

```text
A: agents\chief.md, English label removed
   -> 2 FAIL: label check + ordering check (the order check anchors on the same label)
   -> exit 1

B: skills\as-chief\SKILL.md, "- **Risks** —" removed
   -> 1 FAIL
   -> exit 1

C: agents\chief.md, inspection marker removed (P1 regression)
   -> 1 FAIL: ordering check
   -> exit 1

D: commands\as-chief.md, clarification label removed (P2 regression)
   -> 1 FAIL: command label check
   -> exit 1
```

SHA256 parity: repository and installed copies match for all three protocol files. Repo state at final verification: seven modified files (`README.md`, `agents/chief.md`, `commands/as-chief.md`, `docs/architecture.md`, `docs/validation.md`, `scripts/verify.ps1`, `skills/as-chief/SKILL.md`) and no untracked files.

Encoding note: Windows PowerShell 5.1 `Get-Content -Raw` without `-Encoding UTF8` misdecodes the em dash. The check group reads with `-Encoding UTF8` and builds U+2014 via `[string][char]0x2014`, so `verify.ps1` itself stays ASCII-only.

### Chief shell access

The owner explicitly chose full shell access with no permission prompts. Installed `agents\chief.md` now has `edit: *` → `deny` and `shell: *` → `allow`; the previous narrow git allowlist and shell deny are gone. Installed with:

```powershell
powershell -ExecutionPolicy Bypass -File .\scripts\install.ps1 -SkipExternalSkills
```

Backup taken before install: `C:\Users\bayus\.config\opencode-backups\pre-chief-20261215-135546`. The installer's offline verify returned:

```text
OFFLINE_PASS=87
OFFLINE_FAIL=0
exit 0
```

The full check (offline 87, runtime 13) passed:

```text
PASS_COUNT=100
FAIL_COUNT=0
EXITCODE=0
```

The `Chief response protocol` group remains at 21 assertions. The new `Chief shell access` group has 5: shell on resource `*` with effect `allow`; exactly one shell rule; no shell rule with effect `deny` or `ask`; edit on `*` denied; exactly one edit rule. This run predates the `Subagent recovery`, `Chief voice`, and anti-slop groups; the current full run is 150 PASS / 0 FAIL.

Behavioral check:

```powershell
opencode.cmd run --agent chief --archived "Use your shell tool to run exactly: git status --short. Paste the raw output. Do not delegate."
```

Exit 0. The reply showed the tool echo and the raw output with five modified files, including ` M agents/chief.md`; there was no permission prompt, denial, or delegation. A direct `git status --short` run matched exactly. Note: bare `opencode` resolved to the npm `.ps1` shim and was blocked by PowerShell ExecutionPolicy; automation must use `opencode.cmd`.

Negative tests on fresh temp copies with `-SkipRuntime`, deleted afterwards:

```text
A: agents\chief.md, shell allow changed to deny
   -> 2 FAIL: shell allow assertion + no deny/ask assertion
   -> exit 1

B: agents\chief.md, edit deny rule removed
   -> 2 FAIL: edit denied + exactly-one-edit
   -> exit 1
```

The grant is a deliberate trade-off. Permission rules are ordered and the last match wins, and agent rules come after global rules, so the Chief's `shell: *` allow overrides the global `ask` rules for `git push`, `git reset --hard`, `git clean`, `rm -rf`, and recursive `Remove-Item`; those asks do not protect Chief shell commands. `edit: deny` blocks only the edit/write/patch tools, and shell can still write files. The prompt forbids shell writes to repository source files and requires explicit user approval before commit, push, deploy, deletion, credential rotation, or infrastructure changes, but that is behavioral, not enforced.

SHA256 parity: repository and installed copies match for chief, skill, and command. Repo state at verification: five modified files (`README.md`, `agents/chief.md`, `docs/architecture.md`, `scripts/verify.ps1`, `skills/as-chief/SKILL.md`), no untracked files; this validation edit makes it six.

### Subagent recovery

Contract: a `<background-result kind="subagent">` with `state="failed"` or `state="error"`, or a transient error (rate limit or quota, network, timeout, provider 5xx, interrupted run) is treated as interrupted, not terminal. The Chief sends the exact prompt `continue` to the same `sessionID` once, inspects the result, and continues if it completes. If it fails again, it stops and reports options; it does not spawn a replacement or do the work itself. A new delegation is allowed only if the session is truly unusable, stated explicitly.

Installed with:

```powershell
powershell -ExecutionPolicy Bypass -File .\scripts\install.ps1 -SkipExternalSkills
```

Backup taken before install: `C:\Users\bayus\.config\opencode-backups\pre-chief-20261215-144114`. The installer's offline verify returned:

```text
OFFLINE_PASS=95
OFFLINE_FAIL=0
exit 0
```

The full check (offline 95, runtime 13) passed:

```text
PASS_COUNT=108
FAIL_COUNT=0
EXITCODE=0
```

The `Subagent recovery` group has 8 assertions, 4 per file (`agents\chief.md` and `skills\as-chief\SKILL.md`): the exact `continue`/`sessionID` phrase; the one-automatic-continue cap; no replacement subagent and no self-work; and recognition of both `state="failed"` and `state="error"`. The protocol group remains at 21 and the shell group at 5. The recovery group adds 8 assertions to the previous 100, for 108 at that point; the `Chief voice` group adds 8 more, for 116 there; the intake-readability correction adds 6 more, for 122 there; the external-skill loop's 7 new existence checks and the 21-assertion anti-slop group bring the current total to 150.

Negative test: removing `state="error"` from a temp `agents\chief.md` produced exactly one failure:

```text
FAIL agents\chief.md treats both state=failed and state=error results as interrupted
exit 1
```

`state="failed"` remained present in the temp copy, and the temp copy was deleted afterwards.

Live incident: in this engagement the `testing` subagent ended with `state="error"` and the message "Free usage limit reached. Connect a provider or subscribe to OpenCode Go to keep going, or switch models." The main session sent the prompt `continue` to the same `sessionID` as the original testing run, and the resumed run returned `state="completed"` with the full report. This proves the tool-level resume path works for a quota error and matches the intended workflow; it does not prove that an installed Chief will autonomously follow the prompt in every case.

SHA256 parity: repository and installed copies match for agent, skill, and command. Repo state at verification: five modified files (`README.md`, `agents/chief.md`, `docs/architecture.md`, `scripts/verify.ps1`, `skills/as-chief/SKILL.md`), no untracked files; this validation edit makes it six.

### Chief voice

Contract: both installed files contain the same 14-bullet voice section. The opening blockquote and three intake sections stay first and keep their structure as protocol, but their text also follows the line rules: one short idea per line, with an item broken onto an indented line instead of one bullet running long. The rules cover outcome first, one idea per line, paragraphs of at most three sentences, heading/list/step/code formatting, a five-item visible-list cap, one next action with no recap or closer, tangent suppression, brief state restatement, concrete wins, matter-of-fact errors, no invented estimates, safety and clarity overriding brevity, every sentence adding information, and mirroring the user's language.

Intake-readability correction: the earlier contract treated the blockquote and intake sections as exempt protocol, and the sections rendered as long single lines. The prompts now keep the protocol's position and structure but apply the line rules to its text, and the proportional-detail paragraph ends "Keep each section to a few short lines; a single long line is not proportional detail." Remaining "one line each" phrasings became "short separate lines" and "one short block each"; `Select-String` finds no "one line each" in either file. README items 3 and 5 and architecture items 3 and 5 now state that the protocol is not exempt.

Installed with (voice round, before the anti-slop skills):

```powershell
powershell -ExecutionPolicy Bypass -File .\scripts\install.ps1 -SkipExternalSkills
```

Backup taken before install: `C:\Users\bayus\.config\opencode-backups\pre-chief-20261215-151737`. The installer's offline verify returned:

```text
OFFLINE_PASS=109
OFFLINE_FAIL=0
exit 0
VOICE_PASS=14
```

The full check (offline 109, runtime 13) passed:

```text
PASS_COUNT=122
FAIL_COUNT=0
EXITCODE=0
```

The `Chief voice` group has 14 assertions, 7 per file: the section heading (`## Voice and formatting` in the agent, `## Voice and readability` in the skill); the three anchored bullets "One idea per line", "Cap visible lists at 5 items", and "Safety and clarity override brevity"; and the intake correction's three checks — the file contains "their text also follows these line rules", contains "a single long line is not proportional detail", and does not contain "one line each". The protocol group remains at 21, the shell group at 5, and the recovery group at 8.

Negative tests, each on a fresh temp copy with `-SkipRuntime` and deleted afterwards:

1. Rewording the line-rules anchor in a temp `agents\chief.md` produced exactly one failure:

```text
FAIL agents\chief.md keeps the protocol text under the line rules
exit 1
```

2. Injecting `One line each` (capital O) once into a temp `skills\as-chief\SKILL.md` produced exactly one failure:

```text
FAIL skills\as-chief\SKILL.md no longer says 'one line each' for the intake sections
exit 1
```

The old case-sensitive check would have passed; the hardened regex caught it.

All other groups still passed in both runs.

Final tightening round: three prompt shapes were fixed in both files — the voice intro now reads "These rules govern the response body, and the line rules also govern the protocol text."; the three intake skeleton placeholders read `<one or two short lines>` (one of them `<one or two short lines, from what you inspected>`); and the trivial-request example puts each intake section on its own line instead of one prose paragraph. README and architecture item 5 now carry "(completeness-required evidence exempt)" after "at most five visible list items". The absence assertion hardened from a case-sensitive `.Contains('one line each')` to `-not ($voiceRaw -match '(?i)one line (each|per)')`, with the same message and assertion count; it matches `One line each`, `one line per section`, and `one line per`, does not match `one line of` or `one short block each`, and neither current prompt file matches it. The assertion count and total are unchanged.

SHA256 parity: repository and installed copies match (all `match=True`) — agent `A75218E1C9A5BF11`, skill `D8718A7687E0BF62`, command `317243E8C2C9C111`. Repo state at verification, including this validation edit: six modified files (`README.md`, `agents/chief.md`, `docs/architecture.md`, `docs/validation.md`, `scripts/verify.ps1`, `skills/as-chief/SKILL.md`), no untracked files.

### Anti-slop gate

Contract: the Chief must load `antislop`, plus the matching `antislop-*` specialty, before writing, reviewing, or accepting UI, web pages, user-facing copy, or code-comment work. Every such delegation brief must require the specialist to load the same skill and return the Delivery Gate PASS/FAIL with findings; a review without the gate result is sent back. Backend, data, infrastructure, and test-only work is excluded.

`external/manifest.json` gained a third repository, `anti-slop` (`miqdadbadjuber/anti-slop`, commit `823aa67efe896817bc6699769dd778f0dea04059`, MIT) with 7 skills; the external total goes from 13 to 20. `external/licenses/anti-slop-LICENSE.txt` is the upstream MIT text (1083 bytes, no BOM).

Installed with external skills enabled:

```powershell
powershell -ExecutionPolicy Bypass -File .\scripts\install.ps1
```

Backup taken before install: `C:\Users\bayus\.config\opencode-backups\pre-chief-20261215-153451`. All three repositories downloaded, and the installer printed an `Installed skill:` line for each of the 7 anti-slop ids under `C:\Users\bayus\.config\opencode\skills\external`.

The install-time offline count printed `OFFLINE_PASS=138` because a temporary count pin was still present. That pin was removed afterwards (it made the manifest negative test fail twice instead of once), so the final script yields 137 offline. The full check passed:

```text
PASS_COUNT=150
FAIL_COUNT=0
EXITCODE=0
```

Arithmetic: 122 previous + 7 new per-skill existence checks (the manifest-driven loop now covers 20 skills instead of 13) + 21 anti-slop assertions = 150; offline 137.

The `Anti-slop` group has 21 assertions: the manifest parses; it has 3 repositories with last repo id `anti-slop`; the pinned commit and MIT license; exactly the 7 expected skill ids; the license file exists and starts with `MIT License`; three assertions each on the installed agent and skill (`## Anti-slop gate` heading, ``Load `antislop` with the skill tool``, `Delivery Gate result`); and 7 installed-skill existence checks. There was no hardcoded `13` to update: the external-skill expectation is manifest-driven and now reports `Expected external skills: 20`.

Negative test A: removing the `## Anti-slop gate` heading from a temp `agents\chief.md` produced one failure, exit 1; the temp file was deleted:

```text
FAIL agents\chief.md contains the 'Anti-slop gate' section
```

Negative test B: removing `antislop-pixel` from the anti-slop array in a temp repo copy (the manifest is read from the repo root, not the config dir) produced one failure, exit 1; the real manifest was untouched and the temp copy deleted:

```text
FAIL anti-slop lists exactly the 7 expected skill ids (found: antislop, antislop-ui, antislop-copywriting, antislop-human, antislop-layoutmobile, antislop-code)
```

Installed tree: `superpowers` 8 skills, `anthropic-skills` 5 skills, `anti-slop` 7 skills; all seven anti-slop `SKILL.md` files are present.

Discovery: after install, the seven skills (`antislop`, `antislop-code`, `antislop-copywriting`, `antislop-human`, `antislop-layoutmobile`, `antislop-pixel`, `antislop-ui`) appear in the running session's available-skill list with the upstream descriptions, e.g. `antislop`: "Anti Slop: Rules for AI Coding Agents. Use when a task generates, edits, or reviews UI, web pages, user-facing copy, or code comments. Not for backend, data, infrastructure, or test-only work." They are advertised, not merely on disk.

SHA256 parity: repository and installed copies match (all `match=True`) — agent `4420161F637CE752`, skill `3CCD1287B47D6783`, command `317243E8C2C9C111`. Repo state, including this validation edit: eight modified files (`README.md`, `agents/chief.md`, `docs/architecture.md`, `docs/validation.md`, `external/README.md`, `external/manifest.json`, `scripts/verify.ps1`, `skills/as-chief/SKILL.md`), plus untracked `external/licenses/anti-slop-LICENSE.txt`.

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
- **Protocol adherence:** the model's application of the blockquote and intake sections in live responses was not exercised. Only the installed artifacts and the command/skill text were verified structurally.
- **Protocol drift checks:** ordering is now enforced inside the fenced response skeleton and the command text; prose outside the skeleton, section ordering elsewhere, and semantic equivalence are not asserted.
- **Shell adherence:** the allow rule grants shell use, not correct use. Only one benign read-only `git status --short` was exercised; non-zero exits, working-directory behavior, and long-running commands were not.
- **Shell prompt rules:** the no-bypass and approval rules for shell writes, commits, pushes, deploys, deletions, credentials, and infrastructure are behavioral and unenforceable.
- **Destructive-command asks:** the Chief's `shell: *` allow overrides the global `ask` rules, so those asks do not protect Chief shell commands. This is an accepted owner risk, not a safety guarantee.
- **Injection and exfiltration:** the Chief reads repository content and web output, so an untrusted file or page could prompt-inject it into destructive or exfiltrating shell commands. The prompt rules are the only barrier; the previous `shell` deny and narrow git allowlist blunted this class of attack.
- **Autonomous recovery adherence:** the recovery contract was verified by text anchors, and the resume path was observed once at the tool level; an installed Chief following the prompt autonomously was not exercised.
- **Second-failure stop:** the stop after another failure is asserted by anchors only; no second failure was forced during validation.
- **Recovery anchor fragility:** the one-retry cap is matched by an exact phrase, so rewording it breaks the check.
- **Live incident scope:** the observed resume covered a quota error only, not network, timeout, provider 5xx, or interrupted-run variants.
- **Voice checks are lexical:** the 14 assertions prove the section heading and anchor phrases exist and that "one line each" is absent; they do not measure rendered line length, layout, wrapping of the intake sections, density, list capping, or safety-over-brevity behavior in responses. No readability improvement was measured.
- **Voice absence check is shallow:** the "one line each" check passes on a file that merely dropped the phrase, without confirming the replacement wording is correct.
- **Voice is prompt-level:** the style rules have no runtime enforcement; nothing verifies that a response follows them.
- **Voice negative-test scope:** the two negative tests cover one line-rules anchor and the absence check, not every voice assertion.
- **Voice absence regex coverage:** the regex matches `one line each`, `one line per section`, and `one line per`, but not equivalents such as "one sentence per section" or "single line each".
- **Voice placeholder wording not asserted:** no check verifies the `<one or two short lines>` placeholders or the per-line trivial-request example.
- **Docs text outside `verify.ps1`:** the checks read `agents\chief.md` and `skills\as-chief\SKILL.md`, not `README.md` or `docs\architecture.md`, so the docs qualifier is not machine-verified.
- **Voice bullet count not asserted:** the group does not check that the section has 14 bullets.
- **Anti-slop gate is prompt-level:** nothing runtime-enforces the load-or-return-gate rule; no live turn was observed obeying it.
- **Pinned commit is a string check:** the assert compares the manifest string, not that the downloaded tarball came from that commit.
- **Upstream skill content not asserted:** the checks confirm the seven anti-slop skills exist and are advertised, not what they contain or whether they improve output.
- **Total and split not pinned:** no single assertion pins the 20 total or the 8/5/7 tree split; only anti-slop's own 7 ids are pinned.
- **Gate text presence only:** the agent and skill checks confirm the gate phrases exist, not their placement or uniqueness.
- **DCP:** loaded and configured, but a long-session pruning stress test was not performed.
- **Statusline plugin:** evaluated and removed. It is TUI-only and could not be validated non-interactively; keeping it would add risk without being required.
- **Paid models:** unavailable until credit is added; the router is free-only.
- **Single memory owner:** on Windows, only one OpenCode session should use the memory database at a time.
- **Plugin cache patch:** machine-local and not portable; see the compatibility section.
- **Runtime checks:** agent discovery, the model probe, MCP connections, and plugin listing depend on this machine's OpenCode install, network, and quota; they are not hermetic.

## Reproduce

```powershell
cd C:\Users\bayus\Projects\opencode-chief
.\scripts\verify.cmd
opencode.cmd debug agents
opencode.cmd mcp list
opencode.cmd plugin list
```

Expected: all verification checks pass, 8 custom agents are listed, Context7 and Playwright are connected, and both plugins are present.
