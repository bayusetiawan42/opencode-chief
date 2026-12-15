# Install OpenCode Chief

This guide is written for OpenCode, or another coding agent, to execute on the user's machine. Read it completely, inspect the environment, back up the existing configuration, install, verify, and report what happened. Do not just summarize these steps.

## What gets installed

OpenCode Chief is a global OpenCode V2 setup:

- 8 agents: Chief, Planner, Coding, Debugger, Reviewer, Testing, Research, Documentation.
- Global `/as-chief` command and `as-chief` orchestration skill.
- Context7 and Playwright MCP servers.
- `opencode-dcp` for context pruning.
- `opencode-mem` for local persistent memory.
- 13 pinned external skills with licenses and attribution.

The default agent remains **Build**. The Chief is opt-in through `/as-chief`.

## Supported environment

- **OpenCode 2.5 or newer.**
- **Windows 10/11** with PowerShell 5.1 or newer is the tested path.
- Node.js 20+ and `npx` for the Playwright MCP server.
- Git and network access to GitHub, Hugging Face, and npm.
- macOS/Linux: the bundled installer is Windows-first. Use the manual fallback below and adapt paths; it has not been validated on those platforms.

## Safety rules

- Back up `~/.config/opencode` before changing anything. The installer does this automatically.
- Preserve existing models, providers, MCP servers, plugins, permissions, and credentials.
- Never print, copy, or commit `service.json`, auth files, API keys, tokens, or database files.
- Do not delete `~/.local/share/opencode/opencode.db` or any user session database.
- Do not run destructive git or filesystem commands.
- If a step fails, stop and report the exact error. Do not claim success without verification.

## Agent procedure

### 1. Inspect the machine

Run equivalent checks for the current shell:

```powershell
opencode.cmd --version
node.exe --version
git --version
Test-Path "$HOME\.config\opencode"
Test-Path "$HOME\.config\opencode\service.json"
```

If OpenCode is missing, stop and tell the user to install OpenCode first. If `service.json` exists, note it but never display its contents.

### 2. Get the repository

Choose a working directory. The recommended location is `~/Projects/opencode-chief`.

```powershell
$repo = Join-Path $HOME "Projects\opencode-chief"
if (Test-Path -LiteralPath $repo) {
    git -C $repo pull --ff-only
} else {
    New-Item -ItemType Directory -Force -Path (Split-Path $repo -Parent) | Out-Null
    git clone https://github.com/bayusetiawan42/opencode-chief.git $repo
}
```

If the directory exists but is not a clone of this repository, stop and ask the user where to install it. Do not overwrite an unrelated directory.

### 3. Run the installer

Windows:

```powershell
$repo = Join-Path $HOME "Projects\opencode-chief"
Set-Location $repo
.\scripts\install.cmd
```

The `.cmd` wrapper bypasses PowerShell execution-policy issues. Do not invoke `opencode` through a `.ps1` shim.

Useful options:

```powershell
.\scripts\install.cmd -SkipExternalSkills   # skip the 13 pinned skills
.\scripts\install.cmd -SkipVerify           # skip the offline verification step
.\scripts\install.cmd -Force                # replace existing dcp/mem configs
```

The installer:

1. Backs up the global config to `~/.config/opencode-backups/pre-chief-<timestamp>`.
2. Installs the 8 agents, `/as-chief` command, and `as-chief` skill.
3. Merges `config/opencode.json` into the existing `opencode.json`, preserving existing models/providers/MCP servers.
4. Writes the DCP and memory configs, preserving existing versions unless `-Force` is used.
5. Installs the pinned external skills with attribution.
6. Runs offline verification.

### 4. Restart OpenCode

Restart the OpenCode desktop app or service so the new agents, MCP servers, and plugins load.

For a CLI-only setup, this may work but can interrupt the current shell:

```powershell
opencode.cmd service restart
```

### 5. Verify

```powershell
$repo = Join-Path $HOME "Projects\opencode-chief"
Set-Location $repo
.\scripts\verify.cmd
opencode.cmd debug agents
opencode.cmd mcp list
opencode.cmd plugin list
```

Expected result:

- `verify.cmd` reports all checks passed.
- 8 custom agents are discovered.
- 13 external skills are present.
- Context7 and Playwright report `connected`.
- `opencode-dcp` and `opencode-mem` appear in the plugin list.
- The free model probe returns `PROBE_OK`.

Then test the actual workflow in a new session:

```text
/as-chief Reply with a one-sentence confirmation that the Chief is active. Do not edit files.
```

The Chief should load the `as-chief` skill and respond without editing anything.

If OpenCode exposes the memory tool, use the tool (not a shell command) for a small round trip: list, add an installation verification marker, search for it, then forget it by ID. Do not leave test memories behind.

### 6. Report

Report:

- Backup path.
- Installed repository path.
- Verification output summary.
- Whether Context7 and Playwright connected.
- Whether memory initialized and the CRUD test passed.
- Any skipped steps or limitations.
- The exact next command the user should run, usually `/as-chief`.

## Manual fallback

Use this only if the installer cannot run, or on a non-Windows machine.

1. Copy `agents/*.md` to `~/.config/opencode/agents/`.
2. Copy `commands/as-chief.md` to `~/.config/opencode/commands/`.
3. Copy `skills/as-chief/` to `~/.config/opencode/skills/as-chief/`.
4. Merge `config/opencode.json` into the existing `~/.config/opencode/opencode.json`. Do not replace existing models, providers, MCP servers, permissions, or credentials.
5. Copy `config/dcp.jsonc` and `config/opencode-mem.jsonc` to `~/.config/opencode/`.
6. Install the pinned skills by adapting `scripts/install-external-skills.ps1`, or copy the exact repositories/commits from `external/manifest.json`.
7. Restart OpenCode and run the verification commands above.

Never overwrite an existing config without making a backup first.

## Troubleshooting

### PowerShell blocks the scripts

Use the `.cmd` wrappers:

```powershell
.\scripts\install.cmd
.\scripts\verify.cmd
```

### Playwright cannot launch a browser

```powershell
npx.cmd -y playwright install chromium
```

Then retry `opencode.cmd mcp list` and a simple browser navigation.

### Context7 reports a monthly quota error

Context7 is connected, but the anonymous quota is exhausted. Add a free API key at `context7.com/dashboard` or wait for the quota reset. This is not an installation failure.

### Memory fails to initialize on Windows

Local embeddings use ONNX. Some Windows systems have a conflicting system `onnxruntime.dll` or a missing Visual C++ runtime. The tested workaround is documented in:

```text
https://github.com/bayusetiawan42/opencode-chief/blob/master/docs/validation.md#windows-memory-compatibility
```

Do not delete or modify `C:\Windows\System32\onnxruntime.dll`. If local embeddings cannot be made to work, configure an OpenAI-compatible embeddings endpoint in `opencode-mem.jsonc` instead.

### A paid model returns HTTP 402

The default router is free-only. Do not select a paid model unless the user has added credit. The installation is successful with the free models.

### `/as-chief` is not found

Restart OpenCode, then confirm the global command exists:

```powershell
Test-Path "$HOME\.config\opencode\commands\as-chief.md"
opencode.cmd debug agents
```

## Success criteria

Installation is complete only when:

- The global config backup exists.
- All 8 agents and the `/as-chief` command are discovered.
- The `as-chief` skill and 13 external skills are present.
- Context7 and Playwright are connected.
- `opencode-dcp` and `opencode-mem` are loaded.
- The free model probe passes.
- A new session can invoke `/as-chief` without file edits by the Chief.
