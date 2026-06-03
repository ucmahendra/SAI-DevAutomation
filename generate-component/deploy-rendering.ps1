
# Import utilities
. "$PSScriptRoot\utils.ps1"

# ===============================
# Function: Create Rendering Folder
# ===============================
function Create-RenderingFolder {
    param(
        [string]$InstanceUrl,
        [string]$AccessToken,
        [string]$Parent,
        [string]$Name
    )

    $query = @"
mutation {
    createItem(
        input: {
            name: "$($Name)",
            templateId: "{7EE0975B-0698-493E-B3A2-0B2EF33D0522}",
            parent: "$Parent",
            language: "en"
        }
    ) {
        item {
            itemId
            name
            path
        }
    }
}
"@
    
    Write-Host "Creating Rendering Folder for $Name..."    
    return Invoke-GraphQLQuery -InstanceUrl $InstanceUrl -AccessToken $AccessToken -Query $query
}

# ===============================
# Function: Create Rendering
# ===============================
function Create-Rendering {
    param(
        [string]$InstanceUrl,
        [string]$AccessToken,
        [string]$Parent,
        [string]$Name,
        [array]$PlaceholderIds,
        [string]$DatasourceTemplate,
        [string]$ParametersTemplate
    )

    $placeholdersValue = ""
    if ($PlaceholderIds -and $PlaceholderIds.Count -gt 0) {
        $joinedIds = ($PlaceholderIds -join '|')
        $placeholdersValue = ", { name: `"Placeholders`", value: `"$joinedIds`" }"
    }

    $templateValue = ""
    if (-not [string]::IsNullOrWhiteSpace($DatasourceTemplate)){
        $templateValue = @"
, { name: "Datasource Template", value: `"$DatasourceTemplate`" },
{ name: "Datasource Location", value: "query:`$site/*[@@name='Data']/*[@@templatename='$Name Folder']|query:`$sharedSites/*[@@name='Data']/*[@@templatename='$Name Folder']" },
{ name: "Open Properties after Add", value: "1" }
"@
    }
    

    $query = @"
mutation {
    createItem(
        input: {
            name: "$Name",
            templateId: "{04646A89-996F-4EE7-878A-FFDBF1F0EF0D}",
            parent: "$Parent",
            language: "en",
            fields: [
                { name: "componentName", value: "$Name" },
                { name: "OtherProperties", value: "IsRenderingsWithDynamicPlaceholders=true" },
                { name: "Parameters Template", value: "$ParametersTemplate" },
                $placeholdersValue
                $templateValue
            ]
        }
    ) {
        item {
            itemId
            name
            path
        }
    }
}
"@
    
    Write-Host "Creating rendering $Name..."
    return Invoke-GraphQLQuery -InstanceUrl $InstanceUrl -AccessToken $AccessToken -Query $query
}

# ===============================
# Function: Create Rendering with Folder
# ===============================
function Create-RenderingWithFolder {
    param(
        [string]$InstanceUrl,
        [string]$AccessToken,
        [string]$RenderingFolderParent,
        [string]$RenderingFolderName,
        [string]$Name,
        [array]$PlaceholderIds,
        [string]$DatasourceTemplate,
        [string]$ParametersTemplate
    )

    $folderResult = Create-RenderingFolder -InstanceUrl $InstanceUrl -AccessToken $AccessToken -Name $RenderingFolderName -Parent $RenderingFolderParent
    if ($folderResult.errors) {
        throw "Error creating RenderingFolder: $($folderResult.errors[0].message)"
    }

    $renderingParent = $folderResult.data.createItem.item.itemId
    
    $renderingResult = Create-Rendering -InstanceUrl $InstanceUrl -AccessToken $AccessToken -Parent $renderingParent -Name $Name -PlaceholderIds $PlaceholderIds -DatasourceTemplate $DatasourceTemplate -ParametersTemplate $ParametersTemplate
    if ($renderingResult.errors) {
        throw "Error creating rendering: $($renderingResult.errors[0].message)"
    }
    return $renderingResult
}



