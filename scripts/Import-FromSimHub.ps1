<#
.SYNOPSIS
    Copies SimHub's installed copy of this dashboard into the repo, after editing it in Dash Studio.

.DESCRIPTION
    SimHub keeps the dashboard in <SimHub>\DashTemplates\<name>\, installed from a GitHub release by the DevDogs System
    Info plugin. Dash Studio saves there, not in the repo. This script makes src\<name> match that folder: it copies
    every file except SimHub's _Backups\ and removes repo files the installed copy no longer has, listing each one.
    Review the result with git diff, then commit.

    It refuses a linked folder (a junction or symbolic link: that is the repo already), and refuses to overwrite
    uncommitted changes under src\ unless -Force is given. No admin rights needed.

.EXAMPLE
    .\scripts\Import-FromSimHub.ps1
#>
[CmdletBinding()]
param(
    [string]$SimHubPath = 'C:\Program Files (x86)\SimHub',
    [string]$DashboardName = 'System Monitor',
    [switch]$Force
)

$ErrorActionPreference = 'Stop'

$repoRoot = (Resolve-Path -LiteralPath (Join-Path $PSScriptRoot '..')).Path
$target = Join-Path $repoRoot "src\$DashboardName"
$source = Join-Path (Join-Path $SimHubPath 'DashTemplates') $DashboardName

$installed = Get-Item -LiteralPath $source -Force -ErrorAction SilentlyContinue
if (-not $installed -or -not $installed.PSIsContainer) {
    throw "No installed dashboard at '$source'. Install it from the DevDogs System Info plugin page, or pass -SimHubPath."
}
if ($installed.LinkType) {
    throw "'$source' is a $($installed.LinkType) to '$(@($installed.Target)[0])', not an installed copy. Nothing to import."
}

$pending = git -C $repoRoot status --porcelain -- "src/$DashboardName"
if ($LASTEXITCODE -ne 0) { throw "git status failed ($LASTEXITCODE)" }
if ($pending -and -not $Force) {
    throw "src\$DashboardName has uncommitted changes; commit or discard them first, or pass -Force to overwrite them:`n$($pending -join "`n")"
}

function Get-RelativeFiles([string]$Root) {
    Get-ChildItem -LiteralPath $Root -Recurse -File -Force |
        ForEach-Object { $_.FullName.Substring($Root.Length).TrimStart('\') } |
        Where-Object { $_ -notmatch '^_Backups(\\|$)' }
}

$sourceFiles = @(Get-RelativeFiles $source)
foreach ($relative in $sourceFiles) {
    $destination = Join-Path $target $relative
    New-Item -ItemType Directory -Force -Path (Split-Path -Parent $destination) | Out-Null
    Copy-Item -LiteralPath (Join-Path $source $relative) -Destination $destination -Force
}

$wanted = [System.Collections.Generic.HashSet[string]]::new([string[]]$sourceFiles, [StringComparer]::OrdinalIgnoreCase)
foreach ($relative in @(Get-RelativeFiles $target)) {
    if (-not $wanted.Contains($relative)) {
        Remove-Item -LiteralPath (Join-Path $target $relative) -Force
        Write-Host "Removed (not in SimHub's copy): $relative" -ForegroundColor Yellow
    }
}

Write-Host "Imported $($sourceFiles.Count) files from '$source'." -ForegroundColor Green
git -C $repoRoot status --short -- "src/$DashboardName"
