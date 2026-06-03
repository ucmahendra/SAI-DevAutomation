param(
    [Parameter(Mandatory)] [string]$ComponentName,
    [Parameter()] [bool]$WithDatasourceCheck,
    [Parameter()] $Fields = @(),
    [Parameter()] $Placeholders = @(),
    [Parameter()] $OtherTemplates = @(),
    [Parameter()] [string]$OutputPath = ".",
    [Parameter()] [bool]$OverwriteExisting
)

# --- Helper: Convert JSON string inputs to PowerShell objects if needed ---
function Convert-ToObjectIfJson {
    param([object]$InputValue)

    if ($InputValue -is [string]) {
        try {
            return $InputValue | ConvertFrom-Json -ErrorAction Stop
        } catch {
            Write-Host "⚠️  Could not parse JSON input, treating as string: $InputValue"
            return $InputValue
        }
    }
    return $InputValue
}

# Convert string inputs if needed
$Fields = Convert-ToObjectIfJson $Fields
$Placeholders = Convert-ToObjectIfJson $Placeholders
$OtherTemplates = Convert-ToObjectIfJson $OtherTemplates
if ($Fields) { $Fields = $Fields -as [array] }
if ($Placeholders) { $Placeholders = $Placeholders -as [array] }
if ($OtherTemplates) { $OtherTemplates = $OtherTemplates -as [array] }


# Import utilities
. "$PSScriptRoot\utils.ps1"

