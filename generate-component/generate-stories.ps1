param(
    [Parameter(Mandatory = $true)]
    [string]$ComponentName,

    [Parameter()] $Fields = @(),

    [Parameter()] [string]$OutputPath = ".",
    [Parameter()] [bool]$OverwriteExisting,
    [Parameter()] [bool]$AR
)

# Import utilities
. "$PSScriptRoot\utils.ps1"

function Generate-ComponentStories {
    param(
        [string]$ComponentName,
        [array]$Fields,
        [bool]$AR
    )

    $fieldsCode = ""
    $hasFields = ($Fields -and $Fields.Count -gt 0)
    if ($hasFields) {
        $fieldsArgs = ""
        foreach ($field in $Fields) {
            $label = $field.label
            $type = $field.type
            $storybookValue = $field.storybookValue

            # If storybookValue is provided explicitly, use it directly
            if ($null -ne $storybookValue -and $storybookValue -ne "") {
                $fieldsArgs += "        ${label}: { value: ${storybookValue} },`n"
                continue
            }

            # Otherwise, generate a default mock value based on the field type
            switch ($type) {
                "SingleLineText" {
                    $fieldsArgs += "        ${label}: { value: 'Sample ${label}' },`n"
                }
                "MultilineText" {
                    $fieldsArgs += "        ${label}: { value: 'This is a sample multiline text for ${label}.' },`n"
                }
                "RichText" {
                    $fieldsArgs += "        ${label}: { value: '<p>Sample rich text for ${label}</p>' },`n"
                }
                "ImageField" {
                    $fieldsArgs += "        ${label}: { value: { src: '/src/assets/img/brand/logo-green.svg', alt: 'Sample ${label}' } },`n"
                }
                "LinkField" {
                    $fieldsArgs += "        ${label}: { value: { href: '/', text: 'Home' } },`n"
                }
                "Checkbox" {
                    $fieldsArgs += "        ${label}: { value: true },`n"
                }
                default {
                    $fieldsArgs += "        ${label}: { value: 'Sample value' },`n"
                }
            }
        }
        
        $fieldsArgs = $fieldsArgs.TrimEnd("`n", ",", "`r")
        $fieldsCode = @"
fields: {
$fieldsArgs
    },
"@
    }
        

    $suffix = ""
    $constName = "Default"
    $decorators = ""
    if ($AR) {
        $suffix = "AR"
        $constName = "AR"
        $decorators = @"
decorators: [
  (Story: any) => (
    <div dir="rtl">
      <Story />
    </div>
  ),
],
"@
    }

    $storyCode = @"
import type { Meta, StoryObj } from '@storybook/react';
import { Default as $ComponentName$suffix } from './$ComponentName';

const meta: Meta<typeof $ComponentName$suffix> = {
  title: 'Components/$ComponentName',
  component: $ComponentName$suffix,
  tags: ['autodocs'],
  argTypes: {
    // custom argTypes for storybook controls
  },
  $decorators
};

export default meta;
type Story = StoryObj<typeof $ComponentName$suffix>;

export const ${constName}: Story = {
  args: {
    rendering: {
      componentName: '$ComponentName',
      dataSource: '$ComponentName',
    },
    $fieldsCode
    params: { RenderingIdentifier: '$ComponentName', styles: '' }
  },
};
"@

    
    return $storyCode
}

$formatedComponentName = Format-ComponentName -Name $ComponentName -ToPascalCase $true

# Execute the function and output the Storybook file content
$result = Generate-ComponentStories -ComponentName $formatedComponentName -Fields $Fields -AR $AR



if (-not (Test-Path $OutputPath)) {
    New-Item -ItemType Directory -Force -Path $OutputPath | Out-Null
}

if ($AR) {
    $formatedComponentName += "AR"
}

$fileName = $formatedComponentName + ".stories.tsx"
$filePath = Join-Path $OutputPath $fileName

if ((Test-Path $filePath) -and (-not $OverwriteExisting)) {
    Write-Host "⚠️ File already exists: $filePath"
    Write-Host "Use -OverwriteExisting to overwrite."
    exit
}

$result | Out-File $filePath -Encoding utf8
Write-Host "`n✅ Component Stories generated: $filePath"
