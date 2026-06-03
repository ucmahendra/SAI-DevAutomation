
# Import utilities
. "$PSScriptRoot\utils.ps1"

# ===============================
# Function: Create Template Folder
# ===============================
function Create-TemplateFolder {
    param(
        [string]$InstanceUrl,
        [string]$AccessToken,
        [string]$Name,
        [string]$Parent
    )

    $query = @"
mutation {
    createItemTemplateFolder(
        input: {
            name: "$Name",
            parent: "$Parent"
        }
    ) {
        item {
            itemId
            name
        }
    }
}
"@

    Write-Host "Creating template folder for $Name..."
    return Invoke-GraphQLQuery -InstanceUrl $InstanceUrl -AccessToken $AccessToken -Query $query
}

# ===============================
# Function: Create Template
# ===============================
function Create-Template {
    param(
        [string]$InstanceUrl,
        [string]$AccessToken,
        [string]$TemplateName,
        [string]$TemplateParent,
        [array]$Fields,
        [bool]$IsRenderingDSTemplate
    )

    $fieldDefs = @()
    foreach ($field in $Fields) {
        switch ($field.type) {
            'RichText'        { $type = 'Rich Text' }
            'SingleLineText'  { $type = 'Single-Line Text' }
            'MultilineText'   { $type = 'Multi-Line Text' }
            'ImageField'      { $type = 'Image' }
            'LinkField'       { $type = 'General Link' }
            'Checkbox'        { $type = 'Checkbox' }
            default           { $type = $field.type }
        }
        $fieldDefs += "{ name: `"$($field.label)`", type: `"$type`" }"
    }

    $fieldsString = $fieldDefs -join ",`n"
    $otherBaseTemplates = if ($IsRenderingDSTemplate) { ", `"{44A022DB-56D3-419A-B43B-E27E4D8E9C41}`"" } else { "" }

    $query = @"
mutation {
    createItemTemplate(
        input: {
            name: "$TemplateName",
            parent: "$TemplateParent",
            baseTemplates:[
                "{1930BBEB-7805-471A-A3BE-4858AC7CF696}"
                $otherBaseTemplates
            ],
            createStandardValuesItem: true,
            sections: {
                name: "Content",
                fields: [
                    $fieldsString
                ]
            }
        }
    ) {
        itemTemplate {
            templateId
            name
            fullName
            ownFields {
                nodes {
                    name
                    type
                }
            }
        }
    }
}
"@

    Write-Host "Creating template for $TemplateName..."
    return Invoke-GraphQLQuery -InstanceUrl $InstanceUrl -AccessToken $AccessToken -Query $query
}

# ===============================
# Function: Create Rendering Parameters Template
# ===============================
function Create-RenderingParametersTemplate {
    param(
        [string]$InstanceUrl,
        [string]$AccessToken,
        [string]$TemplateName,
        [string]$TemplateParent
    )

    $query = @"
mutation {
    createItemTemplate(
        input: {
            name: "$TemplateName",
            parent: "$TemplateParent",
            baseTemplates:[
                "{4247AAD4-EBDE-4994-998F-E067A51B1FE4}",
                "{5C74E985-E055-43FF-B28C-DB6C6A6450A2}",
                "{44A022DB-56D3-419A-B43B-E27E4D8E9C41}",
                "{3DB3EB10-F8D0-4CC9-BE26-18CE7B139EC8}"
            ],
            createStandardValuesItem: true,
            icon: "Apps/32x32/Windmill.png"
        }
    ) {
        itemTemplate {
            templateId
            name
            fullName
            ownFields {
                nodes {
                    name
                    type
                }
            }
        }
    }
}
"@

    Write-Host "Creating rendering parameters template for $TemplateName..."
    return Invoke-GraphQLQuery -InstanceUrl $InstanceUrl -AccessToken $AccessToken -Query $query
}

# ===============================
# Function: Create Datasource Folder Template
# ===============================
function Create-DatasourceFolderTemplate {
    param(
        [string]$InstanceUrl,
        [string]$AccessToken,
        [string]$TemplateName,
        [string]$TemplateParent
    )

    $query = @"
mutation {
    createItemTemplate(
        input: {
            name: "$TemplateName",
            parent: "$TemplateParent",
            baseTemplates:[
                "{1930BBEB-7805-471A-A3BE-4858AC7CF696}"
            ],
            createStandardValuesItem: true,
            icon: "Applications/32x32/folder_cubes.png"
        }
    ) {
        itemTemplate {
            templateId
            name
            fullName
        }
    }
}
"@

    Write-Host "Creating datasource folder template for $TemplateName..."
    return Invoke-GraphQLQuery -InstanceUrl $InstanceUrl -AccessToken $AccessToken -Query $query
}

# ===============================
# Function: Create Template with Folder
# ===============================
function Create-TemplateWithFolder {
    param(
        [string]$InstanceUrl,
        [string]$AccessToken,
        [string]$TemplateFolderName,
        [string]$TemplateFolderParent,
        [string]$TemplateName,
        [array]$Fields,
        [array]$OtherTemplates,
        [bool]$WithDatasourceTemplate
    )
    
    $folderResult = Create-TemplateFolder -InstanceUrl $InstanceUrl -AccessToken $AccessToken -Name $TemplateFolderName -Parent $TemplateFolderParent
    if ($folderResult.errors) {
        throw "Error creating TemplateFolder: $($folderResult.errors[0].message)"
    }

    $templateParent = $folderResult.data.createItemTemplateFolder.item.itemId

    $templatePath = ""
    
    if ($WithDatasourceTemplate) {
        $templateResult = Create-Template -InstanceUrl $InstanceUrl -AccessToken $AccessToken -TemplateName $TemplateName -TemplateParent $templateParent -Fields $Fields -IsRenderingDSTemplate $true
        if ($templateResult.errors) {
            throw "Error creating template: $($templateResult.errors[0].message)"
        }
        $fullName = $templateResult.data.createItemTemplate.itemTemplate.fullName
        $templatePath = "/sitecore/templates/$fullName"

        $dsFoldertemplateResult = Create-DatasourceFolderTemplate -InstanceUrl $InstanceUrl -AccessToken $AccessToken -TemplateName "$TemplateName` Folder" -TemplateParent $templateParent
        if ($dsFoldertemplateResult.errors) {
            throw "Error creating datasource folder template: $($dsFoldertemplateResult.errors[0].message)"
        }
    }

    if ($OtherTemplates -and $OtherTemplates.Count -gt 0) {
        foreach ($otherTemplate in $OtherTemplates) {
            if (-not $otherTemplate.skipSitecore) {
                $otResult = Create-Template -InstanceUrl $InstanceUrl -AccessToken $AccessToken -TemplateName $otherTemplate.name -TemplateParent $templateParent -Fields $otherTemplate.fields
                if ($otResult.errors) {
                    throw "Error creating template [$($otherTemplate.name)]: $($templateResult.errors[0].message)"
                }
            }

        }
    }


    $paramsTemplateName = "$TemplateName` Rendering Parameters"
    $paramsTemplateResult = Create-RenderingParametersTemplate -InstanceUrl $InstanceUrl -AccessToken $AccessToken -TemplateName $paramsTemplateName -TemplateParent $templateParent
    if ($paramsTemplateResult.errors) {
        throw "Error creating rendering parameters template: $($paramsTemplateResult.errors[0].message)"
    }
    $paramsTemplateId = $paramsTemplateResult.data.createItemTemplate.itemTemplate.templateId
    $paramsTemplateId = [Guid]::ParseExact($paramsTemplateId, "N").ToString("B").ToUpper()
    
    $result = @{
        paramsTemplateId = $paramsTemplateId
        templatePath = $templatePath
    }
    
    return $result
}


