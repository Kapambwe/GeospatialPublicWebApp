[CmdletBinding()]
param(
    [Parameter(Mandatory)][string]$SiteDirectory,
    [string]$PagesBasePath = '/GeospatialPublicWebApp/',
    [uri]$StaticApiBaseUrl = [uri]'https://kapambwe.github.io/Neosoft-Unified-Static-Api/api/',
    [uri]$PublishedBaseUrl,
    [switch]$CheckStaticApi
)

$ErrorActionPreference = 'Stop'
$sitePath = [IO.Path]::GetFullPath($SiteDirectory)
foreach ($relativePath in @('index.html', '404.html', '.nojekyll', '_framework\blazor.webassembly.js', '_framework\dotnet.js', 'GeospatialPublicWebApp.styles.css', 'css\geospatial.css', 'js\leafletMapInterop.js')) {
    $path = Join-Path $sitePath $relativePath
    if (-not (Test-Path -LiteralPath $path -PathType Leaf)) {
        throw "Required GitHub Pages file is missing: $relativePath"
    }
}

$index = Get-Content -LiteralPath (Join-Path $sitePath 'index.html') -Raw
if (-not $index.Contains("<base href=`"$PagesBasePath`" />")) {
    throw "Published index.html does not use the expected base path '$PagesBasePath'."
}

$appAssembly = Get-ChildItem -LiteralPath (Join-Path $sitePath '_framework') -Filter 'GeospatialPublicWebApp.*.wasm' -File | Select-Object -First 1
if (-not $appAssembly) { throw 'Published app WebAssembly assembly was not found.' }
$settingsPath = Join-Path $sitePath 'appsettings.Production.json'
if (-not (Test-Path -LiteralPath $settingsPath -PathType Leaf)) {
    throw 'Published appsettings.Production.json was not found.'
}
$settings = Get-Content -LiteralPath $settingsPath -Raw | ConvertFrom-Json
if ($settings.Gateway.BaseUrl -ne $StaticApiBaseUrl.AbsoluteUri) {
    throw "Published API base URL '$($settings.Gateway.BaseUrl)' does not match '$($StaticApiBaseUrl.AbsoluteUri)'."
}
if ($settings.Authentication.UseOidc -ne $false) {
    throw 'OIDC must be disabled for this public GitHub Pages deployment.'
}

if ($PublishedBaseUrl) {
    $publishedRoot = $PublishedBaseUrl.AbsoluteUri.TrimEnd('/')
    $response = Invoke-WebRequest -Uri "$publishedRoot/" -TimeoutSec 45
    if ($response.StatusCode -ne 200 -or -not $response.Content.Contains("<base href=`"$PagesBasePath`" />")) {
        throw "Published app shell check failed with HTTP $($response.StatusCode)."
    }

    $frameworkResponse = Invoke-WebRequest -Uri "$publishedRoot/_framework/blazor.webassembly.js" -TimeoutSec 45
    if ($frameworkResponse.StatusCode -ne 200) {
        throw "Published Blazor loader returned HTTP $($frameworkResponse.StatusCode)."
    }

    $nestedResponse = Invoke-WebRequest -Uri "$publishedRoot/water" -SkipHttpErrorCheck -TimeoutSec 45
    if ($nestedResponse.StatusCode -ne 404 -or -not $nestedResponse.Content.Contains("<base href=`"$PagesBasePath`" />")) {
        throw "Published nested route fallback did not return the Blazor app shell with the expected HTTP 404 status."
    }
}

if ($CheckStaticApi) {
    $apiRoot = $StaticApiBaseUrl.AbsoluteUri.TrimEnd('/')
    $layerResponse = Invoke-WebRequest -Uri "$apiRoot/public/geospatial/layers" -TimeoutSec 45
    $layers = @($layerResponse.Content | ConvertFrom-Json)
    if ($layerResponse.StatusCode -ne 200 -or -not ($layers | Where-Object id -eq 'water')) {
        throw "Static API layer catalogue check failed with HTTP $($layerResponse.StatusCode)."
    }
}

Write-Host "GitHub Pages candidate validated at $sitePath"
