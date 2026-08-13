<#
.SYNOPSIS
    Parses a Figma JSON export and converts it to a Sitecore component schema JSON.
#>

param(
    [Parameter(Mandatory = $true)] [string]$FigmaJsonPath,
    [Parameter(Mandatory = $true)] [string]$ComponentName,
    [Parameter()] [string]$OutputPath
)

$ErrorActionPreference = "Stop"

if (-not (Test-Path $FigmaJsonPath)) {
    throw "Figma JSON file not found at $FigmaJsonPath"
}

$figmaContent = Get-Content -Path $FigmaJsonPath -Raw | ConvertFrom-Json

$fields = @()
$placeholders = @()
$otherTemplates = @()

function Get-FieldType {
    param([string]$label, [string]$nodeType, [string]$characters)

    $lname = $label.ToLower()
    if ($lname -match "image|img|photo|picture|logo|banner" -or $nodeType -eq "IMAGE") {
        return "ImageField"
    }
    elseif ($lname -match "body|desc|description|content|copy|text" -or ($nodeType -eq "TEXT" -and $characters -match "\n")) {
        return "RichText"
    }
    elseif ($lname -match "link|cta|button|url|href") {
        return "LinkField"
    }
    elseif ($lname -match "checkbox|boo|flag|toggle|switch|is") {
        return "Checkbox"
    }
    elseif ($lname -match "subtitle|subheading|caption") {
        return "MultilineText"
    }
    else {
        return "SingleLineText"
    }
}

function Get-StorybookValue {
    param([string]$type, [string]$label, [string]$characters)

    switch ($type) {
        "ImageField" {
            return "{ src: '/src/assets/img/placeholder.svg', alt: '$label' }"
        }
        "LinkField" {
            return "{ href: '#', text: '$label' }"
        }
        "RichText" {
            if ($characters) {
                $cleanText = $characters.Replace("'", "\'").Replace("`n", "<br/>")
                return "'<p>$cleanText</p>'"
            }
            return "'<p>Sample $label content</p>'"
        }
        "Checkbox" {
            return "true"
        }
        Default {
            if ($characters) {
                $cleanText = $characters.Replace("'", "\'")
                return "'$cleanText'"
            }
            return "'Sample $label'"
        }
    }
}

# Inspect Figma Document Children / Components
$nodesToProcess = @()

if ($figmaContent.components -and $figmaContent.components.Count -gt 0) {
    $firstComp = $figmaContent.components[0]
    if ($firstComp.children) {
        $nodesToProcess = $firstComp.children
    }
} elseif ($figmaContent.document -and $figmaContent.document.children) {
    $queue = [System.Collections.Queue]::new()
    foreach ($child in $figmaContent.document.children) { $queue.Enqueue($child) }

    while ($queue.Count -gt 0) {
        $node = $queue.Dequeue()
        if ($node.name -eq $ComponentName -or $node.type -eq "COMPONENT" -or $node.type -eq "FRAME") {
            if ($node.children) {
                $nodesToProcess = $node.children
                break
            }
        }
        if ($node.children) {
            foreach ($c in $node.children) { $queue.Enqueue($c) }
        }
    }

    if ($nodesToProcess.Count -eq 0 -and $figmaContent.document.children.Count -gt 0) {
        $nodesToProcess = $figmaContent.document.children
    }
}

foreach ($node in $nodesToProcess) {
    $label = if ($node.name) { $node.name } else { "Field" }
    $nodeType = if ($node.type) { $node.type } else { "" }
    $characters = if ($node.characters) { $node.characters } else { "" }

    # Check for placeholder frames
    if ($label.ToLower() -match "placeholder|container|slot") {
        $keyName = $label.ToLower() -replace "[^a-z0-9]", ""
        $placeholders += @{
            name = $label
            key = $keyName
        }
        continue
    }

    $fieldType = Get-FieldType -label $label -nodeType $nodeType -characters $characters
    $sbVal = Get-StorybookValue -type $fieldType -label $label -characters $characters

    $fields += @{
        label = $label
        type = $fieldType
        storybookValue = $sbVal
    }
}

# Fallback field if none extracted
if ($fields.Count -eq 0) {
    $fields += @{
        label = "Title"
        type = "SingleLineText"
        storybookValue = "'Sample Title'"
    }
}

$outputSchema = [ordered]@{
    fields = $fields
    placeholders = $placeholders
    otherTemplates = $otherTemplates
}

$jsonOutput = $outputSchema | ConvertTo-Json -Depth 5

if ($OutputPath) {
    $jsonOutput | Out-File -FilePath $OutputPath -Encoding utf8
    Write-Host "✅ Generated Figma component config JSON at: $OutputPath"
}

return $jsonOutput
