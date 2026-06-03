param(
    [Parameter(Mandatory = $true)] [string]$TemplateName,
    [Parameter(Mandatory = $true)] [string]$TemplateParent,
    [Parameter(Mandatory = $true)] [string]$ComponentJsonPath
)

$ErrorActionPreference = "Stop";

# Import utilities
. "$PSScriptRoot\utils.ps1"

# Import deploy-templates
. "$PSScriptRoot\deploy-templates.ps1"

if (-Not (Test-Path $ComponentJsonPath)) {
    throw "Component JSON file not found at $ComponentJsonPath"
}

$componentData = Get-Content $ComponentJsonPath | ConvertFrom-Json

$fields = $componentData.fields

$RepoRoot = Resolve-Path "$PSScriptRoot\.."
$userJson = Get-Content "$RepoRoot\.sitecore\user.json" | ConvertFrom-Json
$xmCloudHost = $userJson.endpoints.default.host
$accessToken = $userJson.endpoints.xmCloud.accessToken

$templateResult = Create-Template -InstanceUrl $xmCloudHost -AccessToken $accessToken -TemplateName $TemplateName -TemplateParent $TemplateParent -Fields $fields
if ($templateResult.errors) {
    throw "Error creating template: $($templateResult.errors[0].message)"
}
Write-Host "✅ Successfully deployed items for MultilistItemTemplate: $TemplateName"
