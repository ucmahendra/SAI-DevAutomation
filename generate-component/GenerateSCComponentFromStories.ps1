<#
.SYNOPSIS
Generates component configuration from a Storybook *.stories file and deploys Sitecore items.

.DESCRIPTION
This script is used to parse a `{ComponentName}.stories.tsx|ts|js` file, generate a
component configuration JSON using `generate-config-from-stories.ps1`, let the user
manually confirm the correctness of the generated JSON, and finally deploy the
component's templates, renderings, and related items to XM Cloud(SitecoreAI).

Workflow:
1. Validates that the input file name follows:
      {ComponentName}.stories.(tsx|ts|js)

2. Extracts the component name automatically from the filename.

3. Executes:
      ./generate-config-from-stories.ps1 -StoriesFile <file>

4. Displays the generated JSON to the user for manual review.
   The script repeatedly asks for confirmation (Y/N).
   - If "N", the script exits without deploying.
   - If "Y", deployment continues.

5. Reads XM Cloud connection info from:
      .sitecore/user.json

6. Deploys Sitecore items using:
      ./deploy-items.ps1
   Passing through:
      - fields (optional)
      - otherTemplates (optional)
   extracted from the generated JSON.

7. If -Pull is provided, the script calls:
      ./pull-items.ps1
   to sync items back into:
      /authoring/items/Feature/{ComponentName}

Supports optional nested templates (otherTemplates) and optional fields.

.PARAMETER StoriesFile
Path to the Storybook file.
Must follow the format:
    {ComponentName}.stories.tsx
    {ComponentName}.stories.ts
    {ComponentName}.stories.js

.PARAMETER Pull
If set, items will be pulled back into the repo (authoring/items/Feature).

.NOTES
Requires the following supporting scripts in the same directory:
- generate-config-from-stories.ps1
- deploy-items.ps1
- pull-items.ps1

.EXAMPLE
.\GenerateSCComponentFromStories.ps1 -StoriesFile ./Hero.stories.tsx

.EXAMPLE
.\GenerateSCComponentFromStories.ps1 -StoriesFile ./Stats.stories.tsx -UseDev -Pull
#>

param(
    [Parameter(Mandatory=$true)]
    [string]$StoriesFile,

    [Parameter()]
    [switch]$UseDev,
    
    [Parameter()]
    [switch]$Pull
)

$ErrorActionPreference = "Stop";

if (!(Test-Path $StoriesFile)) {
    Write-Error "❌ File not found: $StoriesFile"
    exit 1
}

$fileName = [System.IO.Path]::GetFileName($StoriesFile)

if ($fileName -match '^(?<componentName>.+)\.stories\.(tsx|ts|js)$') {
    $componentName = $matches['componentName']
    Write-Host "✅ Valid stories file for component: $componentName"

    $scriptPath = Join-Path -Path (Split-Path -Parent $MyInvocation.MyCommand.Path) -ChildPath "generate-config-from-stories.ps1"

    $jsonConfig = & $scriptPath -StoriesFile $StoriesFile

    if (-not $jsonConfig) {
        Write-Error "❌ Failed to generate config JSON."
        exit 1
    }

    Write-Host "=== Generated JSON Configuration ==="
    Write-Host $jsonConfig
    Write-Host "===================================="

   do {
        $confirmation = Read-Host "Confirm the JSON content is correct? (Y/N)"
    } while ($confirmation -notmatch '^[YyNn]$')

    if ($confirmation -match '^[Nn]$') {
        Write-Host "❌ Confirmation denied. Exiting."
        exit 1
    }

    Write-Host "🚀 Deploying items..."

    $RepoRoot = Resolve-Path "$PSScriptRoot\.."
    $useDev = if ($UseDev) { $true } else { $false }

    $userJson = Get-Content "$RepoRoot\.sitecore\user.json" | ConvertFrom-Json
    $xmCloudHost = $userJson.endpoints.default.host
    if ($useDev) {
        $xmCloudHost = $userJson.endpoints.expo2030Riyadh_Dev.host
    }
    $accessToken = $userJson.endpoints.xmCloud.accessToken

    $componentData = $jsonConfig | ConvertFrom-Json

    $fields = $componentData.fields
    $otherTemplates = $componentData.otherTemplates

    .\deploy-items.ps1 `
    -InstanceUrl $xmCloudHost `
    -AccessToken $accessToken `
    -TemplateName $componentName `
    -TemplateFolderParent "{8F343079-3CC5-4EF7-BC27-32ADDB46F45E}" `
    -RenderingFolderParent "{DA61AD50-8FDB-4252-A68F-B4470B1C9FE8}" `
    -PlaceholderFolderParent "{1B59149D-7ED3-4D58-86A9-32EDED8C0368}" `
    -WithDatasourceCheck $true `
    -Fields $fields `
    -OtherTemplates $otherTemplates

    if ($Pull) {
        $modulePath = "$RepoRoot\authoring\items\Feature\$componentName"

        .\pull-items.ps1 `
        -ModuleName $componentName `
        -ModulePath $modulePath `
        -IncludePlaceholders $false `
        -UseDev $useDev
    }

    Write-Host "✅ Deployment finished."





} else {
    Write-Error "❌ Invalid stories file name. Must match '{ComponentName}.stories.tsx|ts|js'"
    exit 1
}



