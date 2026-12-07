# sync-to-dsh.ps1 — Pull this skill repo and sync its skills into DSH.
#
# Usage:
#   .\sync-to-dsh.ps1                 # pull origin/main, sync all skills
#   .\sync-to-dsh.ps1 -NoPull         # sync current local files without pulling
#   .\sync-to-dsh.ps1 -LibraryPath C:\...\magpie\library\skills -DshSkillsPath C:\...\dsh-home\skills
#
# What it does per skill folder under skills/<name>/SKILL.md:
#   1. copies the skill into the magpie library (the real copy)
#   2. replaces the DSH skills entry with a junction pointing at the library copy
#   3. verifies the SKILL.md is readable and reports a summary
#
# No magpie restart is needed: junctions are created directly.

param(
    [string]$RepoPath = $PSScriptRoot,
    [string]$LibraryPath = $(if ($env:MAGPIE_LIBRARY_SKILLS) { $env:MAGPIE_LIBRARY_SKILLS } else { Join-Path $env:USERPROFILE ".config\magpie\library\skills" }),
    [string]$DshSkillsPath = $(if ($env:DSH_HOME) { Join-Path $env:DSH_HOME "skills" } else { "" }),
    [switch]$NoPull
)

$ErrorActionPreference = "Stop"

function Fail([string]$msg) { Write-Host "FAIL: $msg" -ForegroundColor Red; exit 1 }

# --- Pull latest from GitHub (unless -NoPull) --------------------------------
if (-not $NoPull) {
    if (-not (Test-Path (Join-Path $RepoPath ".git"))) { Fail "not a git repo: $RepoPath" }
    Write-Host "== git pull ==" -ForegroundColor Cyan
    & git -C $RepoPath pull --ff-only
    if ($LASTEXITCODE -ne 0) { Fail "git pull failed (exit $LASTEXITCODE)" }
} else {
    Write-Host "== -NoPull: using local files as-is ==" -ForegroundColor Yellow
}

if (-not $DshSkillsPath) { Fail "-DshSkillsPath was not given and DSH_HOME is not set." }
if (-not (Test-Path $DshSkillsPath)) { Fail "DSH skills directory not found: $DshSkillsPath" }

$skillsRoot = Join-Path $RepoPath "skills"
if (-not (Test-Path $skillsRoot)) { Fail "no skills/ directory under $RepoPath" }

$skillDirs = Get-ChildItem -Directory $skillsRoot | Where-Object { Test-Path (Join-Path $_.FullName "SKILL.md") }
if ($skillDirs.Count -eq 0) { Fail "no skill folders with SKILL.md found under $skillsRoot" }

$ok = 0
$failed = @()

foreach ($dir in $skillDirs) {
    $name = $dir.Name
    $libTarget = Join-Path $LibraryPath $name
    $dshEntry = Join-Path $DshSkillsPath $name

    try {
        # 1. copy into the library (the real copy that DSH serves and magpie rebuilds)
        if (Test-Path $libTarget) { Remove-Item -Recurse -Force $libTarget }
        New-Item -ItemType Directory -Path $libTarget | Out-Null
        Copy-Item (Join-Path $dir.FullName "*") $libTarget -Recurse -Force

        # 2. make the DSH entry a junction to the library copy
        if (Test-Path $dshEntry) {
            $item = Get-Item $dshEntry -Force
            $isRightLink = ($item.LinkType -eq "Junction") -and (($item.Target -join "") -eq $libTarget)
            if (-not $isRightLink) {
                if ($item.LinkType) { Remove-Item $dshEntry -Force }
                else {
                    Write-Host "  note: $name at DSH path was a plain directory, replacing with junction" -ForegroundColor Yellow
                    Remove-Item -Recurse -Force $dshEntry
                }
            }
        }
        if (-not (Test-Path $dshEntry)) {
            New-Item -ItemType Junction -Path $dshEntry -Target $libTarget | Out-Null
        }

        # 3. verify through the DSH path
        $readme = Join-Path $dshEntry "SKILL.md"
        if (-not (Test-Path $readme)) { throw "SKILL.md not readable through $dshEntry" }
        $front = (Get-Content $readme -TotalCount 3) -join " "
        if ($front -notmatch "name:\s*$name") { throw "frontmatter name mismatch in $readme" }

        Write-Host ("  ok  {0,-28} -> {1}" -f $name, $libTarget) -ForegroundColor Green
        $ok++
    }
    catch {
        Write-Host ("  FAIL {0}: {1}" -f $name, $_.Exception.Message) -ForegroundColor Red
        $failed += $name
    }
}

Write-Host ""
if ($failed.Count -gt 0) {
    Write-Host "Synced $ok skill(s), FAILED: $($failed -join ', ')" -ForegroundColor Red
    exit 1
}
Write-Host "Synced $ok skill(s) into DSH. Open a new DSH session to load them." -ForegroundColor Green
