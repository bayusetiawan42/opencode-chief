[CmdletBinding()]
param(
    [string]$ConfigDir = (Join-Path $HOME ".config\opencode"),
    [switch]$SkipExternalSkills,
    [switch]$SkipVerify,
    [switch]$Force
)

$ErrorActionPreference = "Stop"
$RepoRoot = Split-Path -Parent $PSScriptRoot

function Write-Step {
    param([string]$Message)
    Write-Host ""
    Write-Host "==> $Message" -ForegroundColor Cyan
}

function Write-Utf8NoBom {
    param([string]$Path, [string]$Content)
    $encoding = New-Object System.Text.UTF8Encoding($false)
    [System.IO.File]::WriteAllText($Path, $Content, $encoding)
}

function Add-OrSetProperty {
    param($Object, [string]$Name, $Value)
    $property = $Object.PSObject.Properties[$Name]
    if ($null -eq $property) {
        $Object | Add-Member -NotePropertyName $Name -NotePropertyValue $Value
    }
    else {
        $Object.$Name = $Value
    }
}

function Merge-ArrayUnique {
    param($Existing, $Managed)
    $result = New-Object System.Collections.ArrayList
    $seen = @{}
    foreach ($item in @($Existing) + @($Managed)) {
        if ($null -eq $item) { continue }
        $key = $item | ConvertTo-Json -Compress -Depth 30
        if (-not $seen.ContainsKey($key)) {
            $seen[$key] = $true
            [void]$result.Add($item)
        }
    }
    return ,$result.ToArray()
}

function Merge-Json {
    param($Target, $Source, [string]$Path = "")

    foreach ($sourceProperty in $Source.PSObject.Properties) {
        $name = $sourceProperty.Name
        $sourceValue = $sourceProperty.Value
        $targetProperty = $Target.PSObject.Properties[$name]
        $childPath = if ($Path) { "$Path.$name" } else { $name }

        if ($null -eq $targetProperty) {
            Add-OrSetProperty -Object $Target -Name $name -Value $sourceValue
            continue
        }

        $targetValue = $targetProperty.Value
        if ($null -eq $targetValue) {
            $Target.$name = $sourceValue
            continue
        }

        # Existing MCP servers win; only add servers the user does not already have.
        if ($childPath -eq "mcp.servers") {
            foreach ($server in $sourceValue.PSObject.Properties) {
                if ($null -eq $targetValue.PSObject.Properties[$server.Name]) {
                    Add-OrSetProperty -Object $targetValue -Name $server.Name -Value $server.Value
                }
            }
            continue
        }

        if ($sourceValue -is [System.Management.Automation.PSCustomObject] -and
            $targetValue -is [System.Management.Automation.PSCustomObject]) {
            Merge-Json -Target $targetValue -Source $sourceValue -Path $childPath
            continue
        }

        if ($sourceValue -is [System.Array] -and $targetValue -is [System.Array]) {
            if ($name -in @("permissions", "plugins", "skills", "instructions")) {
                $Target.$name = Merge-ArrayUnique -Existing $targetValue -Managed $sourceValue
            }
            continue
        }

        # Scalars and arrays without an explicit merge policy: preserve the user's value.
    }
}

Write-Host ""
Write-Host "Chief OpenCode installer" -ForegroundColor Yellow
Write-Host "Repository: $RepoRoot"
Write-Host "Config:     $ConfigDir"

$opencode = Get-Command opencode.cmd -ErrorAction SilentlyContinue
if ($null -eq $opencode) {
    $opencode = Get-Command opencode -ErrorAction SilentlyContinue
}
if ($null -eq $opencode) {
    throw "OpenCode CLI was not found. Install OpenCode first, then rerun this script."
}

if (-not (Test-Path -LiteralPath $ConfigDir)) {
    New-Item -ItemType Directory -Force -Path $ConfigDir | Out-Null
}

$stamp = Get-Date -Format "yyyyMMdd-HHmmss"
$backupRoot = Join-Path $HOME ".config\opencode-backups"
$backupDir = Join-Path $backupRoot "pre-chief-$stamp"
$suffix = 1
while (Test-Path -LiteralPath $backupDir) {
    $backupDir = Join-Path $backupRoot "pre-chief-$stamp-$suffix"
    $suffix++
}

