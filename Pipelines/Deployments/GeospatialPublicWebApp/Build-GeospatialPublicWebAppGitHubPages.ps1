[CmdletBinding()]
param(
    [Parameter(Mandatory)][string]$OutputDirectory,
    [string]$PagesBasePath = '/GeospatialPublicWebApp/',
    [uri]$StaticApiBaseUrl = [uri]'https://kapambwe.github.io/Neosoft-Unified-Static-Api/api/'
)

$ErrorActionPreference = 'Stop'
$repositoryRoot = [IO.Path]::GetFullPath((Join-Path $PSScriptRoot '..\..\..'))
$projectPath = Join-Path $repositoryRoot 'src\WebApps\GeospatialPublicWebApp\GeospatialPublicWebApp.csproj'
$outputRoot = [IO.Path]::GetFullPath($OutputDirectory)
$sitePath = Join-Path $outputRoot 'site'
$publishPath = Join-Path $outputRoot 'publish'

function Invoke-CheckedCommand {
    param(
        [Parameter(Mandatory)][string]$FilePath,
        [Parameter(Mandatory)][string[]]$ArgumentList
    )

    & $FilePath @ArgumentList
    if ($LASTEXITCODE -ne 0) {
        throw "Command failed with exit code $LASTEXITCODE`: $FilePath $($ArgumentList -join ' ')"
    }
}

if (-not (Test-Path -LiteralPath $projectPath -PathType Leaf)) {
    throw "Geospatial Public WebApp project was not found: $projectPath"
}
if (-not $PagesBasePath.StartsWith('/') -or -not $PagesBasePath.EndsWith('/')) {
    throw "PagesBasePath must start and end with '/'. Received '$PagesBasePath'."
}
if (-not $StaticApiBaseUrl.IsAbsoluteUri -or $StaticApiBaseUrl.Scheme -ne 'https' -or -not $StaticApiBaseUrl.AbsolutePath.EndsWith('/api/')) {
    throw 'StaticApiBaseUrl must be an HTTPS URL ending in /api/. '
}
if (Test-Path -LiteralPath $outputRoot) {
    throw "Candidate output already exists. Use a new path: $outputRoot"
}

New-Item -ItemType Directory -Path $outputRoot -Force | Out-Null
Invoke-CheckedCommand -FilePath 'dotnet' -ArgumentList @(
    'publish', $projectPath,
    '--configuration', 'Release',
    '--output', $publishPath,
    '--property:UseAppHost=false'
)

$publishedWwwroot = Join-Path $publishPath 'wwwroot'
if (-not (Test-Path -LiteralPath $publishedWwwroot -PathType Container)) {
    throw "Blazor publish did not produce its static wwwroot directory: $publishedWwwroot"
}
New-Item -ItemType Directory -Path $sitePath -Force | Out-Null
Get-ChildItem -LiteralPath $publishedWwwroot -Force | Copy-Item -Destination $sitePath -Recurse -Force

$indexPath = Join-Path $sitePath 'index.html'
if (-not (Test-Path -LiteralPath $indexPath -PathType Leaf)) {
    throw "Blazor publish did not produce index.html: $indexPath"
}
$index = Get-Content -LiteralPath $indexPath -Raw
$basePattern = '<base\s+href="[^"]*"\s*/>'
if (-not [regex]::IsMatch($index, $basePattern)) {
    throw 'Published index.html does not contain a replaceable base href element.'
}
$index = [regex]::Replace($index, $basePattern, "<base href=`"$PagesBasePath`" />", 1)
Set-Content -LiteralPath $indexPath -Value $index -Encoding utf8
foreach ($compressedPath in @("$indexPath.br", "$indexPath.gz")) {
    if (Test-Path -LiteralPath $compressedPath) { Remove-Item -LiteralPath $compressedPath -Force }
}

# GitHub Pages serves 404.html for deep Blazor routes. The browser retains the
# requested path, and the configured base href points asset loading at the app.
Copy-Item -LiteralPath $indexPath -Destination (Join-Path $sitePath '404.html') -Force
(Join-Path $sitePath '.nojekyll') | ForEach-Object { Set-Content -LiteralPath $_ -Value '' -Encoding utf8 }
(Join-Path $sitePath 'robots.txt') | ForEach-Object { Set-Content -LiteralPath $_ -Value "User-agent: *`nDisallow: /`n" -Encoding utf8 }

$productionSettingsPath = Join-Path $sitePath 'wwwroot\appsettings.Production.json'
if (-not (Test-Path -LiteralPath $productionSettingsPath -PathType Leaf)) {
    $productionSettingsPath = Join-Path $sitePath 'appsettings.Production.json'
}
if (-not (Test-Path -LiteralPath $productionSettingsPath -PathType Leaf)) {
    throw 'Published appsettings.Production.json was not found.'
}
$productionSettings = Get-Content -LiteralPath $productionSettingsPath -Raw | ConvertFrom-Json -AsHashtable
if (-not $productionSettings.Contains('Gateway')) { $productionSettings.Gateway = @{} }
$productionSettings.Gateway.BaseUrl = $StaticApiBaseUrl.AbsoluteUri
$productionSettings.Authentication = @{ UseOidc = $false }
Set-Content -LiteralPath $productionSettingsPath -Value ($productionSettings | ConvertTo-Json -Depth 32) -Encoding utf8
foreach ($compressedPath in @("$productionSettingsPath.br", "$productionSettingsPath.gz")) {
    if (Test-Path -LiteralPath $compressedPath) { Remove-Item -LiteralPath $compressedPath -Force }
}

& (Join-Path $PSScriptRoot 'Test-GeospatialPublicWebAppGitHubPages.ps1') -SiteDirectory $sitePath -PagesBasePath $PagesBasePath -StaticApiBaseUrl $StaticApiBaseUrl
Write-Host "Built GitHub Pages candidate: $sitePath"
