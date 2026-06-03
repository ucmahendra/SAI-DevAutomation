# ===============================
# Helper: Convert name to PascalCase
# ===============================
function Format-ComponentName {
    param([string]$Name, [bool]$ToPascalCase = $true)

    if (-not $ToPascalCase) {
        return $Name
    }

    if ($Name -notmatch '[-\s]') {
        return $Name.Substring(0,1).ToUpper() + $Name.Substring(1)
    } else {
        return ($Name -split '[-\s]' | ForEach-Object {
            $_.Substring(0,1).ToUpper() + $_.Substring(1).ToLower()
        }) -join ''
    }
}

# ===============================
# Function: Invoke GraphQL Query
# ===============================
function Invoke-GraphQLQuery {
    param(
        [string]$InstanceUrl,
        [string]$AccessToken,
        [string]$Query
    )

    $headers = @{
        "Content-Type" = "application/json"
        "Authorization" = "Bearer $AccessToken"
        "X-GQL-Token"   = "$AccessToken"
    }

    $body = @{ query = $Query } | ConvertTo-Json -Depth 5
    try {
        $response = Invoke-RestMethod "$InstanceUrl/sitecore/api/authoring/graphql/v1" -Method 'Post' -Headers $headers -Body $body
    
    }
    catch {
        Write-Host "❌ HTTP request failed: $($_.Exception)"
    }

    return $response
}
