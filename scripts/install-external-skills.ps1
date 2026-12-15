[CmdletBinding()]
param(
    [string]$ConfigDir = (Join-Path $HOME ".config\opencode"),
    [switch]$Force
)

$ErrorActionPreference = "Stop"
$RepoRoot = Split-Path -Parent $PSScriptRoot
$manifestPath = Join-Path $RepoRoot "external\manifest.json"

if (-not (Test-Path -LiteralPath $manifestPath)) {
    throw "External skill manifest not found: $manifestPath"
}

$manifest = Get-Content -Raw -LiteralPath $manifestPath | ConvertFrom-Json
$tempRoot = Join-Path ([System.IO.Path]::GetTempPath()) ("opencode-chief-skills-" + [guid]::NewGuid().ToString("N"))
New-Item -ItemType Directory -Force -Path $tempRoot | Out-Null

function Write-Utf8NoBom {
    param([string]$Path, [string]$Content)
    $encoding = New-Object System.Text.UTF8Encoding($false)
    [System.IO.File]::WriteAllText($Path, $Content, $encoding)
}

try {
    foreach ($repository in $manifest.repositories) {
        Write-Host ""
        Write-Host "==> $($repository.name) @ $($repository.commit.Substring(0, 7))" -ForegroundColor Cyan

        $repositorySlug = $repository.url.Replace("https://github.com/", "").TrimEnd("/")
        $archiveUrl = "https://codeload.github.com/$repositorySlug/tar.gz/$($repository.commit)"
        $archivePath = Join-Path $tempRoot "$($repository.id).tar.gz"
        $extractPath = Join-Path $tempRoot $repository.id
        New-Item -ItemType Directory -Force -Path $extractPath | Out-Null

        Write-Host "Downloading $archiveUrl"
        Invoke-WebRequest -Uri $archiveUrl -OutFile $archivePath -UseBasicParsing

        & tar -xzf $archivePath -C $extractPath
        if ($LASTEXITCODE -ne 0) {
            throw "Failed to extract $($repository.id) archive."
        }

        $checkout = Get-ChildItem -LiteralPath $extractPath -Directory | Select-Object -First 1
        if ($null -eq $checkout) {
            throw "Archive for $($repository.id) did not contain a checkout directory."
        }

        $sourceSkills = Join-Path $checkout.FullName "skills"
        $destinationRoot = Join-Path $ConfigDir ("skills\external\" + $repository.id)
        New-Item -ItemType Directory -Force -Path $destinationRoot | Out-Null

        $installed = @()
        foreach ($skill in $repository.skills) {
            $source = Join-Path $sourceSkills $skill.id
            $sourceSkillFile = Join-Path $source "SKILL.md"
            if (-not (Test-Path -LiteralPath $sourceSkillFile)) {
                throw "Skill '$($skill.id)' was not found in $($repository.url) at $($repository.commit)."
            }

            $destination = Join-Path $destinationRoot $skill.id
            if ((Test-Path -LiteralPath $destination) -and -not $Force) {
                Write-Host "Preserving existing skill: $($skill.id)"
            }
            else {
                if (Test-Path -LiteralPath $destination) {
                    Remove-Item -LiteralPath $destination -Recurse -Force
                }
                Copy-Item -LiteralPath $source -Destination $destination -Recurse -Force
                Write-Host "Installed skill: $($skill.id)"
            }
            $installed += $skill.id
        }

        $licenseSource = Join-Path $RepoRoot $repository.licenseFile
        if (Test-Path -LiteralPath $licenseSource) {
            Copy-Item -LiteralPath $licenseSource -Destination (Join-Path $destinationRoot "LICENSE.txt") -Force
        }

        $attribution = @(
            "# Attribution",
            "",
            "- Source: $($repository.url)",
            "- Commit: $($repository.commit)",
            "- License: $($repository.license)",
            "- Installed by Chief OpenCode",
            "",
            "## Installed skills",
            ""
        )
        foreach ($name in $installed) {
            $attribution += "- $name"
        }
        $attribution += ""
        $attribution += "These skills remain under the upstream license. See LICENSE.txt in this directory."
        Write-Utf8NoBom -Path (Join-Path $destinationRoot "ATTRIBUTION.md") -Content ($attribution -join "`n")
    }

    Write-Host ""
    Write-Host "External skills installed under $ConfigDir\skills\external" -ForegroundColor Green
}
finally {
    if (Test-Path -LiteralPath $tempRoot) {
        Remove-Item -LiteralPath $tempRoot -Recurse -Force -ErrorAction SilentlyContinue
    }
}
