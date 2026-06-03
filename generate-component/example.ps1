$fields = @(
    @{ label="Title"; type="SingleLineText" },
    @{ label="SubTitle"; type="MultilineText" },
    @{ label="Body"; type="RichText" },
    @{ label="Image"; type="ImageField" },
    @{ label="Link"; type="LinkField" },
    @{ label="Boo"; type="Checkbox" }

)

$placeholders = @(
    @{ name="content"; key="content" },
    @{ name="content2"; key="content2" }
)

$otherTemplates = @(
    @{
        name  = "ListItem"
        fields = @(
            @{
                label = "Title"
                type  = "SingleLineText"
            },
            @{
                label = "Text"
                type  = "RichText"
            },
            @{
                label = "Link"
                type  = "LinkField"
            }
        )
        skipSitecore = $false
        skipNextjs   = $false
    }
)


# Import utilities
. "$PSScriptRoot\utils.ps1"

$RepoRoot = Resolve-Path "$PSScriptRoot\.."
$componentName = "article-card"
$componentPath = "$RepoRoot\renderings\expo2030riyadh\src\components\$(Format-ComponentName -Name $componentName)"

.\generate-tsx.ps1 `
    -ComponentName "article-card" `
    -WithDatasourceCheck $true `
    -Fields $fields `
    -Placeholders $placeholders `
    -OtherTemplates $otherTemplates `
    -OverwriteExisting $true `
    -OutputPath $componentPath


# .\generate-tsx.ps1 `
#     -ComponentName "article-card2" `
#     -Fields $fields `
#     -OverwriteExisting $true `
#     -OutputPath $componentPath


# .\generate-tsx.ps1 `
#     -ComponentName "article-card3" `
#     -WithDatasourceCheck $true `
#     -Fields '[{"label":"Title","type":"SingleLineText"},{"label":"Body","type":"RichText"}]' `
#     -Placeholders '[{"name":"content","key":"content"}]' `
#     -OverwriteExisting $true `
#     -OutputPath $componentPath
