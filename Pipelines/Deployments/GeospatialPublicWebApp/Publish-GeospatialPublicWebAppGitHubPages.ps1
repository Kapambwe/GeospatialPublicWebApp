[CmdletBinding()]
param(
    [ValidateSet('Build', 'Deploy')]
    [string]$Mode = 'Build',
    [string]$OutputDirectory = (Join-Path ([IO.Path]::GetTempPath()) 'geospatial-public-webapp-pages'),
    [string]$SiteDirectory,
    [string]$Repository = 'Kapambwe/GeospatialPublicWebApp',
    [uri]$RepositoryUrl = [uri]'https://github.com/Kapambwe/GeospatialPublicWebApp.git',
    [string]$Branch = 'gh-pages',
    [string]$PagesBasePath = '/GeospatialPublicWebApp/',
    [uri]$StaticApiBaseUrl = [uri]'https://kapambwe.github.io/Neosoft-Unified-Static-Api/api/'
)

$ErrorActionPreference = 'Stop'

function Invoke-CheckedCommand {
    param(
        [Parameter(Mandatory)][string]$FilePath,
        [Parameter(Mandatory)][string[]]$ArgumentList,
        [Parameter(Mandatory)][string]$FailureMessage
    )

    & $FilePath @ArgumentList
    if ($LASTEXITCODE -ne 0) { throw "$FailureMessage Exit code: $LASTEXITCODE" }
}

function Set-GitHubPagesBranchSource {
    param([Parameter(Mandatory)][string]$RepositoryName, [Parameter(Mandatory)][string]$PagesBranch)

    $settingsFile = Join-Path ([IO.Path]::GetTempPath()) ("geospatial-pages-settings-{0}.json" -f [guid]::NewGuid().ToString('N'))
    try {
        Set-Content -LiteralPath $settingsFile -Value (@{ build_type = 'legacy'; source = @{ branch = $PagesBranch; path = '/' } } | ConvertTo-Json -Depth 4) -Encoding utf8
        & gh api "repos/$RepositoryName/pages" --jq '.html_url' 2>$null | Out-Null
        $getStatus = $LASTEXITCODE
        if ($getStatus -eq 0) {
            Invoke-CheckedCommand -FilePath 'gh' -ArgumentList @('api', '--method', 'PUT', "repos/$RepositoryName/pages", '--input', $settingsFile) -FailureMessage 'Could not configure GitHub Pages to publish from the deployment branch.'
        }
        else {
            Invoke-CheckedCommand -FilePath 'gh' -ArgumentList @('api', '--method', 'POST', "repos/$RepositoryName/pages", '--input', $settingsFile) -FailureMessage 'Could not enable GitHub Pages for the repository.'
        }
    }
    finally {
        if (Test-Path -LiteralPath $settingsFile) { Remove-Item -LiteralPath $settingsFile -Force }
    }
}

