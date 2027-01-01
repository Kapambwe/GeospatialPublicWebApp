param(
    [string]$GatewayBaseUrl = $env:GEOSPATIAL_GATEWAY_BASE_URL,
    [string]$WaterBaseUrl = $env:WATER_SERVICE_BASE_URL,
    [string]$PublicationSinkHealthUrl = $env:WATER_PUBLICATION_SINK_HEALTH_URL
)

$ErrorActionPreference = 'Stop'
if ([string]::IsNullOrWhiteSpace($GatewayBaseUrl) -or [string]::IsNullOrWhiteSpace($WaterBaseUrl)) {
    throw 'Set GEOSPATIAL_GATEWAY_BASE_URL and WATER_SERVICE_BASE_URL before running live Water verification.'
}

function Get-Json([string]$Url) {
    $response = Invoke-WebRequest -Uri $Url -Method Get -Headers @{ Accept = 'application/json' } -UseBasicParsing
    if ($response.StatusCode -ne 200) { throw "Expected HTTP 200 from $Url but received $($response.StatusCode)." }
    return $response.Content | ConvertFrom-Json
}

$gateway = $GatewayBaseUrl.TrimEnd('/')
$water = $WaterBaseUrl.TrimEnd('/')
$gatewayHealth = Get-Json "$gateway/health"
$waterHealth = Get-Json "$water/health"
if ($gatewayHealth.status -ne 'ok') { throw 'Gateway health did not report ok.' }
if ($waterHealth.status -ne 'ok') { throw 'Water health did not report ok.' }

$geometry = Get-Json "$gateway/api/public/geospatial/water/geometries?page=1&pageSize=10"
if ($null -eq $geometry.items -or $geometry.pageSize -gt 500) { throw 'Gateway geometry response failed bounded pagination validation.' }
$catchments = Get-Json "$gateway/api/public/geospatial/water/catchments"
if ($null -eq $catchments) { throw 'Gateway catchment response was empty.' }
$analysisProducts = Get-Json "$gateway/api/public/geospatial/water/analysis-products"
if ($null -eq $analysisProducts) { throw 'Gateway analysis-product response was empty.' }

if (-not [string]::IsNullOrWhiteSpace($PublicationSinkHealthUrl)) {
    $sink = Get-Json $PublicationSinkHealthUrl.TrimEnd('/')
    if ($sink.status -notin @('ok', 'healthy', 'Healthy')) { throw 'Publication sink health did not report a healthy state.' }
} else {
    Write-Warning 'WATER_PUBLICATION_SINK_HEALTH_URL was not supplied; sink health was not verified.'
}

Write-Output "Water deployment verification passed: gateway=$gateway water=$water geometryItems=$($geometry.items.Count) catchments=$($catchments.Count) analysisProducts=$($analysisProducts.Count)."
