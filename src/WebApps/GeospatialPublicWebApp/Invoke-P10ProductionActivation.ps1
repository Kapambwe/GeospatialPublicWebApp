[CmdletBinding(SupportsShouldProcess)]
param(
    [Parameter(Mandatory)] [string] $GovernmentIntelligenceBaseUrl,
    [Parameter(Mandatory)] [string] $GatewayBaseUrl,
    [Parameter(Mandatory)] [string] $PublisherToken,
    [string] $AuthoritativeDatasetDirectory,
    [string] $PmTilesManifestPath,
    [switch] $VerifyOnly
)

$ErrorActionPreference = 'Stop'
$base = $GovernmentIntelligenceBaseUrl.TrimEnd('/')
$gateway = $GatewayBaseUrl.TrimEnd('/')
$headers = @{ Authorization = "Bearer $PublisherToken" }

function Invoke-JsonPost([string] $Uri, [object] $Body) {
    $json = $Body | ConvertTo-Json -Depth 20
    return Invoke-RestMethod -Method Post -Uri $Uri -Headers $headers -ContentType 'application/json' -Body $json
}

if (-not $VerifyOnly -and [string]::IsNullOrWhiteSpace($AuthoritativeDatasetDirectory) -and [string]::IsNullOrWhiteSpace($PmTilesManifestPath)) {
    throw 'Activation requires an authoritative dataset directory or PMTiles manifest. Use -VerifyOnly for validation only.'
}

if (-not $VerifyOnly -and $AuthoritativeDatasetDirectory) {
    Get-ChildItem -LiteralPath $AuthoritativeDatasetDirectory -Filter '*.json' -File | ForEach-Object {
        $payload = Get-Content -LiteralPath $_.FullName -Raw | ConvertFrom-Json
        if (-not $payload.layerId -or -not $payload.features) { throw "Dataset must contain layerId and features: $($_.Name)" }
        if ($PSCmdlet.ShouldProcess($_.Name, 'Register authoritative dataset features')) {
            Invoke-JsonPost "$base/api/internal/geospatial/authoritative-datasets/$($payload.layerId)/features" $payload | Out-Null
        }
    }
}

if (-not $VerifyOnly -and $PmTilesManifestPath) {
    $manifest = Get-Content -LiteralPath $PmTilesManifestPath -Raw | ConvertFrom-Json
    foreach ($tile in @($manifest)) {
        if ($tile.publicUrl -notmatch '^https://') { throw "PMTiles URL must be HTTPS: $($tile.layerId)" }
        if ($tile.runtimeUrl -notmatch '^https://') { throw "PMTiles runtime URL must be HTTPS: $($tile.layerId)" }
        if ($tile.contentSha256 -notmatch '^[0-9a-fA-F]{64}$') { throw "Invalid PMTiles SHA-256: $($tile.layerId)" }
        if ($PSCmdlet.ShouldProcess($tile.layerId, 'Register PMTiles publication')) {
            Invoke-JsonPost "$base/api/internal/geospatial/pmtiles" $tile | Out-Null
        }
    }
}

$health = Invoke-RestMethod -Method Get -Uri "$base/api/internal/geospatial/operations/health" -Headers $headers
if ($health.status -notin @('healthy', 'degraded')) { throw "Unexpected operations health status: $($health.status)" }

$public = Invoke-RestMethod -Method Get -Uri "$gateway/api/public/geospatial/landscape-analysis/quality"
if (-not $public) { throw 'Gateway public quality endpoint returned no response.' }

$layers = Invoke-RestMethod -Method Get -Uri "$gateway/api/public/geospatial/landscape-analysis/layers"
if ($null -eq $layers) { throw 'Gateway public layers endpoint returned no response.' }

[pscustomobject]@{
    OperationsHealth = $health.status
    PublicQualityVerified = $true
    PublicLayersVerified = $true
    DatasetActivation = (-not $VerifyOnly)
    PmTilesActivation = (-not $VerifyOnly -and [bool]$PmTilesManifestPath)
} | ConvertTo-Json
