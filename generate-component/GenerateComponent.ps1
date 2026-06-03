<#
.SYNOPSIS
Automates the full component generation workflow for XM Cloud(SitecoreAI) + Next.js(ContentSDK) + Storybook.

.DESCRIPTION
This script orchestrates the generation and deployment of a component across multiple layers
including Next.js TSX files, Storybook stories, and Sitecore templates/renderings based on a component JSON file

Given the JSON schema, this script can:
1. Generate the Next.js (.tsx) component.
2. Generate Storybook (.stories.tsx) files (including AR variant).
3. Deploy Sitecore templates, renderings, and placeholders.
4. Optionally pull Sitecore items back into the local repo.
5. Allow skipping any step (Next.js, Stories, Sitecore) with CLI flags.
6. Support overwriting existing .tsx files.

The JSON input schema **supports optional sections**:

{
  "fields": [ ... ],          # optional — component fields
  "placeholders": [ ... ],    # optional — Next.js / Sitecore placeholders
  "otherTemplates": [ ... ]   # optional — nested templates from arrays or objects
}

### fields (optional)
Component field definitions. Each item may define:
- label
- type (SingleLineText, MultilineText, RichText, Checkbox, ImageField, LinkField)
- optional storybookValue (string/object to use in Storybook)

Example:
{
  "label": "Title",
  "type": "SingleLineText",
  "storybookValue": "'Provided Title'"
}

### placeholders (optional)
Placeholder definitions used in the generated Next.js component and Sitecore rendering items:
{ "name": "content", "key": "content" }

### otherTemplates (optional)
Nested templates:
- Array templates (e.g., ListItems: [ { fields: { ... } } ])
- Single-object nested templates (e.g., Language: { fields: { ... } })

Example:
{
  "name": "ListItem",
  "fields": [
    { "label": "Title", "type": "SingleLineText" },
    { "label": "Text",  "type": "RichText" },
    { "label": "Link",  "type": "LinkField" }
  ],
  "skipSitecore": false,
  "skipNextjs": false
}

.PARAMETER ComponentName
The name of the component. Will be normalized by Format-ComponentName to PascalCase.(e.g. page-hero --> PageHero)

.PARAMETER ComponentJsonPath
Path to the JSON schema file, containing fields, placeholders, and otherTemplates.

.PARAMETER OverwriteExisting
If present, allows regenerating TSX/Stories files even if they already exist.

.PARAMETER WithoutDatasource
If set, disables datasource checks inside generated TSX.

.PARAMETER SkipNextjs
Skips generating the Next.js (.tsx) component.

.PARAMETER SkipStories
Skips generating Storybook .stories files.

.PARAMETER SkipSitecore
Skips deploying Sitecore templates, renderings and placeholders.

.PARAMETER UseDev
Uses SitecoreAI Dev environment for deployment and pulling.

.PARAMETER Pull
After deployment, automatically pulls Sitecore items (templates/renderings/placeholders)
into the local repository under /authoring/items/Feature.

.NOTES
This script expects the following scripts in the same directory:
- generate-tsx.ps1
- generate-stories.ps1
- deploy-items.ps1
- pull-items.ps1
- utils.ps1

.EXAMPLE
.\GenerateComponent.ps1 -ComponentName "HeroBanner" -ComponentJsonPath "./hero.json" -UseDev -Pull

.EXAMPLE
.\GenerateComponent.ps1 -ComponentName contact-us -ComponentJsonPath ./contact-us.json -SkipSitecore

#>
param(
    [Parameter(Mandatory = $true)]
    [string]$ComponentName,

    [Parameter(Mandatory = $true)]
    [string]$ComponentJsonPath,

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

if (-Not (Test-Path $ComponentJsonPath)) {
    throw "Component JSON file not found at $ComponentJsonPath"
}

$componentData = Get-Content $ComponentJsonPath | ConvertFrom-Json

$fields = $componentData.fields
$placeholders = $componentData.placeholders
$otherTemplates = $componentData.otherTemplates

$withDatasourceCheck = (-not $WithoutDatasource)

$overwriteExisting = if ($OverwriteExisting) { $true } else { $false }

$useDev = if ($UseDev) { $true } else { $false }


# Import utilities
. "$PSScriptRoot\utils.ps1"

$RepoRoot = Resolve-Path "$PSScriptRoot\.."
$componentName = Format-ComponentName -Name $ComponentName
$componentPath = "$RepoRoot\renderings\expo2030riyadh\src\components\$componentName"

if (-not $SkipNextjs) {
    .\generate-tsx.ps1 `
        -ComponentName $ComponentName `
        -WithDatasourceCheck $withDatasourceCheck `
        -Fields $fields `
        -Placeholders $placeholders `
        -OtherTemplates $otherTemplates `
        -OverwriteExisting $overwriteExisting `
        -OutputPath $componentPath
}

if (-not $SkipStories) {
    .\generate-stories.ps1 -ComponentName $ComponentName -Fields $fields -OverwriteExisting $overwriteExisting -OutputPath $componentPath

    .\generate-stories.ps1 -ComponentName $ComponentName -Fields $fields -OverwriteExisting $overwriteExisting -OutputPath $componentPath -AR $true
}

if (-not $SkipSitecore) {
    $userJson = Get-Content "$RepoRoot\.sitecore\user.json" | ConvertFrom-Json
    $xmCloudHost = $userJson.endpoints.default.host
    if ($useDev) {
        $xmCloudHost = $userJson.endpoints.expo2030Riyadh_Dev.host
    }
    $accessToken = $userJson.endpoints.xmCloud.accessToken

    .\deploy-items.ps1 `
    -InstanceUrl $xmCloudHost `
    -AccessToken $accessToken `
    -TemplateName $ComponentName `
    -TemplateFolderParent "{8F343079-3CC5-4EF7-BC27-32ADDB46F45E}" `
    -RenderingFolderParent "{DA61AD50-8FDB-4252-A68F-B4470B1C9FE8}" `
    -PlaceholderFolderParent "{1B59149D-7ED3-4D58-86A9-32EDED8C0368}" `
    -WithDatasourceCheck $withDatasourceCheck `
    -Fields $fields `
    -Placeholders $placeholders `
    -OtherTemplates $otherTemplates

    if ($Pull) {
        $modulePath = "$RepoRoot\authoring\items\Feature\$componentName"
        $includePlaceholders = $placeholders -and $placeholders.Count -gt 0
        
        .\pull-items.ps1 `
        -ModuleName $componentName `
        -ModulePath $modulePath `
        -IncludePlaceholders $includePlaceholders `
        -UseDev $useDev
    }
}