Write-Step "Backing up the current global config"
New-Item -ItemType Directory -Force -Path $backupDir | Out-Null
Get-ChildItem -Force -LiteralPath $ConfigDir | ForEach-Object {
    Copy-Item -LiteralPath $_.FullName -Destination $backupDir -Recurse -Force
}
Write-Host "Backup: $backupDir"

Write-Step "Installing agents, command, and Chief skill"
$agentsDir = Join-Path $ConfigDir "agents"
$commandsDir = Join-Path $ConfigDir "commands"
$skillDir = Join-Path $ConfigDir "skills\as-chief"
New-Item -ItemType Directory -Force -Path $agentsDir, $commandsDir, $skillDir | Out-Null

Copy-Item -Path (Join-Path $RepoRoot "agents\*.md") -Destination $agentsDir -Force
Copy-Item -Path (Join-Path $RepoRoot "commands\as-chief.md") -Destination $commandsDir -Force
Copy-Item -Path (Join-Path $RepoRoot "skills\as-chief\SKILL.md") -Destination $skillDir -Force
Write-Host "Installed 8 agents, /as-chief command, and the as-chief skill."

Write-Step "Merging opencode.json"
$managedConfig = Get-Content -Raw -LiteralPath (Join-Path $RepoRoot "config\opencode.json") | ConvertFrom-Json
$targetConfigPath = Join-Path $ConfigDir "opencode.json"
$jsoncPath = Join-Path $ConfigDir "opencode.jsonc"

if (Test-Path -LiteralPath $jsoncPath) {
    Write-Warning "Found $jsoncPath. This installer manages opencode.json. If both files are loaded, merge or remove the older one to avoid conflicting settings."
}

if (Test-Path -LiteralPath $targetConfigPath) {
    $existingConfig = Get-Content -Raw -LiteralPath $targetConfigPath | ConvertFrom-Json
    Merge-Json -Target $existingConfig -Source $managedConfig
    $resolvedConfig = $existingConfig
    Write-Host "Merged managed settings; existing models, providers, and servers were preserved."
}
else {
    $resolvedConfig = $managedConfig
    Write-Host "Created a new opencode.json."
}

Write-Utf8NoBom -Path $targetConfigPath -Content ($resolvedConfig | ConvertTo-Json -Depth 40)

Write-Step "Installing CLI settings"
$managedCli = Get-Content -Raw -LiteralPath (Join-Path $RepoRoot "config\cli.json") | ConvertFrom-Json
$targetCliPath = Join-Path $ConfigDir "cli.json"
if (Test-Path -LiteralPath $targetCliPath) {
    $existingCli = Get-Content -Raw -LiteralPath $targetCliPath | ConvertFrom-Json
    Merge-Json -Target $existingCli -Source $managedCli
    $resolvedCli = $existingCli
}
else {
    $resolvedCli = $managedCli
}
Write-Utf8NoBom -Path $targetCliPath -Content ($resolvedCli | ConvertTo-Json -Depth 20)

Write-Step "Installing plugin configuration"
foreach ($name in @("dcp.jsonc", "opencode-mem.jsonc")) {
    $source = Join-Path $RepoRoot "config\$name"
    $destination = Join-Path $ConfigDir $name
    if ((Test-Path -LiteralPath $destination) -and -not $Force) {
        Write-Host "Preserving existing $name (use -Force to replace it)."
    }
    else {
        Copy-Item -LiteralPath $source -Destination $destination -Force
        Write-Host "Installed $name."
    }
}

if (-not $SkipExternalSkills) {
    Write-Step "Installing pinned external skills"
    & (Join-Path $PSScriptRoot "install-external-skills.ps1") -ConfigDir $ConfigDir -Force:$Force
}
else {
    Write-Host "Skipped external skills (-SkipExternalSkills)."
}

if (-not $SkipVerify) {
    Write-Step "Running offline verification"
    & (Join-Path $PSScriptRoot "verify.ps1") -ConfigDir $ConfigDir -SkipRuntime
}

Write-Host ""
Write-Host "Installation complete." -ForegroundColor Green
Write-Host "Restart OpenCode, then run: /as-chief build a small feature with tests"
Write-Host "Run .\scripts\verify.cmd for runtime checks (agents, MCP, plugins, model)."
