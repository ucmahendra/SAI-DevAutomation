<#
.SYNOPSIS
    Create Sitecore items (template, placeholders, rendering) via Authoring & Management GraphQL API.
.DESCRIPTION
    This script is used to deploy corresponding Sitecore items:
    - Creates Templates
    - Creates Placeholders (if needed)
    - Creates Rendering item
#>

param(
    [Parameter(Mandatory = $true)] [string]$InstanceUrl,
    [Parameter(Mandatory = $true)] [string]$AccessToken,
    [Parameter(Mandatory = $true)] [string]$TemplateName,
    [Parameter(Mandatory = $true)] [string]$TemplateFolderParent,
    [Parameter(Mandatory = $true)] [string]$RenderingFolderParent,
    [Parameter()] [string]$PlaceholderFolderParent,
    [Parameter()] [bool]$WithDatasourceCheck,
    [Parameter()] $Fields = @(),
    [Parameter()] $Placeholders = @(),
    [Parameter()] $OtherTemplates = @()
)

# Import utilities
. "$PSScriptRoot\utils.ps1"

# Import deploy-placeholders
. "$PSScriptRoot\deploy-placeholders.ps1"

# Import deploy-templates
. "$PSScriptRoot\deploy-templates.ps1"

# Import deploy-rendering
. "$PSScriptRoot\deploy-rendering.ps1"


# ===============================
# Function: Deploy Items
# ===============================
function Deploy-Items {
    param(
        [string]$InstanceUrl,
        [string]$AccessToken,
        [string]$TemplateName,
        [string]$TemplateFolderParent,
        [string]$RenderingFolderParent,
        [string]$PlaceholderFolderParent,
        [bool]$WithDatasourceCheck,
        [array]$Fields,
        [array]$Placeholders,
        [array]$OtherTemplates
    )

    $placeholderIds = @()
    $sitecoreName = Format-ComponentName -Name $TemplateName

    # ===== Create Placeholders =====
    if ($Placeholders -and $Placeholders.Count -gt 0 -and $PlaceholderFolderParent) {
        $placeholderIds = Create-PlaceholdersWithFolder -InstanceUrl $InstanceUrl -AccessToken $AccessToken -PlaceholderFolderParent $PlaceholderFolderParent -PlaceholderFolderName $sitecoreName -Placeholders $Placeholders
    }

    # ===== Create Template =====
    $templateResult = Create-TemplateWithFolder -InstanceUrl $InstanceUrl -AccessToken $AccessToken -TemplateFolderName $sitecoreName -TemplateFolderParent $TemplateFolderParent -TemplateName $sitecoreName -Fields $Fields -OtherTemplates $OtherTemplates -WithDatasourceTemplate $WithDatasourceCheck
    $templatePath = $templateResult.templatePath
    $paramsTemplateId = $templateResult.paramsTemplateId

    # ===== Create Rendering =====
    $renderingResult = Create-RenderingWithFolder -InstanceUrl $InstanceUrl -AccessToken $AccessToken -RenderingFolderParent $RenderingFolderParent -RenderingFolderName $sitecoreName -Name $sitecoreName -PlaceholderIds $placeholderIds -DatasourceTemplate $templatePath -ParametersTemplate $paramsTemplateId
    
    Write-Host "✅ Successfully deployed items for component: $TemplateName"
}

# ===============================
# MAIN EXECUTION
# ===============================

Deploy-Items -InstanceUrl $InstanceUrl -AccessToken $AccessToken -TemplateName $TemplateName -TemplateFolderParent $TemplateFolderParent -RenderingFolderParent $RenderingFolderParent -PlaceholderFolderParent $PlaceholderFolderParent -WithDatasourceCheck $WithDatasourceCheck -Fields $Fields -Placeholders $Placeholders -OtherTemplates $OtherTemplates
