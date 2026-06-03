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

$RepoRoot = Resolve-Path "$PSScriptRoot\.."
$userJson = Get-Content "$RepoRoot\.sitecore\user.json" | ConvertFrom-Json
$xmCloudHost = $userJson.endpoints.default.host
$accessToken = $userJson.endpoints.xmCloud.accessToken


.\deploy-items.ps1 `
  -InstanceUrl $xmCloudHost `
  -AccessToken $accessToken `
  -TemplateName "article-card" `
  -TemplateFolderParent "{8F343079-3CC5-4EF7-BC27-32ADDB46F45E}" `
  -RenderingFolderParent "{DA61AD50-8FDB-4252-A68F-B4470B1C9FE8}" `
  -PlaceholderFolderParent "{1B59149D-7ED3-4D58-86A9-32EDED8C0368}" `
  -WithDatasourceCheck $true `
  -Fields $fields `
  -Placeholders $placeholders `
  -OtherTemplates $otherTemplates