function Publish-SiteBranch {
    param(
        [Parameter(Mandatory)][string]$BuiltSite,
        [Parameter(Mandatory)][uri]$RemoteRepository,
        [Parameter(Mandatory)][string]$PublishBranch
    )

    $tempRoot = [IO.Path]::GetFullPath([IO.Path]::GetTempPath()).TrimEnd('\') + '\'
    $clonePath = [IO.Path]::GetFullPath((Join-Path $tempRoot ("geospatial-pages-publish-{0}" -f [guid]::NewGuid().ToString('N'))))
    if (-not $clonePath.StartsWith($tempRoot, [StringComparison]::OrdinalIgnoreCase)) {
        throw "Refusing to use an unsafe temporary deployment path: $clonePath"
    }

    try {
        Invoke-CheckedCommand -FilePath 'git' -ArgumentList @('clone', '--no-checkout', $RemoteRepository.AbsoluteUri, $clonePath) -FailureMessage 'Could not clone the GeospatialPublicWebApp repository.'
        & git -C $clonePath show-ref --verify --quiet "refs/remotes/origin/$PublishBranch"
        if ($LASTEXITCODE -eq 0) {
            Invoke-CheckedCommand -FilePath 'git' -ArgumentList @('-C', $clonePath, 'checkout', '-B', $PublishBranch, "origin/$PublishBranch") -FailureMessage "Could not check out existing branch '$PublishBranch'."
        }
        else {
            Invoke-CheckedCommand -FilePath 'git' -ArgumentList @('-C', $clonePath, 'checkout', '--orphan', $PublishBranch) -FailureMessage "Could not create branch '$PublishBranch'."
        }

        Get-ChildItem -LiteralPath $clonePath -Force | Where-Object Name -ne '.git' | Remove-Item -Recurse -Force
        Get-ChildItem -LiteralPath $BuiltSite -Force | Copy-Item -Destination $clonePath -Recurse -Force
        Invoke-CheckedCommand -FilePath 'git' -ArgumentList @('-C', $clonePath, 'add', '--all') -FailureMessage 'Could not stage the published site files.'

        $changes = & git -C $clonePath status --porcelain
        if ($LASTEXITCODE -ne 0) { throw 'Could not inspect the Pages deployment branch.' }
        if (-not [string]::IsNullOrWhiteSpace(($changes -join ''))) {
            Invoke-CheckedCommand -FilePath 'git' -ArgumentList @('-C', $clonePath, 'commit', '-m', 'Publish Geospatial Public WebApp') -FailureMessage 'Could not commit the Pages deployment artifact.'
        }
        Invoke-CheckedCommand -FilePath 'git' -ArgumentList @('-C', $clonePath, 'push', 'origin', "HEAD:$PublishBranch") -FailureMessage "Could not push the Pages deployment branch '$PublishBranch'."
    }
    finally {
        if (Test-Path -LiteralPath $clonePath) {
            $resolvedClone = (Resolve-Path -LiteralPath $clonePath).Path
            if ($resolvedClone.StartsWith($tempRoot, [StringComparison]::OrdinalIgnoreCase) -and (Test-Path -LiteralPath (Join-Path $resolvedClone '.git'))) {
                Remove-Item -LiteralPath $resolvedClone -Recurse -Force
            }
        }
    }
}

$deploymentDirectory = $PSScriptRoot
if ($Mode -eq 'Build') {
    if ([string]::IsNullOrWhiteSpace($OutputDirectory)) { throw 'OutputDirectory is required in Build mode.' }
    & (Join-Path $deploymentDirectory 'Build-GeospatialPublicWebAppGitHubPages.ps1') -OutputDirectory $OutputDirectory -PagesBasePath $PagesBasePath -StaticApiBaseUrl $StaticApiBaseUrl
    if ($LASTEXITCODE -ne 0) { throw 'GitHub Pages candidate build or validation failed.' }
    return
}

if ([string]::IsNullOrWhiteSpace($SiteDirectory)) { throw 'SiteDirectory is required in Deploy mode.' }
$resolvedSite = [IO.Path]::GetFullPath($SiteDirectory)
& (Join-Path $deploymentDirectory 'Test-GeospatialPublicWebAppGitHubPages.ps1') -SiteDirectory $resolvedSite -PagesBasePath $PagesBasePath -StaticApiBaseUrl $StaticApiBaseUrl
if ($LASTEXITCODE -ne 0) { throw 'GitHub Pages candidate validation failed.' }

Set-GitHubPagesBranchSource -RepositoryName $Repository -PagesBranch $Branch
Publish-SiteBranch -BuiltSite $resolvedSite -RemoteRepository $RepositoryUrl -PublishBranch $Branch

$siteUrl = [uri]"https://$($Repository.Split('/')[0]).github.io/$($Repository.Split('/')[1])/"
$publishedRoot = $siteUrl.AbsoluteUri.TrimEnd('/')
$siteReady = $false
for ($attempt = 1; $attempt -le 24; $attempt++) {
    try {
        $response = Invoke-WebRequest -Uri "$publishedRoot/" -TimeoutSec 15
        if ($response.StatusCode -eq 200 -and $response.Content.Contains("<base href=`"$PagesBasePath`" />")) {
            $siteReady = $true
            break
        }
    }
    catch {
        Write-Host "Waiting for GitHub Pages to publish the branch (attempt $attempt of 24)."
    }
    Start-Sleep -Seconds 5
}
if (-not $siteReady) { throw "GitHub Pages did not serve the new app within two minutes: $siteUrl" }

& (Join-Path $deploymentDirectory 'Test-GeospatialPublicWebAppGitHubPages.ps1') -SiteDirectory $resolvedSite -PagesBasePath $PagesBasePath -StaticApiBaseUrl $StaticApiBaseUrl -PublishedBaseUrl $siteUrl -CheckStaticApi
if ($LASTEXITCODE -ne 0) { throw 'The site was pushed, but the deployed Pages smoke checks failed.' }
Write-Host "Published GeospatialPublicWebApp to $siteUrl"