function Generate-ComponentCode {
    param ([hashtable]$Params)

    $componentName = $Params.componentName
    $withDatasourceCheck = $Params.withDatasourceCheck
    $fields = $Params.fields
    $placeholders = $Params.placeholders
    $otherTemplates = $Params.otherTemplates

    $hasPlaceholders = ($placeholders.Count -gt 0)

    $codeName = Format-ComponentName -Name $componentName -ToPascalCase $true
    $propsTypeName = "$codeName`Props"

    
    if ($withDatasourceCheck) {
        $returnSnippet = @"
export const Default = withDatasourceCheck()<$propsTypeName>($codeName`Component);
"@
        $withDatasourceCheckImport = ", withDatasourceCheck"
    } else {
        $returnSnippet = "export const Default = $codeName`Component;"
        $withDatasourceCheckImport = ""
    }

    $fieldsTypesImports = @()
    $fieldsImports = @()
    $interfaces = @()

    foreach ($field in $fields) {
        switch ($field.type) {
            "SingleLineText" { 
                if (-not ($fieldsTypesImports -contains "TextField")) { $fieldsTypesImports += "TextField" }
                if (-not ($fieldsImports -contains "Text")) { $fieldsImports += "Text" }
            }
            "MultilineText" {
                if (-not ($fieldsTypesImports -contains "TextField")) { $fieldsTypesImports += "TextField" }
                if (-not ($fieldsImports -contains "Text")) { $fieldsImports += "Text" }
            }
            "RichText" {
                if (-not ($fieldsTypesImports -contains "RichTextField")) { $fieldsTypesImports += "RichTextField" }
                if (-not ($fieldsImports -contains "RichText")) { $fieldsImports += "RichText" }
            }
            "ImageField" {
                if (-not ($fieldsTypesImports -contains "ImageField")) { $fieldsTypesImports += "ImageField" }
                if (-not ($fieldsImports -contains "NextImage")) { $fieldsImports += "NextImage" }
            }
            "LinkField" {
                if (-not ($fieldsTypesImports -contains "LinkField")) { $fieldsTypesImports += "LinkField" }
                if (-not ($fieldsImports -contains "Link")) { $fieldsImports += "Link" }
            }
            "Checkbox" {
                if (-not ($fieldsTypesImports -contains "Field")) { $fieldsTypesImports += "Field" }
            }
        }
    }

    if ($otherTemplates -and $otherTemplates.Count -gt 0) {
        foreach ($otherTemplate in $otherTemplates) {
            if (-not $otherTemplate.skipNextjs) {
                foreach ($field in $otherTemplate.fields) {
                    switch ($field.type) {
                        "SingleLineText" { 
                            if (-not ($fieldsTypesImports -contains "TextField")) { $fieldsTypesImports += "TextField" }
                            if (-not ($fieldsImports -contains "Text")) { $fieldsImports += "Text" }
                        }
                        "MultilineText" {
                            if (-not ($fieldsTypesImports -contains "TextField")) { $fieldsTypesImports += "TextField" }
                            if (-not ($fieldsImports -contains "Text")) { $fieldsImports += "Text" }
                        }
                        "RichText" {
                            if (-not ($fieldsTypesImports -contains "RichTextField")) { $fieldsTypesImports += "RichTextField" }
                            if (-not ($fieldsImports -contains "RichText")) { $fieldsImports += "RichText" }
                        }
                        "ImageField" {
                            if (-not ($fieldsTypesImports -contains "ImageField")) { $fieldsTypesImports += "ImageField" }
                            if (-not ($fieldsImports -contains "NextImage")) { $fieldsImports += "NextImage" }
                        }
                        "LinkField" {
                            if (-not ($fieldsTypesImports -contains "LinkField")) { $fieldsTypesImports += "LinkField" }
                            if (-not ($fieldsImports -contains "Link")) { $fieldsImports += "Link" }
                        }
                        "Checkbox" {
                            if (-not ($fieldsTypesImports -contains "Field")) { $fieldsTypesImports += "Field" }
                        }
                    }
                }

                $otInterfaceFields = ($otherTemplate.fields | ForEach-Object {
                    $f = $_
                    switch ($f.type) {
                        "SingleLineText" { "$($f.label): TextField;" }
                        "MultilineText"  { "$($f.label): TextField;" }
                        "RichText"       { "$($f.label): RichTextField;" }
                        "Checkbox"       { "$($f.label): Field<boolean>;" }
                        default          { "$($f.label): $($f.type);" }
                    }
                }) -join "`n    "
                
                if ($otherTemplate.fields -and $otherTemplate.fields.Count -gt 0) {
                    $interfaces += @"
interface $($otherTemplate.name) {
  fields: {
    $otInterfaceFields
  };
}
"@
                }

            }
        }
    }

    if ($hasPlaceholders -and -not ($fieldsTypesImports -contains "Placeholder")) {
        $fieldsTypesImports += "Placeholder"
    }

    $typesImports = ($fieldsTypesImports -join ", ")
    if ($fieldsTypesImports.Count) { $typesImports += ", " }
    $fieldImports = ($fieldsImports -join ", ")
    if ($fieldsImports.Count) { $fieldImports += ", " }

    $interfaceFieldsCode = ""
    $typeCode = @"
type $propsTypeName = ComponentProps;
"@


    $hasFields = ($fields -and $fields.Count -gt 0)
    if ($hasFields) {
        $interfaceFields = ($fields | ForEach-Object {
            $f = $_
            switch ($f.type) {
                "SingleLineText" { "$($f.label): TextField;" }
                "MultilineText"  { "$($f.label): TextField;" }
                "RichText"       { "$($f.label): RichTextField;" }
                "Checkbox"       { "$($f.label): Field<boolean>;" }
                default          { "$($f.label): $($f.type);" }
            }
        }) -join "`n    "
        $interfaceFieldsCode = @"
interface Fields {
    $interfaceFields
}
"@
        $typeCode = @"
type $propsTypeName = ComponentProps & {
    fields: Fields;
};
"@
    }

    $interfacesCode = ($interfaces -join "`n    ")

    $fieldsMarkup = ($fields | ForEach-Object {
        $f = $_
        switch ($f.type) {
            "SingleLineText" { "<Text field={fields.$($f.label)} />" }
            "MultilineText"  { "<Text field={fields.$($f.label)} />" }
            "RichText"       { "<RichText field={fields.$($f.label)} />" }
            "ImageField"     { "<NextImage field={fields.$($f.label)} fill />" }
            "LinkField"      { "<Link field={fields.$($f.label)} />" }
            "Checkbox"       { "{fields.$($f.label).value}" }
            default          { "" }
        }
    }) -join "`n            "

    $placeholderMarkup = ""
    if ($hasPlaceholders) {
        $placeholderMarkup = ($placeholders | ForEach-Object {
            "<Placeholder name=`"$($_.key)`" rendering={rendering} />"
        }) -join "`n            "
    }

    $rootClass = '`component ${params.styles}`'

$tsxCode = @"
import { $typesImports$fieldImports`useSitecore$withDatasourceCheckImport } from '@sitecore-content-sdk/nextjs';
import { ComponentProps } from 'lib/component-props';

$interfaceFieldsCode

$interfacesCode

$typeCode

const $codeName`Component = ({ $(if ($hasFields) { "fields, " } else { "" })params$(
        if ($hasPlaceholders) { ", rendering" } else { "" }
    ) }: $propsTypeName) => {
    const id = params.RenderingIdentifier;
    return (
        <div className={$rootClass} id={id ? id : undefined}>
            $fieldsMarkup
            $placeholderMarkup
        </div>
    );
};
$returnSnippet
"@
    return $tsxCode
}

# --- Main execution ---

$componentData = @{
    componentName = $ComponentName
    withDatasourceCheck = $WithDatasourceCheck
    fields = $Fields
    placeholders = $Placeholders
    otherTemplates = $OtherTemplates
}

$tsxCode = Generate-ComponentCode -Params $componentData

if (-not (Test-Path $OutputPath)) {
    New-Item -ItemType Directory -Force -Path $OutputPath | Out-Null
}

$fileName = (Format-ComponentName -Name $ComponentName -ToPascalCase $true) + ".tsx"
$filePath = Join-Path $OutputPath $fileName

if ((Test-Path $filePath) -and (-not $OverwriteExisting)) {
    Write-Host "⚠️ File already exists: $filePath"
    Write-Host "Use -OverwriteExisting to overwrite."
    exit
}

$tsxCode | Out-File $filePath -Encoding utf8
Write-Host "`n✅ Component generated: $filePath"
