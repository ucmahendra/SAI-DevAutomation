$fields = @(
    @{ label="Title"; type="SingleLineText" },
    @{ label="SubTitle"; type="MultilineText" },
    @{ label="Body"; type="RichText" },
    @{ label="Image"; type="ImageField" },
    @{ label="Link"; type="LinkField" },
    @{ label="Boo"; type="Checkbox" }

)

$fieldsWithValues = @(
    @{ label="Title"; type="SingleLineText"; storybookValue="'Provided Title'" },
    @{ label="SubTitle"; type="MultilineText"; storybookValue="'Provided SubTitle'" },
    @{ label="Body"; type="RichText"; storybookValue="'<p>Provided Body</p>'" },
    @{ label="Image"; type="ImageField"; storybookValue="{ src: '/src/assets/img/brand/logo-green.svg', alt: 'Provided Image' }" },
    @{ label="Link"; type="LinkField"; storybookValue="{ href: '/', text: 'Provided Link' }" },
    @{ label="Boo"; type="Checkbox"; storybookValue="false" }

)

# Import utilities
. "$PSScriptRoot\utils.ps1"

$RepoRoot = Resolve-Path "$PSScriptRoot\.."
$componentName = "article-card"
$componentPath = "$RepoRoot\renderings\expo2030riyadh\src\components\$(Format-ComponentName -Name $componentName)"


.\generate-stories.ps1 -ComponentName $componentName -Fields $fields -OverwriteExisting $true -OutputPath $componentPath

.\generate-stories.ps1 -ComponentName $componentName -Fields $fieldsWithValues -OverwriteExisting $true -OutputPath $componentPath -AR $true
