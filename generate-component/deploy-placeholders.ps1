
# Import utilities
. "$PSScriptRoot\utils.ps1"

# ===============================
# Function: Create Placeholder Settings Folder
# ===============================
function Create-PlaceholderSettingsFolder {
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
            templateId: "{C3B037A0-46E5-4B67-AC7A-A144B962A56F}",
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
    
    Write-Host "Creating Placeholder Settings Folder for $Name..."
    return Invoke-GraphQLQuery -InstanceUrl $InstanceUrl -AccessToken $AccessToken -Query $query
}

# ===============================
# Function: Create Placeholders
# ===============================
function Create-Placeholders {
    param(
        [string]$InstanceUrl,
        [string]$AccessToken,
        [string]$PlaceholderParent,
        [array] $Placeholders
    )

    $placeholderIds = @()
    foreach ($p in $Placeholders) {
        $query = @"
mutation {
    createItem(
        input: {
            name: "$($p.name)",
            templateId: "{5C547D4E-7111-4995-95B0-6B561751BF2E}",
            parent: "$PlaceholderParent",
            language: "en",
            fields: [
                { name: "Placeholder Key", value: "$($p.key)" }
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
        
        Write-Host "Creating placeholder $($p.name)..."
        $result = Invoke-GraphQLQuery -InstanceUrl $InstanceUrl -AccessToken $AccessToken -Query $query
        if ($result.errors) {
            throw "Error creating Placeholder: $($result.errors[0].message)"
        }
        $id = $result.data.createItem.item.itemId
        if ($id) {
            $placeholderIds += $id
        }
    }
    

    return $placeholderIds
}

# ===============================
# Function: Create Placeholders with Folder
# ===============================
function Create-PlaceholdersWithFolder {
    param(
        [string]$InstanceUrl,
        [string]$AccessToken,
        [string]$PlaceholderFolderParent,
        [string]$PlaceholderFolderName,
        [array] $Placeholders
    )

    $folderResult = Create-PlaceholderSettingsFolder -InstanceUrl $InstanceUrl -AccessToken $AccessToken -Name $PlaceholderFolderName -Parent $PlaceholderFolderParent
    if ($folderResult.errors) {
        throw "Error creating PlaceholderSettingsFolder: $($folderResult.errors[0].message)"
    }

    $placeholderParent = $folderResult.data.createItem.item.itemId
    
    $placeholderIds = Create-Placeholders -InstanceUrl $InstanceUrl -AccessToken $AccessToken -PlaceholderParent $placeholderParent -Placeholders $Placeholders

    return $placeholderIds
}

