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

# Checks that the fenced response skeleton orders its anchors as
# label < inspection marker < first intake bullet. The skeleton is the
# normative shape, so the comparison is scoped to the fence containing the
# marker; the prose intake list earlier in the file legitimately precedes it.
function Test-SkeletonOrder {
    param([string]$Raw, [string]$Label, [string]$Marker, [string]$Bullet)
    $absoluteMarker = $Raw.IndexOf($Marker)
    if ($absoluteMarker -lt 0) { return $false }
    $fenceStart = $Raw.LastIndexOf('```', $absoluteMarker)
    $fenceEnd = $Raw.IndexOf('```', $absoluteMarker)
    if ($fenceStart -lt 0 -or $fenceEnd -lt 0 -or $fenceEnd -le $fenceStart) { return $false }
    $skeleton = $Raw.Substring($fenceStart, $fenceEnd - $fenceStart)
    $labelIndex = $skeleton.IndexOf($Label)
    $markerIndex = $skeleton.IndexOf($Marker)
    $bulletIndex = $skeleton.IndexOf($Bullet)
    if ($labelIndex -lt 0 -or $markerIndex -lt 0 -or $bulletIndex -lt 0) { return $false }
    return ($labelIndex -lt $markerIndex -and $markerIndex -lt $bulletIndex)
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

Write-Host ""
Write-Host "Chief response protocol" -ForegroundColor Cyan

# The protocol files are UTF-8 without a BOM. Windows PowerShell 5.1 decodes
# Get-Content -Raw as ANSI by default, which mangles the U+2014 em dash into
# mojibake, so read them explicitly as UTF-8. The em dash itself is built from
# its codepoint to keep this script ASCII-only and safe under 5.1 and 7.x.
$emDash = [string][char]0x2014
$clarificationLabels = @(
    "I clarified your request as",
    "Saya klarifikasi permintaan Anda sebagai"
)
$intakeBullets = @(
    ("- **Context and conflicts** " + $emDash),
    ("- **Risks** " + $emDash),
    ("- **Alternatives** " + $emDash)
)
$inspectionMarker = "<inspect the workspace now"
$skeletonIntakeBullet = "**Context and conflicts** " + $emDash
$englishLabel = $clarificationLabels[0]

$chiefAgentPath = Join-Path $ConfigDir "agents\chief.md"
if (Test-Path -LiteralPath $chiefAgentPath) {
    $chiefAgentRaw = Get-Content -Raw -LiteralPath $chiefAgentPath -Encoding UTF8
    foreach ($label in $clarificationLabels) {
        Test-Check ($chiefAgentRaw.Contains($label)) "agents\chief.md contains clarification label '$label'"
    }
    foreach ($bullet in $intakeBullets) {
        Test-Check ($chiefAgentRaw.Contains($bullet)) "agents\chief.md contains intake bullet '$bullet'"
    }
    Test-Check ($chiefAgentRaw.Contains("## Response protocol")) "agents\chief.md contains the '## Response protocol' heading"
    Test-Check (Test-SkeletonOrder -Raw $chiefAgentRaw -Label $englishLabel -Marker $inspectionMarker -Bullet $skeletonIntakeBullet) "agents\chief.md orders label < '<inspect the workspace now' < intake bullet in the response skeleton"
}
else {
    Write-Fail "agents\chief.md is missing; cannot verify the response protocol"
}

$chiefSkillPath = Join-Path $ConfigDir "skills\as-chief\SKILL.md"
if (Test-Path -LiteralPath $chiefSkillPath) {
    $chiefSkillRaw = Get-Content -Raw -LiteralPath $chiefSkillPath -Encoding UTF8
    foreach ($label in $clarificationLabels) {
        Test-Check ($chiefSkillRaw.Contains($label)) "skills\as-chief\SKILL.md contains clarification label '$label'"
    }
    foreach ($bullet in $intakeBullets) {
        Test-Check ($chiefSkillRaw.Contains($bullet)) "skills\as-chief\SKILL.md contains intake bullet '$bullet'"
    }
    Test-Check ($chiefSkillRaw.Contains("## Phase 1 " + $emDash + " Clarify intent, then establish ground truth")) "skills\as-chief\SKILL.md contains the '## Phase 1' intake heading"
    Test-Check (Test-SkeletonOrder -Raw $chiefSkillRaw -Label $englishLabel -Marker $inspectionMarker -Bullet $skeletonIntakeBullet) "skills\as-chief\SKILL.md orders label < '<inspect the workspace now' < intake bullet in the response skeleton"
}
else {
    Write-Fail "skills\as-chief\SKILL.md is missing; cannot verify the response protocol"
}

$chiefCommandPath = Join-Path $ConfigDir "commands\as-chief.md"
if (Test-Path -LiteralPath $chiefCommandPath) {
    $chiefCommandRaw = Get-Content -Raw -LiteralPath $chiefCommandPath -Encoding UTF8
    foreach ($label in $clarificationLabels) {
        Test-Check ($chiefCommandRaw.Contains($label)) "commands\as-chief.md contains clarification label '$label'"
    }
    foreach ($section in @("Context and conflicts", "Risks", "Alternatives")) {
        Test-Check ($chiefCommandRaw.Contains($section)) "commands\as-chief.md names intake section '$section'"
    }
    Test-Check ($chiefCommandRaw.Contains("Inspect the workspace")) "commands\as-chief.md contains the inspection step"
    $commandBlockquoteIndex = $chiefCommandRaw.IndexOf("clarification blockquote")
    $commandInspectIndex = $chiefCommandRaw.IndexOf("Inspect the workspace")
    $commandIntakeIndex = $chiefCommandRaw.IndexOf("three intake sections")
    Test-Check ($commandBlockquoteIndex -ge 0 -and $commandInspectIndex -gt $commandBlockquoteIndex -and $commandIntakeIndex -gt $commandInspectIndex) "commands\as-chief.md orders blockquote < inspection < three intake sections"
}
else {
    Write-Fail "commands\as-chief.md is missing; cannot verify the clarification blockquote instruction"
}

Write-Host ""
Write-Host "Chief shell access" -ForegroundColor Cyan

$shellAgentPath = Join-Path $ConfigDir "agents\chief.md"
if (Test-Path -LiteralPath $shellAgentPath) {
    $shellAgentRaw = Get-Content -Raw -LiteralPath $shellAgentPath -Encoding UTF8

    # The shell grant must be the YAML list triple in order: action, resource, effect.
    $shellAllowPattern = '(?m)^\s*- action: shell\s*\r?\n\s*resource:\s*"\*"\s*\r?\n\s*effect:\s*allow\s*$'
    Test-Check ($shellAgentRaw -cmatch $shellAllowPattern) "agents\chief.md grants shell on resource '*' with effect allow"

    # Exactly one shell rule, so no narrower deny/ask shell rule can coexist with it.
    $shellRuleCount = ([regex]::Matches($shellAgentRaw, '(?m)^\s*- action: shell\s*$')).Count
    Test-Check ($shellRuleCount -eq 1) "agents\chief.md has exactly one shell rule (found $shellRuleCount)"

    # Belt and braces: no shell rule may resolve to deny or ask.
    $shellDenyOrAsk = $shellAgentRaw -match '(?m)^\s*- action: shell\s*\r?\n(?:\s*resource:[^\r\n]*\r?\n)?\s*effect:\s*(deny|ask)\s*$'
    Test-Check (-not $shellDenyOrAsk) "agents\chief.md has no shell rule with effect deny or ask"

    # Edit stays denied, and it is the only edit rule.
    $editDenyPattern = '(?m)^\s*- action: edit\s*\r?\n\s*resource:\s*"\*"\s*\r?\n\s*effect:\s*deny\s*$'
    Test-Check ($shellAgentRaw -cmatch $editDenyPattern) "agents\chief.md keeps edit on resource '*' denied"
    $editRuleCount = ([regex]::Matches($shellAgentRaw, '(?m)^\s*- action: edit\s*$')).Count
    Test-Check ($editRuleCount -eq 1) "agents\chief.md has exactly one edit rule (found $editRuleCount)"
}
else {
    Write-Fail "agents\chief.md is missing; cannot verify shell access"
}

Write-Host ""
Write-Host "Chief subagent recovery" -ForegroundColor Cyan

# Anchors are deliberately narrow: they name the exact resume prompt, the retry
# cap, and the no-replacement/no-self-work rule, while tolerating harmless
# rewording around them (case, phrasing of the prohibition).
$recoveryTargets = @("agents\chief.md", "skills\as-chief\SKILL.md")
foreach ($recoveryRelative in $recoveryTargets) {
    $recoveryPath = Join-Path $ConfigDir $recoveryRelative
    if (-not (Test-Path -LiteralPath $recoveryPath)) {
        Write-Fail "$recoveryRelative is missing; cannot verify the subagent recovery contract"
        continue
    }
    $recoveryRaw = Get-Content -Raw -LiteralPath $recoveryPath -Encoding UTF8
    Test-Check ($recoveryRaw.Contains('Send the exact prompt `continue` to the same `sessionID`')) "$recoveryRelative sends the exact prompt continue to the same sessionID"
    Test-Check ($recoveryRaw -match ([regex]::Escape('one automatic `continue` per failed report'))) "$recoveryRelative caps recovery at one automatic continue per failed report"
    Test-Check ($recoveryRaw -match '(?is)replacement subagent.{0,200}work yourself') "$recoveryRelative forbids a replacement subagent and doing the work yourself"
    Test-Check ($recoveryRaw.Contains('state="failed"') -and $recoveryRaw.Contains('state="error"')) "$recoveryRelative treats both state=failed and state=error results as interrupted"
}

Write-Host ""
Write-Host "Chief voice" -ForegroundColor Cyan

$voiceTargets = @(
    @{ File = "agents\chief.md"; Heading = "## Voice and formatting" },
    @{ File = "skills\as-chief\SKILL.md"; Heading = "## Voice and readability" }
)
$voicePhrases = @(
    "One idea per line",
    "Cap visible lists at 5 items",
    "Safety and clarity override brevity"
)

foreach ($voiceTarget in $voiceTargets) {
    $voicePath = Join-Path $ConfigDir $voiceTarget.File
    if (-not (Test-Path -LiteralPath $voicePath)) {
        Write-Fail "$($voiceTarget.File) is missing; cannot verify the voice contract"
        continue
    }
    $voiceRaw = Get-Content -Raw -LiteralPath $voicePath -Encoding UTF8
    Test-Check ($voiceRaw.Contains($voiceTarget.Heading)) "$($voiceTarget.File) has the '$($voiceTarget.Heading)' section"
    foreach ($voicePhrase in $voicePhrases) {
        Test-Check ($voiceRaw.Contains($voicePhrase)) "$($voiceTarget.File) states '$voicePhrase'"
    }
    Test-Check ($voiceRaw.Contains('their text also follows these line rules')) "$($voiceTarget.File) keeps the protocol text under the line rules"
    Test-Check ($voiceRaw.Contains('a single long line is not proportional detail')) "$($voiceTarget.File) rejects a single long line as proportional detail"
    Test-Check (-not ($voiceRaw -match '(?i)one line (each|per)')) "$($voiceTarget.File) no longer says 'one line each' for the intake sections"
}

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
        Test-Check (($permissions -join "`n") -match "git push \* ask") "opencode.json marks git push ask (global; Chief shell allow overrides for this agent)"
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

Write-Host ""
Write-Host "Anti-slop" -ForegroundColor Cyan

$antiSlopSkillIds = @("antislop", "antislop-ui", "antislop-copywriting", "antislop-human", "antislop-layoutmobile", "antislop-code", "antislop-pixel")
if (Test-Path -LiteralPath $manifestPath) {
    try {
        $antiSlopManifest = Get-Content -Raw -LiteralPath $manifestPath | ConvertFrom-Json
        Write-Pass "external\manifest.json parses for the anti-slop group"
        $antiSlopRepositories = @($antiSlopManifest.repositories)
        Test-Check ($antiSlopRepositories.Count -eq 3) "external\manifest.json lists 3 repositories (found $($antiSlopRepositories.Count))"
        if ($antiSlopRepositories.Count -gt 0) {
            $antiSlopRepository = $antiSlopRepositories[$antiSlopRepositories.Count - 1]
            Test-Check ($antiSlopRepository.id -eq "anti-slop") "last manifest repository is anti-slop (found '$($antiSlopRepository.id)')"
            Test-Check ($antiSlopRepository.commit -eq "823aa67efe896817bc6699769dd778f0dea04059") "anti-slop pins commit 823aa67efe896817bc6699769dd778f0dea04059"
            Test-Check ($antiSlopRepository.license -eq "MIT") "anti-slop license is MIT (found '$($antiSlopRepository.license)')"
            $antiSlopManifestIds = @($antiSlopRepository.skills | ForEach-Object { $_.id })
            $manifestIdList = ($antiSlopManifestIds | Sort-Object) -join ","
            $expectedIdList = ($antiSlopSkillIds | Sort-Object) -join ","
            Test-Check ($manifestIdList -eq $expectedIdList) "anti-slop lists exactly the 7 expected skill ids (found: $($antiSlopManifestIds -join ', '))"
        }
    }
    catch {
        Write-Fail "external\manifest.json failed to parse for the anti-slop group: $($_.Exception.Message)"
    }
}
else {
    Write-Fail "external\manifest.json is missing; cannot verify anti-slop"
}

$antiSlopLicensePath = Join-Path $RepoRoot "external\licenses\anti-slop-LICENSE.txt"
Test-Check (Test-Path -LiteralPath $antiSlopLicensePath) "external\licenses\anti-slop-LICENSE.txt exists"
if (Test-Path -LiteralPath $antiSlopLicensePath) {
    $antiSlopLicenseFirstLine = (Get-Content -LiteralPath $antiSlopLicensePath -TotalCount 1)
    Test-Check ($antiSlopLicenseFirstLine.StartsWith("MIT License")) "anti-slop license starts with 'MIT License' (found '$antiSlopLicenseFirstLine')"
}

foreach ($antiSlopGateTarget in @("agents\chief.md", "skills\as-chief\SKILL.md")) {
    $antiSlopGatePath = Join-Path $ConfigDir $antiSlopGateTarget
    if (-not (Test-Path -LiteralPath $antiSlopGatePath)) {
        Write-Fail "$antiSlopGateTarget is missing; cannot verify the anti-slop gate"
        continue
    }
    $antiSlopGateRaw = Get-Content -Raw -LiteralPath $antiSlopGatePath -Encoding UTF8
    Test-Check ($antiSlopGateRaw.Contains("Anti-slop gate")) "$antiSlopGateTarget contains the 'Anti-slop gate' section"
    Test-Check ($antiSlopGateRaw.Contains('Load `antislop` with the skill tool')) "$antiSlopGateTarget tells the Chief to load antislop with the skill tool"
    Test-Check ($antiSlopGateRaw.Contains("Delivery Gate result")) "$antiSlopGateTarget requires a Delivery Gate result"
}

foreach ($antiSlopSkillId in $antiSlopSkillIds) {
    $antiSlopInstalledSkill = Join-Path $ConfigDir ("skills\external\anti-slop\" + $antiSlopSkillId + "\SKILL.md")
    Test-Check (Test-Path -LiteralPath $antiSlopInstalledSkill) "installed anti-slop skill $antiSlopSkillId exists"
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
