<#
.SYNOPSIS
Generate Sitecore template json config file from Storybook stories.

.DESCRIPTION
This script parses the "args" object inside a *.stories.tsx / *.stories.ts/ *.stories.js file
and generates a JSON config containing:

- fields: The top-level fields
- otherTemplates: Nested reusable templates (LinkItem, ListItem, etc.)

The script supports:
- SingleLineText fields
- RichText fields
- Boolean fields
- Image fields
- Link fields
- Nested array templates via recursive parsing

--------------------------------------------------------------------------------
STORY FILE STRUCTURE REQUIREMENTS
--------------------------------------------------------------------------------

Your Storybook stories MUST follow this structure:

export const Default: Story = {
  args: {
    fields: {
      Title: { value: '...' },
      SubTitle: { value: '...' },
      Body: { value: '<p>Rich text</p>' },
      Image: { value: { src: '...', alt: '...' }},
      Link:  { value: { href: '...', text: '...' }},
      Boo:   { value: true }
    },

    params: { ... },     <-- MUST appear after "fields" (script requires this order)

    StatsItems: [
      {
        fields: {
          Title: { value: '...' },
          Text:  { value: '<p>...</p>' },
          Image: { value: { src: '...', alt: '...' }},
          Link:  { value: { href: '...', text: '...' }},
          Boo:   { value: false },
          SubItems: [
            {
              fields: {
                Title: { value: '...' },
                Text:  { value: '<p>...</p>' },
                Image: { value: { src: '...', alt: '...' } }
              }
            }
          ]
        }
      }
    ],

    ListItems: [
      {
        fields: {
          Title: { value: '...' },
          Text:  { value: '<p>...</p>' },
          ImageN: { value: { src: '...', alt: '...' } }
        }
      }
    ]
  }
};

--------------------------------------------------------------------------------
FIELD TYPE DETECTION RULES
--------------------------------------------------------------------------------

The script determines field types automatically based on the value:

1. SingleLineText
   - value is a single-line string without line breaks

2. MultilineText
   - value contains "\n" or real line breaks

3. RichText
   - value starts with "<p>" (or contains HTML tags)

4. ImageField
   - value is an object: { src: "...", alt: "..." }

5. LinkField
   - value is an object: { href: "...", text: "..." }

6. Checkbox
   - value is true / false

--------------------------------------------------------------------------------
ARRAY TEMPLATE REQUIREMENTS
--------------------------------------------------------------------------------

- Nested templates MUST use this structure:

NameOfTemplates: [
  {
    fields: {
      FieldA: { value: '...' },
      FieldB: { value: '<p>...</p>' },
      FieldC: { value: false },
    }
  },
  ...
]

- The script will convert "NameOfTemplates" → a template named "NameOfTemplate"
  Example:
    StatsItems → StatsItem
    ListItems → ListItem

- Each item MUST contain "fields" inside.

--------------------------------------------------------------------------------
RICH TEXT RULE
--------------------------------------------------------------------------------

 - A field is considered RichText if the value contains ANY HTML tags.
 - This includes block tags (<p>, <div>, <section>, etc.) and inline tags 
   (<strong>, <em>, <span>, <br />, etc.).
 - Detection is based on the following regex:
     ^\s*<p\b[\s\S]*</p>\s*$|<[^>]+>
 - Example RichText values:
       '<p>Paragraph text</p>'
       '<strong>Bold text</strong>'
       'Some text<br/>Next line'
 - If the value has HTML tags → RichText

--------------------------------------------------------------------------------
IMPORTANT ORDER REQUIREMENT
--------------------------------------------------------------------------------

Inside args:
  "fields" MUST appear BEFORE "params".

Example:

args: {
  fields: { ... },
  params: { ... }    <-- must follow fields
  ...
}

The script relies on this order to distinguish top-level fields correctly.

--------------------------------------------------------------------------------
END OF SPECIFICATION
--------------------------------------------------------------------------------
#>


param(
    [Parameter(Mandatory=$true)]
    [string]$StoriesFile,

    [Parameter(Mandatory=$false)]
    [string]$OutputFile,

    [Parameter(Mandatory=$false)]
    [bool]$IncludeValue=$false
)

# =====================================================================
#  JSON writer with NO escaping of quotes (\u0027 etc.)
# =====================================================================
function ConvertTo-JsonNoEscape {
    param([Parameter(ValueFromPipeline)]$InputObject, [int]$Depth = 20)

    $json = $InputObject | ConvertTo-Json -Depth $Depth

    # Remove Unicode escaping
    $json = $json -replace "\\u0027","'"
    $json = $json -replace "\\u0022",'\"'
    $json = $json -replace "\\u003c","<"
    $json = $json -replace "\\u003e",">"

    return $json
}

# =====================================================================
# Field Type detection
# =====================================================================
function Get-FieldType {
    param($value)

    $trimmed = $value.Trim()

    # RichText
    if ($trimmed -match "^\s*<p\b[\s\S]*</p>\s*$|<[^>]+>") {
        return "RichText"
    }

    # ImageField
    if ($trimmed -match "src\s*:" -and $trimmed -match "alt\s*:") {
        return "ImageField"
    }

    # LinkField
    if ($trimmed -match "href\s*:" -and $trimmed -match "text\s*:") {
        return "LinkField"
    }

    # Checkbox
    if ($trimmed -eq "true" -or $trimmed -eq "false") {
        return "Checkbox"
    }

    # Multiline Text
    if ($trimmed -match "\r?\n") {
        return "MultilineText"
    }
    
    return "SingleLineText"
}



