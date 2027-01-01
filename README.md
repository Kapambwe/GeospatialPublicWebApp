# Geospatial Public WebApp

Blazor WebAssembly client for the public geospatial viewer. The source uses the shared geospatial contracts and keeps API paths independent of the selected host.

## GitHub Pages deployment

The public Pages site is `https://kapambwe.github.io/GeospatialPublicWebApp/`. GitHub Pages serves the `gh-pages` branch. The deployment scripts in `Pipelines/Deployments/GeospatialPublicWebApp` build the app, set the project-site base path, direct the public test build to the Neosoft Unified Static API, and publish the candidate branch.

Build a candidate from the repository root:

```powershell
$candidate = Join-Path $env:TEMP 'geospatial-public-webapp-pages-candidate'
& .\Pipelines\Deployments\GeospatialPublicWebApp\Publish-GeospatialPublicWebAppGitHubPages.ps1 -Mode Build -OutputDirectory $candidate
```

Deploy the candidate after authenticating `gh`:

```powershell
& .\Pipelines\Deployments\GeospatialPublicWebApp\Publish-GeospatialPublicWebAppGitHubPages.ps1 `
  -Mode Deploy `
  -SiteDirectory (Join-Path $env:TEMP 'geospatial-public-webapp-pages-candidate\site')
```

The plan and detailed options are documented in `Pipelines/Deployments/GeospatialPublicWebApp/GEOSPATIAL_PUBLIC_WEBAPP_GITHUB_PAGES_PLAN.md`.

## API configuration

The Pages build uses `https://kapambwe.github.io/Neosoft-Unified-Static-Api/api/`. Production deployments can point `Gateway:BaseUrl` to API Gateway without changing the geospatial contracts. GitHub Pages does not run server code, so this deployment is a public static UI and fixture API workflow.
