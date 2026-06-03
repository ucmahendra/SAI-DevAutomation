param(
    [Parameter(Mandatory = $true)]
    [string]$ModuleName,

    [Parameter(Mandatory = $true)]
    [string]$ModulePath,

    [Parameter()]
    [bool]$IncludePlaceholders,

    [Parameter()]
    [bool]$UseDev
)

# Import utilities
. "$PSScriptRoot\utils.ps1"

if (-not (Test-Path $ModulePath)) {
    New-Item -ItemType Directory -Force -Path $ModulePath | Out-Null
}

$moduleName = Format-ComponentName -Name $ModuleName
$moduleFileName = $moduleName + ".module.json"
$moduleFilePath = Join-Path $ModulePath $moduleFileName

if (-not (Test-Path $moduleFilePath)) {
    $placeholdersContent = ""
    if ($IncludePlaceholders) {
        $placeholdersContent = @"
{
                "name": "placeholders",
                "path": "/sitecore/layout/Placeholder Settings/Feature/$moduleName"
            },
"@
    }

    $moduleContent = @"
{
    "`$schema": "../../../../.sitecore/schemas/ModuleFile.schema.json",
    "namespace": "Feature.$moduleName",
    "items": {
        "includes": [
            $placeholdersContent
            {
                "name": "templates",
                "path": "/sitecore/templates/Feature/$moduleName"
            },
            {
                "name": "renderings",
                "path": "/sitecore/layout/Renderings/Feature/$moduleName"
            }
        ]
    }
}
"@
    
    Write-Host "Generating module config file..."
    $moduleContent | Out-File $moduleFilePath -Encoding utf8
}

Write-Host "Pulling items..." -ForegroundColor Green
if ($UseDev) {
    dotnet sitecore ser pull -i "Feature.$moduleName" -n expo2030Riyadh_Dev
} else {
    dotnet sitecore ser pull -i "Feature.$moduleName"
}
Write-Host "`n✅ Pull operation completed."
