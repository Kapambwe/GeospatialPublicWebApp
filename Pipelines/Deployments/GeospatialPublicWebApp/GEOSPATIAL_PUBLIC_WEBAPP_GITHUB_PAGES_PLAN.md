# Geospatial Public WebApp GitHub Pages deployment plan

## Goal

Publish the Blazor WebAssembly Geospatial Public WebApp as a static GitHub Pages site. Its UI keeps the existing geospatial HTTP contracts and points at the Neosoft Unified Static API for public test data.

Production remains `UI -> API Gateway -> Accounting.Unified.Api -> PostgreSQL`. The GitHub Pages test deployment uses `UI -> Neosoft Unified Static API -> static JSON files`.

## Repositories and branch roles

- Create a public repository named `Kapambwe/GeospatialPublicWebApp`.
- Keep application source on `main`.
- Publish compiled static files to `gh-pages`.
- Configure GitHub Pages to publish the root of `gh-pages`.
- Include the WebApp project and its `CompanyApp.Shared.Geospatial.Contracts` project reference, preserving their relative paths.
- Exclude local `bin`, `obj`, temporary logs, and editor/build state from the source repository.

GitHub Actions runners are currently blocked because GitHub reports an account billing lock. Use the `gh-pages` branch publication script for the first deployment. Add an Actions workflow after hosted runners are available again.

## Build output

1. Run `dotnet publish` in Release configuration for `GeospatialPublicWebApp.csproj`.
2. Take the static app files from the publish output's `wwwroot` directory.
3. Set the document base path to `/GeospatialPublicWebApp/`. GitHub Pages project sites live below the repository name, so the default `/` path would load the app's assets from the wrong location.
4. Write `404.html` from the app shell so direct navigation to Blazor routes such as `/water` or `/landscape-analysis` can load the client app. GitHub Pages can return a 404 status for those fallback requests while still serving the app shell.
5. Write `.nojekyll` so GitHub Pages retains framework assets under underscored directories.
6. Set the published `Gateway:BaseUrl` to `https://kapambwe.github.io/Neosoft-Unified-Static-Api/api/` and disable OIDC for this public test deployment. Do not change the production API contracts.
7. Remove compressed sidecar copies of files changed after publish so stale `index.html` or app settings cannot be served.

The default static API and UI URLs share the `kapambwe.github.io` origin, which allows browser requests between their different repository paths without cross-origin permission headers. If either site moves to another hostname, configure a CORS-enabled proxy or host both under a shared origin.

## Deployment scripts

The project will contain three scripts under `Pipelines/Deployments/GeospatialPublicWebApp`.

- `Build-GeospatialPublicWebAppGitHubPages.ps1` publishes the Blazor app, applies the Pages base path and test API settings, creates the route fallback, and validates required assets.
- `Test-GeospatialPublicWebAppGitHubPages.ps1` checks the local app shell, `404.html`, framework loader, app assembly, styles, JavaScript, and production settings. Optional remote checks verify the deployed app and static API.
- `Publish-GeospatialPublicWebAppGitHubPages.ps1` builds or publishes a validated candidate. Deploy mode configures Pages to use `gh-pages`, replaces that branch's files with the candidate, pushes it, and runs remote smoke checks.

Deployment requires GitHub CLI authentication with repository administration access for Pages configuration and Git push access for the publication branch.

## Verification

Before publishing:

1. Confirm `dotnet publish` succeeds and the Pages candidate includes `_framework`, `index.html`, `404.html`, `appsettings.Production.json`, CSS, and map interop JavaScript.
2. Confirm the production test settings use the static API URL and `UseOidc` is false.
3. Run the existing L4 endpoint tests against the static API to confirm its JSON body contracts.
4. Run the WebApp against a local static host using the candidate and verify `/`, `/water`, `/overview`, and `/landscape-analysis` load.

After publishing:

1. Request the app root, the Blazor loader and at least one nested route.
2. Request the static API layer catalogue and agriculture boundaries through the configured API base URL.
3. Open the app in a browser and confirm the map, layer controls, and data panels render without framework asset or API errors.
4. Check a deep route after reload to confirm the Pages `404.html` fallback renders the application route.

## Known limits

- GitHub Pages is a static host. It cannot process POST analysis requests, change fixture responses based on query parameters, or serve arbitrary path parameters. The static API route manifest lists the materialized routes and gaps.
- Static API response bodies are JSON served through `index.html` files and may have a `text/html` response content type. The UI must deserialize the body as JSON without requiring an `application/json` header.
- Map tiles and Leaflet assets still depend on their configured public external providers.
- A static test deployment must not be treated as a production data service. The static API fixture provenance and publication limitations remain applicable.

## Rollback

Keep the previous published Pages commit available in Git history. If the new site fails its smoke checks, publish the previous `gh-pages` commit again and leave the application source on `main` for correction.