function Parse-NormalFields {
    param(
        [string]$block
    )

    $fields = @()

    # ------------------------------------------------------------------
    # Step 1: Remove all array blocks (e.g. StatsItems: [ { fields: {...} }, ... ])
    # This uses a balanced-bracket regex to safely remove nested [...] sections.
    # ------------------------------------------------------------------
    $arrayRegex = "(?<name>[A-Za-z0-9_]+\s*:\s*)\[(?<content>(?:[^\[\]]|\[(?<depth>)|\](?<-depth>))*(?(depth)(?!)))\]"
    $sanitized = [regex]::Replace($block, $arrayRegex, { param($m) '' } )

    # ------------------------------------------------------------------
    # Step 2: Match field entries in the sanitized block.
    # Value can be:
    #  - single-quoted string '...'
    #  - double-quoted string "..."
    #  - object { ... }
    #  - or a bare token (true/false/number/etc.)
    # The regex below captures the name and the value text.
    # ------------------------------------------------------------------
    $fieldRegex = "(?<name>[A-Za-z0-9_]+)\s*:\s*{?\s*value\s*:\s*(?<value>(?:'[^']*'|`"[^`"]*`"|{(?:[^{}]|{[^}]*})*}|[^,}\r\n]+))\s*}?"

    foreach ($m in [regex]::Matches($sanitized, $fieldRegex)) {
        $name  = $m.Groups["name"].Value
        $value = $m.Groups["value"].Value.Trim()

        $value = $value -replace "\r?\n", ""

        # push field object
        $field = @{
            label = $name
            type  = (Get-FieldType $value)
        }

        if ($IncludeValue) {
            $field.storybookValue = $value
        }

        $fields += $field

    }

    return $fields
}



function Parse-TemplateArrayRecursive {
    param(
        [string]$arrayName,
        [string]$arrayBody
    )

    $templates = @()

    # Balanced-brace regex to find the first fields { ... } block inside the array body
    $fieldsRegex = 'fields\s*:\s*{(?<body>(?:[^{}]|{(?<depth>)|}(?<-depth>))*(?(depth)(?!)))}'

    $firstMatch = [regex]::Match($arrayBody, $fieldsRegex)
    if ($firstMatch.Success) {
        $innerBody = $firstMatch.Groups['body'].Value

        # Parse normal fields inside this template (Parse-NormalFields already strips nested arrays)
        $parsedFields = Parse-NormalFields $innerBody
    }
    else {
        # no fields block found, empty fields
        $parsedFields = @()
    }

    # Find nested arrays anywhere inside this arrayBody (not only inside the first object's fields)
    $arrayRegex = '(?<name>[A-Za-z0-9_]+)\s*:\s*\[(?<content>(?:[^\[\]]|\[(?<depth>)|\](?<-depth>))*(?(depth)(?!)))\]'

    $nestedTemplates = @()
    foreach ($m in [regex]::Matches($arrayBody, $arrayRegex)) {
        $nestedName = $m.Groups['name'].Value
        $nestedBody = $m.Groups['content'].Value

        $nestedTemplates += Parse-TemplateArrayRecursive -arrayName $nestedName -arrayBody $nestedBody
    }

    # Build current template entry — fields must be an ARRAY (parsedFields is already an array)
    if ($parsedFields.Count -gt 0) {
        $currentTemplate = @{
            name = ($arrayName -replace "s$", "")
            fields = $parsedFields
            skipSitecore = $false
            skipNextjs = $false
        }
    }
    else {
        $currentTemplate = @{
            name = ($arrayName -replace "s$", "")
            skipSitecore = $false
            skipNextjs = $false
        }
    }


    # Return current + nested templates
    return @($currentTemplate) + $nestedTemplates
}


# =====================================================================
# Main stories parsing
# =====================================================================
function Parse-Stories {
    param($content)

    $fieldsBlock = [regex]::Match(
        $content,
        "fields\s*:\s*{(?<body>[\s\S]*?)},\s*params"
    ).Groups["body"].Value

    $topFields = Parse-NormalFields $fieldsBlock

    # Parse top-level arrays (StatsItems, ListItems)
    $otherTemplates = @()

    $arrayMatches = [regex]::Matches(
        $fieldsBlock,
        "(?<name>[A-Za-z0-9_]+)\s*:\s*\[(?<content>(?:[^\[\]]|\[(?<d>)|\](?<-d>))*(?(d)(?!)))\]"
    )

    foreach ($m in $arrayMatches) {
        $arrayName = $m.Groups["name"].Value
        $arrayBody = $m.Groups["content"].Value

        $otherTemplates += Parse-TemplateArrayRecursive -arrayName $arrayName -arrayBody $arrayBody
    }

    if ($topFields.Count -gt 0) {
        return @{
            fields = $topFields
            otherTemplates = $otherTemplates
        }
    }
    return @{
        otherTemplates = $otherTemplates
    }
}

# =====================================================================
# CLI Execution
# =====================================================================

if (!(Test-Path $StoriesFile)) {
    Write-Error "❌ File not found: $StoriesFile"
    exit 1
}

$content = Get-Content $StoriesFile -Raw
$result = Parse-Stories $content

$json = ConvertTo-JsonNoEscape $result -Depth 40

if ($OutputFile) {
    $json | Out-File -Encoding utf8 $OutputFile
    Write-Host "✅ Output saved to: $OutputFile"
} else {
    Write-Output $json
}
