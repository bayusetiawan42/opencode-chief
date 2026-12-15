[CmdletBinding()]
param(
    [string]$ConfigDir = (Join-Path $HOME ".config\opencode"),
    [switch]$SkipRuntime
)

$ErrorActionPreference = "Stop"
$RepoRoot = Split-Path -Parent $PSScriptRoot
$script:Failures = New-Object System.Collections.ArrayList

function Write-Pass {
    param([string]$Message)
    Write-Host "PASS  $Message" -ForegroundColor Green
}

function Write-Fail {
    param([string]$Message)
    Write-Host "FAIL  $Message" -ForegroundColor Red
    [void]$script:Failures.Add($Message)
}

function Test-Check {
    param([bool]$Condition, [string]$Message)
    if ($Condition) { Write-Pass $Message } else { Write-Fail $Message }
}

function Get-OpencodeCommand {
    $command = Get-Command opencode.cmd -ErrorAction SilentlyContinue
    if ($null -eq $command) {
        $command = Get-Command opencode -ErrorAction SilentlyContinue
    }
    return $command
}

Write-Host ""
Write-Host "Chief OpenCode verification" -ForegroundColor Yellow
Write-Host "Config: $ConfigDir"
Write-Host ""

Write-Host "Files and configuration" -ForegroundColor Cyan

$expectedAgents = @("chief", "planner", "coding", "debugger", "reviewer", "testing", "research", "documentation")
foreach ($agent in $expectedAgents) {
    $path = Join-Path $ConfigDir "agents\$agent.md"
    Test-Check (Test-Path -LiteralPath $path) "agent $agent.md exists"
    if (Test-Path -LiteralPath $path) {
        $raw = Get-Content -Raw -LiteralPath $path
        Test-Check ($raw -match "(?m)^description:\s*\S") "agent $agent has a description"
        Test-Check ($raw -match "(?m)^mode:\s*(primary|subagent|all)\s*$") "agent $agent has a valid mode"
        Test-Check ($raw -match "(?m)^model:\s*`"?opencode/") "agent $agent has a model"
    }
}

Test-Check (Test-Path -LiteralPath (Join-Path $ConfigDir "commands\as-chief.md")) "command as-chief.md exists"
Test-Check (Test-Path -LiteralPath (Join-Path $ConfigDir "skills\as-chief\SKILL.md")) "skill as-chief exists"

$configPath = Join-Path $ConfigDir "opencode.json"
if (Test-Path -LiteralPath $configPath) {
    try {
        $config = Get-Content -Raw -LiteralPath $configPath | ConvertFrom-Json
        Write-Pass "opencode.json parses"
        Test-Check ($config.default_agent -eq "build") "default_agent is build"
        Test-Check ($config.model -eq "opencode/deepseek-v4.1-flash-free") "default model is the free DeepSeek Flash"
        Test-Check (($config.plugins -join "`n") -match "opencode-dcp") "DCP plugin is configured"
        Test-Check (($config.plugins -join "`n") -match "opencode-mem") "opencode-mem plugin is configured"
        $serverNames = @($config.mcp.servers.PSObject.Properties.Name)
        Test-Check ($serverNames -contains "context7") "Context7 MCP server is configured"
        Test-Check ($serverNames -contains "playwright") "Playwright MCP server is configured"
        Test-Check (($config.mcp.servers.context7.url -eq "https://mcp.context7.com/mcp")) "Context7 URL is correct"
        Test-Check (($config.mcp.servers.playwright.command -join " ") -match "@playwright/mcp") "Playwright MCP package is pinned"
        $permissions = $config.permissions | ForEach-Object { "$($_.action) $($_.resource) $($_.effect)" }
        Test-Check (($permissions -join "`n") -match "git push \* ask") "git push requires approval"
    }
    catch {
        Write-Fail "opencode.json failed to parse: $($_.Exception.Message)"
    }
}
else {
    Write-Fail "opencode.json is missing"
}

$cliPath = Join-Path $ConfigDir "cli.json"
if (Test-Path -LiteralPath $cliPath) {
    try {
        $cli = Get-Content -Raw -LiteralPath $cliPath | ConvertFrom-Json
        Write-Pass "cli.json parses"
        Test-Check ($cli.'$schema' -match "opencode.ai/v2/cli.json") "cli.json schema is set"
    }
    catch {
        Write-Fail "cli.json failed to parse: $($_.Exception.Message)"
    }
}
else {
    Write-Fail "cli.json is missing"
}

Test-Check (Test-Path -LiteralPath (Join-Path $ConfigDir "dcp.jsonc")) "dcp.jsonc exists"
Test-Check (Test-Path -LiteralPath (Join-Path $ConfigDir "opencode-mem.jsonc")) "opencode-mem.jsonc exists"

$manifestPath = Join-Path $RepoRoot "external\manifest.json"
if (Test-Path -LiteralPath $manifestPath) {
    $manifest = Get-Content -Raw -LiteralPath $manifestPath | ConvertFrom-Json
    $expectedSkills = @()
    foreach ($repository in $manifest.repositories) {
        foreach ($skill in $repository.skills) {
            $expectedSkills += $skill.id
            $installedPath = Join-Path $ConfigDir ("skills\external\" + $repository.id + "\" + $skill.id + "\SKILL.md")
            Test-Check (Test-Path -LiteralPath $installedPath) "external skill $($skill.id) exists"
        }
    }
    Write-Host "Expected external skills: $($expectedSkills.Count)"
}
else {
    Write-Fail "external manifest is missing"
}

if ($SkipRuntime) {
    Write-Host ""
    Write-Host "Runtime checks skipped (-SkipRuntime)." -ForegroundColor Yellow
}
else {
    Write-Host ""
    Write-Host "Runtime checks" -ForegroundColor Cyan

    $opencode = Get-OpencodeCommand
    if ($null -eq $opencode) {
        Write-Fail "OpenCode CLI not found"
    }
    else {
        $agentOutput = (& $opencode debug agents 2>&1 | Out-String)
        foreach ($agent in $expectedAgents) {
            $agentPattern = '(?m)^\s*"id"\s*:\s*"' + [regex]::Escape($agent) + '"'
            Test-Check ($agentOutput -match $agentPattern) "OpenCode discovers agent $agent"
        }

        Write-Host "Probing the default free model..."
        $probe = (& $opencode run --agent general --model opencode/deepseek-v4.1-flash-free --format json --archived "Reply with exactly: PROBE_OK. Do not use tools." 2>&1 | Out-String)
        Test-Check ($probe -match "PROBE_OK") "free model probe returned PROBE_OK"

        $mcpOutput = (& $opencode mcp list 2>&1 | Out-String)
        Test-Check ($mcpOutput -match "(?i)context7" -and $mcpOutput -match "(?i)connected") "Context7 reports connected"
        Test-Check ($mcpOutput -match "(?i)playwright" -and $mcpOutput -match "(?i)connected") "Playwright reports connected"

        $pluginOutput = (& $opencode plugin list 2>&1 | Out-String)
        Test-Check ($pluginOutput -match "opencode-dcp") "plugin list shows opencode-dcp"
        Test-Check ($pluginOutput -match "opencode-mem") "plugin list shows opencode-mem"
    }
}

Write-Host ""
if ($script:Failures.Count -eq 0) {
    Write-Host "Verification passed." -ForegroundColor Green
    exit 0
}
else {
    Write-Host "Verification failed with $($script:Failures.Count) issue(s)." -ForegroundColor Red
    $script:Failures | ForEach-Object { Write-Host " - $_" -ForegroundColor Red }
    exit 1
}
