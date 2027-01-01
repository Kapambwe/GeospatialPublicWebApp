# Geospatial Public WebApp deployment

This project builds the Blazor WebAssembly app for the GitHub Pages project site `https://kapambwe.github.io/GeospatialPublicWebApp/` and publishes the static output to the repository's `gh-pages` branch. The app uses the Neosoft Unified Static API for its test deployment.

The deployment build sets the Blazor base path to `/GeospatialPublicWebApp/`, writes the static API URL into the published `appsettings.Production.json`, disables OIDC for this public viewer, and writes `404.html` so direct navigation to Blazor routes can load the client app.

## Build a candidate

Requirements are .NET SDK 11, Git, and PowerShell 7.

```powershell
$candidate = Join-Path $env:TEMP 'geospatial-public-webapp-pages-candidate'
& .\Pipelines\Deployments\GeospatialPublicWebApp\Publish-GeospatialPublicWebAppGitHubPages.ps1 `
  -Mode Build `
  -OutputDirectory $candidate
```

The published files are in `$candidate\site`. To point the app at a different static API deployment, pass `-StaticApiBaseUrl` with an HTTPS URL ending in `/api/`.

## Publish

The target repository must exist and have a `main` branch. Authenticate GitHub CLI with `gh auth login -h github.com`, then run:

```powershell
& .\Pipelines\Deployments\GeospatialPublicWebApp\Publish-GeospatialPublicWebAppGitHubPages.ps1 `
  -Mode Deploy `
  -SiteDirectory (Join-Path $env:TEMP 'geospatial-public-webapp-pages-candidate\site') `
  -Repository 'Kapambwe/GeospatialPublicWebApp' `
  -RepositoryUrl 'https://github.com/Kapambwe/GeospatialPublicWebApp.git' `
  -Branch 'gh-pages'
```

Deploy mode configures repository Pages to publish the `gh-pages` branch, clones the target into a unique temporary directory, replaces its contents with the validated candidate, pushes the branch, then checks the published app shell, Blazor WebAssembly loader, and static API layer catalogue.

## Validate a candidate or deployed site

```powershell
& .\Pipelines\Deployments\GeospatialPublicWebApp\Test-GeospatialPublicWebAppGitHubPages.ps1 `
  -SiteDirectory (Join-Path $env:TEMP 'geospatial-public-webapp-pages-candidate\site')
```

Use `-PublishedBaseUrl 'https://kapambwe.github.io/GeospatialPublicWebApp/' -CheckStaticApi` to run the same checks against deployed URLs.

GitHub Pages serves the Blazor app and the static API under different paths of the same `github.io` origin. The API's response bodies are JSON and may carry `text/html` content types because Pages serves `index.html` files for pretty URLs. The app and its HttpClient must parse the response body as JSON without depending on the response MIME type. The static host cannot implement POST analysis or query-specific responses.
