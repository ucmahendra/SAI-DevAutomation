<#
.SYNOPSIS
    Generates Next.js component, Storybook stories, and Sitecore items directly from a Figma JSON export.

.DESCRIPTION
    1. Parses Figma JSON via generate-config-from-figma.ps1.
    2. Generates Next.js TSX component file (generate-tsx.ps1).
    3. Generates Storybook .stories.tsx file (generate-stories.ps1).
    4. Deploys Sitecore items: Template, Rendering, and Placeholders (deploy-items.ps1).
    5. Optionally pulls items back into local repo (pull-items.ps1).

.PARAMETER ComponentName
    PascalCase component name.

.PARAMETER FigmaJsonPath
    Path to Figma exported JSON file.

.PARAMETER OverwriteExisting
    Overwrite existing TSX/Stories files.

.PARAMETER SkipNextjs
    Skip generating TSX file.

.PARAMETER SkipStories
    Skip generating Storybook stories.

.PARAMETER SkipSitecore
    Skip deploying to Sitecore.

.PARAMETER UseDev
    Use dev Sitecore environment.

.PARAMETER Pull
    Pull Sitecore items after deployment.
#>

param(
    [Parameter(Mandatory = $true)]
    [string]$ComponentName,

    [Parameter(Mandatory = $true)]
    [string]$FigmaJsonPath,

    [Parameter()]
    [switch]$OverwriteExisting,

    [Parameter()]
    [switch]$WithoutDatasource,

    [Parameter()]
    [switch]$SkipNextjs,

    [Parameter()]
    [switch]$SkipStories,

    [Parameter()]
    [switch]$SkipSitecore,

    [Parameter()]
    [switch]$UseDev,

    [Parameter()]
    [switch]$Pull
)

$ErrorActionPreference = "Stop";

if (-not (Test-Path $FigmaJsonPath)) {
    throw "Figma JSON file not found at $FigmaJsonPath"
}

. "$PSScriptRoot\utils.ps1"

$sitecoreName = Format-ComponentName -Name $ComponentName
$configJsonPath = Join-Path -Path $PSScriptRoot -ChildPath "$sitecoreName-from-figma.json"

Write-Host "🎨 Extracting component schema from Figma JSON..." -ForegroundColor Cyan
& "$PSScriptRoot\generate-config-from-figma.ps1" -FigmaJsonPath $FigmaJsonPath -ComponentName $sitecoreName -OutputPath $configJsonPath

Write-Host "🚀 Executing component generation & deployment pipeline..." -ForegroundColor Green

$splatParams = @{
    ComponentName = $sitecoreName
    ComponentJsonPath = $configJsonPath
}

if ($OverwriteExisting) { $splatParams["OverwriteExisting"] = $true }
if ($WithoutDatasource) { $splatParams["WithoutDatasource"] = $true }
if ($SkipNextjs) { $splatParams["SkipNextjs"] = $true }
if ($SkipStories) { $splatParams["SkipStories"] = $true }
if ($SkipSitecore) { $splatParams["SkipSitecore"] = $true }
if ($UseDev) { $splatParams["UseDev"] = $true }
if ($Pull) { $splatParams["Pull"] = $true }

& "$PSScriptRoot\GenerateComponent.ps1" @splatParams

Write-Host "✅ Figma component generation pipeline completed successfully!" -ForegroundColor Green
