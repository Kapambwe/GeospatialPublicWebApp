param([string]$ProjectRoot = $PSScriptRoot)
$ErrorActionPreference = 'Stop'
$required = @(
  'GeospatialPublicWebApp.csproj', 'Program.cs', 'App.razor',
  'Models/GeoModels.cs', 'Services/Interfaces/IGeospatialServices.cs',
  'Services/Mock/MockGeospatialServices.cs', 'Services/Http/HttpGeospatialServices.cs',
  'Services/Http/LeafletMapInteropService.cs', 'Services/PublicViewerAuthenticationStateProvider.cs',
  'Services/GeospatialFeatureFlags.cs',
  'Services/Http/PublicViewerAuthorizationHandler.cs', 'Services/PublicPublicationPolicy.cs',
  'Pages/Map.razor', 'Pages/Analysis.razor', 'Pages/Encroachment.razor',
  'Pages/Authentication/Login.razor', 'Pages/Authentication/Authentication.razor', 'Pages/DomainPlaceholder.razor', 'Pages/Catalogue.razor', 'Pages/FeatureDetails.razor', 'Pages/Reports.razor', 'Pages/ReportDetails.razor', 'wwwroot/js/leafletMapInterop.js',
  'Pages/SatelliteTimeline.razor', 'Pages/AgriculturePassportOrigin.razor', 'Pages/ForestCarbonProjects.razor', 'SATELLITE_TIMELINE_TECHNICAL_IMPLEMENTATION.md', 'MINING_PUBLIC_FEATURE_TECHNICAL_IMPLEMENTATION.md',
  'Pages/LandscapeAnalysis.razor', 'P10_REMAINING_FEATURES_CSHARP_BLAZOR_IMPLEMENTATION.md',
  'wwwroot/appsettings.Production.json'
)
$missing = $required | Where-Object { -not (Test-Path (Join-Path $ProjectRoot $_)) }
if ($missing) { throw "Missing implementation files: $($missing -join ', ')" }
$project = Get-Content (Join-Path $ProjectRoot 'GeospatialPublicWebApp.csproj') -Raw
foreach ($token in @('net11.0', 'Microsoft.FluentUI.AspNetCore.Components" Version="4.14.4', 'Microsoft.FluentUI.AspNetCore.Components.Icons" Version="4.14.4')) {
  if ($project -notlike "*$token*") { throw "Project is missing expected token: $token" }
}
$program = Get-Content (Join-Path $ProjectRoot 'Program.cs') -Raw
foreach ($token in @('AddAuthorizationCore', 'AddOidcAuthentication', 'IGeospatialAnalysisService', 'IEncroachmentService', 'IAgricultureService', 'IMiningService', 'IForestService', 'ISatelliteImageryService', 'IPublicPublicationPolicy', 'IPublicReportService', 'IMapInteropService', 'GeospatialGateway', 'GeospatialFeatureFlags', 'IsRemoteGatewayReachableAsync', 'ResolveGatewayUri', 'RemoteGatewayUnavailable')) {
  if ($program -notlike "*$token*") { throw "Program is missing expected registration: $token" }
}
$mockServices = Get-Content (Join-Path $ProjectRoot 'Services/Mock/MockGeospatialServices.cs') -Raw
foreach ($token in @('GeoJsonFeatureCollection([feature])', 'ENC-001', 'ENC-002', 'EncroachmentSummary(31, 18, 7, 4, 128.4m)', 'GeoDomain.Agriculture', 'agriculture-observations', 'agriculture-season')) {
  if (-not $mockServices.Contains($token)) { throw "Mock data coverage is missing: $token" }
}
if (-not $mockServices.Contains('publicationPolicy.IsPublic')) { throw 'Mock publication policy enforcement is missing.' }
$leaflet = Get-Content (Join-Path $ProjectRoot 'wwwroot/js/leafletMapInterop.js') -Raw
if (-not $mockServices.Contains('cropType') -or -not $leaflet.Contains('properties.cropType')) { throw 'Agriculture map attribute coverage is missing.' }
foreach ($token in @('createPane', 'getLayers', 'bubblingMouseEvents', 'invalidateSize', 'bindTooltip', 'state.layers.keys')) {
  if (-not $leaflet.Contains($token)) { throw "World-class Leaflet layer rendering coverage is missing: $token" }
}
foreach ($token in @('addRasterLayer', 'setRasterOpacity', 'removeRasterLayer')) {
  if (-not $leaflet.Contains($token)) { throw "Satellite raster interop coverage is missing: $token" }
}
foreach ($token in @('setRasterComparePosition', 'clipPath')) { if (-not $leaflet.Contains($token)) { throw "Raster timeline comparison coverage is missing: $token" } }
$miningPage = Get-Content (Join-Path $ProjectRoot 'Pages/Mining.razor') -Raw
foreach ($token in @('MiningPublicBlock', 'LicenceNumber', 'Commodity', 'OverlapPercentage', 'EnvironmentalStatus', 'GeometryJson', 'H3Cells')) {
  if (-not ($miningPage + $mockServices).Contains($token)) { throw "Mining public feature coverage is missing: $token" }
}
foreach ($token in @('mining-public-map', 'AddGeoJsonAsync', 'mining-public-blocks', 'DisposeMapAsync')) {
  if (-not $miningPage.Contains($token)) { throw "Mining map rendering coverage is missing: $token" }
}
$indexHtml = Get-Content (Join-Path $ProjectRoot 'wwwroot/index.html') -Raw
foreach ($token in @('sha256-p4NxAoJBhIIN+hmNHrzRCf9tD/miZyoHS5obTRR9BMY=', 'sha256-20nQCchB9co0qIjJZRGuk2/Z9VM+kNiyxNV1lvTlZBo=')) {
  if (-not $indexHtml.Contains($token)) { throw "Official Leaflet integrity hash is missing: $token" }
}
$analysisPage = Get-Content (Join-Path $ProjectRoot 'Pages/Analysis.razor') -Raw
$models = Get-Content (Join-Path $ProjectRoot 'Models/GeoModels.cs') -Raw
if (($analysisPage + $models + $mockServices) -notlike '*AgricultureProductivity*') { throw 'Agriculture productivity analysis coverage is missing.' }
$production = Get-Content (Join-Path $ProjectRoot 'wwwroot/appsettings.Production.json') -Raw
if ($production -notmatch '"UseMockServices"\s*:\s*false') { throw 'Production configuration must disable mock services.' }
$productionAuth = Get-Content (Join-Path $ProjectRoot 'wwwroot/appsettings.Production.json') -Raw
if (-not $productionAuth.Contains('"UseOidc": true') -or -not $productionAuth.Contains('DefaultScopes')) { throw 'Production OIDC configuration path is missing or not fail-closed.' }
$routeFiles = (Get-ChildItem (Join-Path $ProjectRoot 'Pages') -Recurse -File -Filter *.razor | ForEach-Object { Get-Content $_.FullName -Raw }) -join "`n"
foreach ($route in @('/analysis', '/encroachment', '/catalogue', '/reports', '/feature/{PublicId}', '/login', '/map', '/water', '/forests', '/mining', '/agriculture', '/council-land')) {
  if ($routeFiles -notlike "*$route*") { throw "Required public route is missing: $route" }
}
if (-not (Get-Content (Join-Path $ProjectRoot 'Pages/AgriculturePassportOrigin.razor') -Raw).Contains('/agriculture/passport-origin')) { throw 'Public agriculture passport-origin route is missing.' }
if (-not (Test-Path (Join-Path $ProjectRoot 'Pages/EncroachmentReport.razor'))) { throw 'Safe encroachment reporting boundary is missing.' }
$gatewayRoot = [IO.Path]::GetFullPath((Join-Path $ProjectRoot '..\..\Services\API.Gateway'))
$landController = Get-Content (Join-Path $gatewayRoot 'Controllers/PublicGeospatialController.cs') -Raw
foreach ($token in @('land/parcels', 'land/summary', 'land/applications', 'land/disputes', 'land/conflicts', 'land/h3', 'land/reports')) { if (-not $landController.Contains($token)) { throw "Public Land gateway coverage is missing: $token" } }
$landApi = Join-Path $ProjectRoot '..\..\Services\Land.Property.Service\Land.Property.Service.Api\Controllers\PublicGeospatialLandController.cs'
if (-not (Test-Path $landApi)) { throw 'Public Land projection controller is missing.' }
foreach ($token in @('[AllowAnonymous]', 'LandParcels', 'LandApplications', 'PublicEncroachmentReports', 'UnderDispute', 'AsNoTracking', 'Math.Clamp')) { if (-not (Get-Content $landApi -Raw).Contains($token)) { throw "Public Land projection coverage is missing: $token" } }
foreach ($page in @('Index.razor', 'Map.razor', 'Analysis.razor', 'Encroachment.razor', 'Catalogue.razor', 'Reports.razor', 'FeatureDetails.razor', 'DomainPlaceholder.razor')) {
  $content = Get-Content (Join-Path $ProjectRoot "Pages/$page") -Raw
  if ($content -match '@attribute\s+\[Authorize\]') { throw "Public page must support anonymous access: $page" }
}
$index = Get-Content (Join-Path $ProjectRoot 'Pages/Index.razor') -Raw
if ($index -notlike '*Href="agriculture"*') { throw 'Agriculture overview navigation is missing.' }
$imports = Get-Content (Join-Path $ProjectRoot '_Imports.razor') -Raw
if ($imports -notmatch 'Microsoft\.AspNetCore\.Authorization') { throw 'Razor authorization namespace is missing from _Imports.razor' }
$login = Get-Content (Join-Path $ProjectRoot 'Pages/Authentication/Login.razor') -Raw
if ($login -match '@attribute\s+\[Authorize\]') { throw 'Login route must remain unauthenticated.' }
if (-not $leaflet.Contains('downloadText') -or -not $leaflet.Contains('export function dispose')) { throw 'Leaflet download or disposal interop is missing.' }
$mapPage = Get-Content (Join-Path $ProjectRoot 'Pages/Map.razor') -Raw
foreach ($token in @('ExportViewAsync', 'DownloadTextAsync', 'loadedData')) {
  if (-not $mapPage.Contains($token)) { throw "Unified map export coverage is missing: $token" }
}
if (-not (Get-Content (Join-Path $ProjectRoot 'Services/Interfaces/IGeospatialServices.cs') -Raw).Contains('DisposeMapAsync')) { throw 'Leaflet map disposal contract is missing.' }
foreach ($token in @('analysis-result-map', 'AddGeoJsonAsync', 'GENERALIZED')) {
  if (($analysisPage + $mockServices) -notlike "*$token*") { throw "Analysis map coverage is missing: $token" }
}
$gatewayRoot = [IO.Path]::GetFullPath((Join-Path $ProjectRoot '..\..\Services\API.Gateway'))
$gatewayController = Get-Content (Join-Path $gatewayRoot 'Controllers/PublicGeospatialController.cs') -Raw
$sharedGeoContracts = Join-Path $ProjectRoot '..\..\Shared\CompanyApp.Shared.Geospatial.Contracts\GeospatialPlatformContracts.cs'
if (-not (Test-Path $sharedGeoContracts)) { throw 'Shared geospatial contract assembly is missing.' }
$sharedGeoText = Get-Content $sharedGeoContracts -Raw
foreach ($token in @('GeospatialAudience', 'GeospatialGeometryPrivacy', 'GeospatialSourceSceneReference', 'GeospatialProcessingLineage', 'GeospatialRasterArtifactReference', 'GeospatialH3Aggregate', 'GeospatialObservation', 'GeospatialRedaction', 'GeospatialPlatformContract.Version')) { if (-not $sharedGeoText.Contains($token)) { throw "P0 shared geospatial contract coverage is missing: $token" } }
$gatewayConditional = Get-Content (Join-Path $gatewayRoot 'Middleware/GeospatialConditionalResponseMiddleware.cs') -Raw
$gatewayProblem = Get-Content (Join-Path $gatewayRoot 'Middleware/GeospatialProblemDetailsMiddleware.cs') -Raw
$gatewayIdempotency = Get-Content (Join-Path $gatewayRoot 'Middleware/GeospatialIdempotencyMiddleware.cs') -Raw
foreach ($token in @('/api/geospatial', 'IfNoneMatch', 'application/problem+json', 'Idempotency-Key')) { if (-not (($gatewayConditional + $gatewayProblem + $gatewayIdempotency).Contains($token))) { throw "P1 Gateway semantics coverage is missing: $token" } }
$lawOrderGis = Get-Content (Join-Path $ProjectRoot '..\..\CompanyApp.Client.LawOrder\Services\IGisMapService.cs') -Raw
$lawOrderHttpGis = Get-Content (Join-Path $ProjectRoot '..\..\CompanyApp.Client.LawOrder\Services\Concrete\HttpGisMapService.cs') -Raw
if (-not ($lawOrderGis.Contains('GeospatialPage<GeospatialObservation>') -and $lawOrderGis.Contains('GetCanonicalObservationsAsync') -and $lawOrderHttpGis.Contains('api/geospatial/platform/observations'))) { throw 'P1 LawOrder canonical observation client coverage is missing.' }
$lawOrderMap = Join-Path $ProjectRoot '..\..\CompanyApp.Client.LawOrder\wwwroot\js\lawOrderGis.js'
$lawOrderMapPage = Join-Path $ProjectRoot '..\..\CompanyApp.Client.LawOrder\Pages\Intelligence\OperationalGisMap.razor'
if (-not (Test-Path $lawOrderMap) -or -not (Test-Path $lawOrderMapPage)) { throw 'P2 LawOrder operational GIS renderer is missing.' }
foreach ($token in @('initialize', 'render', 'dispose', 'heatLayer', 'geoJSON', 'polyline', 'routePoints', 'facilities', 'roads', 'environment', 'pmtilesLayer', 'LeafletLayer', 'addPmtilesLayer', 'pmTilesUrl', 'isSafePmTilesUrl', 'isValidGeoJson', 'geometryPrivacy')) { if (-not (Get-Content $lawOrderMap -Raw).Contains($token)) { throw "P2 LawOrder map rendering coverage is missing: $token" } }
$operationalController = Join-Path $ProjectRoot '..\..\Services\Accounting.Unified.Api\Controllers\GeospatialOperationalFeatureController.cs'
$operationalMigration = Join-Path $ProjectRoot '..\..\Services\Accounting.Database.Migrator\Data\MigrationFiles\012-geospatial-operational-features.sql'
foreach ($token in @('operational_feature_reference', 'facilities', 'roads', 'environment', 'geometry(Geometry, 4326)', 'ST_AsGeoJSON(geometry)')) { if (-not ((Get-Content $operationalController -Raw) + (Get-Content $operationalMigration -Raw) + (Get-Content (Join-Path $ProjectRoot '..\..\Services\Accounting.Unified.Api\Services\GeospatialOperationalFeatureStore.cs') -Raw)).Contains($token)) { throw "P2 operational feature publication coverage is missing: $token" } }
$intelligenceInterop = Join-Path $ProjectRoot '..\..\WebApps\IntelligenceWebApp\Services\GeospatialMapInterop.cs'
$intelligenceJs = Join-Path $ProjectRoot '..\..\WebApps\IntelligenceWebApp\wwwroot\js\geospatial-map.js'
foreach ($token in @('AddGeoJsonLayerAsync', 'AddH3BoundaryLayerAsync', 'AddRasterLayerAsync', 'AddRasterComparisonAsync', 'ClearLayersAsync', 'addGeoJsonLayer', 'addH3BoundaryLayer', 'addRasterLayer', 'addRasterComparison', 'isSafeRasterUrl', 'clearLayers', 'this.clearLayers(); this.map.remove()')) { if (-not ((Get-Content $intelligenceInterop -Raw) + (Get-Content $intelligenceJs -Raw)).Contains($token)) { throw "P3 Intelligence layer lifecycle coverage is missing: $token" } }
foreach ($token in @('SetLayerOpacityAsync', 'RemoveLayerAsync', 'BringLayerToFrontAsync', 'setLayerOpacity', 'removeLayer', 'clearLayers', 'bringLayerToFront')) { if (-not ((Get-Content $intelligenceInterop -Raw) + (Get-Content $intelligenceJs -Raw) + (Get-Content $lawOrderMap -Raw)).Contains($token)) { throw "P5 shared layer UX coverage is missing: $token" } }
$p5Test = Join-Path $ProjectRoot '..\..\..\test\L3\WebApps\GeospatialPublicWebApp.L3.Tests\P5SharedMapUxContractTests.cs'
foreach ($token in @('Both_map_clients_support_shared_layer_lifecycle_operations', 'AddH3BoundaryLayerAsync', 'AddRasterComparisonAsync')) { if (-not (Get-Content $p5Test -Raw).Contains($token)) { throw "P5 executable coverage is missing: $token" } }
$intelligencePage = Join-Path $ProjectRoot '..\..\WebApps\IntelligenceWebApp\Pages\GeospatialMap.razor'
foreach ($token in @('GetObservationsAsync', 'GeometryJson', 'CompareTimelineAsync', 'Lineage', 'IsSafeRasterUrl', 'AddH3BoundaryLayerAsync', 'AddRasterComparisonAsync')) { if (-not (Get-Content $intelligencePage -Raw).Contains($token)) { throw "P3 Intelligence analyst workflow coverage is missing: $token" } }
$governmentProgram = Join-Path $ProjectRoot '..\..\Services\Government.Intelligence.Service\Government.Intelligence.Service.Api\Program.cs'
foreach ($token in @('GeospatialEvidenceReview', 'PendingReview', '/tasks/{taskId:guid}/review', 'AlternativeCauses', 'EvidenceVersion', 'ReviewerId')) { if (-not (Get-Content $governmentProgram -Raw).Contains($token)) { throw "P4 government intelligence workflow coverage is missing: $token" } }
foreach ($token in @('GeospatialEvidenceApproved', 'geospatial.domain.', 'OwningDomains', 'RootTenantId = task.RootTenantId')) { if (-not (Get-Content $governmentProgram -Raw).Contains($token)) { throw "P4 domain fan-out coverage is missing: $token" } }
$governmentContext = Join-Path $ProjectRoot '..\..\Services\Government.Intelligence.Service\Government.Intelligence.Service.Infrastructure\Persistence\GovernmentIntelligenceDbContext.cs'
$governmentAuditMigration = Join-Path $ProjectRoot '..\..\Services\Government.Intelligence.Service\Government.Intelligence.Service.Infrastructure\Persistence\Migrations\20261211090000_AddGeospatialDecisionAudits.cs'
foreach ($token in @('GeospatialDecisionAudits', 'GeospatialDecisionAuditEntity', 'OwningDomainsJson', 'Confidence', 'TenantScope')) { if (-not ((Get-Content $governmentProgram -Raw) + (Get-Content $governmentContext -Raw) + (Get-Content $governmentAuditMigration -Raw)).Contains($token)) { throw "P4 decision audit coverage is missing: $token" } }
foreach ($token in @('/evidence/decision-audits', 'EvidenceVersion', 'OwningDomainsJson', 'already been decided', 'StringComparison.Ordinal')) { if (-not (Get-Content $governmentProgram -Raw).Contains($token)) { throw "P4 decision history coverage is missing: $token" } }
$originController = Join-Path $ProjectRoot '..\..\Services\Accounting.Unified.Api\Controllers\AgricultureTraceabilityController.cs'
$originStore = Join-Path $ProjectRoot '..\..\Services\Accounting.Unified.Api\Services\ProductionOriginBoundaryStore.cs'
$originMigration = Join-Path $ProjectRoot '..\..\Services\Accounting.Database.Migrator\Data\MigrationFiles\013-production-origin-boundaries.sql'
foreach ($token in @('harvest-batches/{batchId:guid}/production-origin', 'production_origin_boundary', 'geometry(MultiPolygon,4326)', 'ST_Multi(ST_MakeValid', 'BoundaryVersion')) { if (-not ((Get-Content $originController -Raw) + (Get-Content $originStore -Raw) + (Get-Content $originMigration -Raw)).Contains($token)) { throw "P7 production-origin coverage is missing: $token" } }
$consentStore = Join-Path $ProjectRoot '..\..\Services\Accounting.Unified.Api\Services\ProductionBoundaryConsentStore.cs'
$consentMigration = Join-Path $ProjectRoot '..\..\Services\Accounting.Database.Migrator\Data\MigrationFiles\014-production-boundary-consent.sql'
foreach ($token in @('production_boundary_consent', 'GrantAsync', 'RevokeAsync', 'ExactGeometry', 'production-boundaries/{boundaryId:guid}/consents')) { if (-not ((Get-Content $consentStore -Raw) + (Get-Content $consentMigration -Raw) + (Get-Content $originController -Raw)).Contains($token)) { throw "P7 consent coverage is missing: $token" } }
$h3Store = Join-Path $ProjectRoot '..\..\Services\Accounting.Unified.Api\Services\ProductionOriginH3Store.cs'
$h3Migration = Join-Path $ProjectRoot '..\..\Services\Accounting.Database.Migrator\Data\MigrationFiles\015-production-origin-h3.sql'
foreach ($token in @('production_origin_h3', 'Polyfill.Fill', 'resolution BETWEEN 0 AND 15', 'production-boundaries/{boundaryId:guid}/h3')) { if (-not ((Get-Content $h3Store -Raw) + (Get-Content $h3Migration -Raw) + (Get-Content $originController -Raw)).Contains($token)) { throw "P7 authoritative H3 coverage is missing: $token" } }
$p7Test = Join-Path $ProjectRoot '..\..\..\test\L3\WebApps\GeospatialPublicWebApp.L3.Tests\P7ProductionOriginContractTests.cs'
foreach ($token in @('Production_origin_uses_versioned_postgis_and_h3_persistence', 'CanReadExactAsync', 'RedactProductionGeometry')) { if (-not (Get-Content $p7Test -Raw).Contains($token)) { throw "P7 executable coverage is missing: $token" } }
$farmerCapture = Join-Path $ProjectRoot '..\..\MobileWebApps\FarmerMobileApp\Pages\ProductionBoundaryCapture.razor'
foreach ($token in @('/production-boundary-capture', 'AttachProductionOriginAsync', 'BoundaryGeoJson', 'ExactWithConsent', 'StartGpsCaptureAsync', 'OnLocationBatchUpdated', 'BuildPolygonGeoJsonAsync')) { if (-not (Get-Content $farmerCapture -Raw).Contains($token)) { throw "P7 farmer capture coverage is missing: $token" } }
$fieldInterop = Join-Path $ProjectRoot '..\..\MobileWebApps\FarmerMobileApp\Services\FieldMappingInteropService.cs'
foreach ($token in @('buildPolygonGeoJson', 'startBufferedTracking')) { if (-not ((Get-Content $fieldInterop -Raw) + (Get-Content (Join-Path $ProjectRoot '..\..\MobileWebApps\FarmerMobileApp\wwwroot\js\fieldMapping.js') -Raw)).Contains($token)) { throw "P7 native capture coverage is missing: $token" } }
$p8Mining = Join-Path $ProjectRoot 'P8_MINING_INTELLIGENCE_IMPLEMENTATION.md'
foreach ($token in @('MiningDisturbanceObservation', 'MiningComplianceSnapshot', 'MiningProductivityObservation', 'MiningAlternativeCauseAssessment', 'mining/disturbance', 'mining/compliance', 'mining/productivity', 'mining/alternative-causes', 'AffectedHectares', 'RehabilitationStatus', 'ActivityIndex', 'Alternative-cause')) { if (-not ((Get-Content $p8Mining -Raw) + (Get-Content (Join-Path $ProjectRoot 'Models\GeoModels.cs') -Raw) + (Get-Content (Join-Path $ProjectRoot 'Services\Interfaces\IGeospatialServices.cs') -Raw) + (Get-Content (Join-Path $ProjectRoot 'Pages\Mining.razor') -Raw) + (Get-Content (Join-Path $ProjectRoot '..\..\Services\API.Gateway\Controllers\PublicGeospatialController.cs') -Raw)).Contains($token)) { throw "P8 mining coverage is missing: $token" } }
$p8Evidence = Join-Path $ProjectRoot 'P8_MINING_EVIDENCE_PACKAGE_CONTRACT.md'
foreach ($token in @('api/geospatial/mining/evidence', 'authorized-only', 'source-scene', 'problem-details')) { if (-not ((Get-Content $p8Evidence -Raw) + (Get-Content (Join-Path $ProjectRoot '..\..\Services\API.Gateway\Controllers\MiningEvidenceController.cs') -Raw)).Contains($token)) { throw "P8 evidence coverage is missing: $token" } }
$p8H3 = (Get-Content (Join-Path $ProjectRoot 'Models\GeoModels.cs') -Raw) + (Get-Content (Join-Path $ProjectRoot 'Pages\Mining.razor') -Raw) + (Get-Content (Join-Path $ProjectRoot '..\..\Services\API.Gateway\Controllers\PublicGeospatialController.cs') -Raw)
foreach ($token in @('MiningH3BoundaryCell', 'mining/h3', 'ToggleH3Async', 'RemoveLayerAsync')) { if (-not $p8H3.Contains($token)) { throw "P8 H3 rendering coverage is missing: $token" } }
$p8Raster = Get-Content (Join-Path $ProjectRoot 'Pages\Mining.razor') -Raw
foreach ($token in @('MiningRasterTimelineScene', 'mining/raster-timeline', 'ToggleRasterTimelineAsync', 'AddRasterLayerAsync', 'RemoveRasterLayerAsync', 'Uri.UriSchemeHttps')) { if (-not ($p8Raster + (Get-Content (Join-Path $ProjectRoot 'Models\GeoModels.cs') -Raw) + (Get-Content (Join-Path $ProjectRoot '..\..\Services\API.Gateway\Controllers\PublicGeospatialController.cs') -Raw)).Contains($token)) { throw "P8 raster timeline coverage is missing: $token" } }
$p8Store = (Get-Content (Join-Path $ProjectRoot '..\..\Services\Accounting.Unified.Api\Services\MiningPublicAnalysisStore.cs') -Raw) + (Get-Content (Join-Path $ProjectRoot '..\..\Services\Accounting.Unified.Api\Controllers\MiningPublicAnalysisController.cs') -Raw) + (Get-Content (Join-Path $ProjectRoot '..\..\Services\Accounting.Database.Migrator\Data\MigrationFiles\016-mining-public-analysis.sql') -Raw)
foreach ($token in @('geospatial.mining_public_analysis', 'ST_AsGeoJSON(geometry)', 'api/public/geospatial/mining', 'GetPublishedAsync')) { if (-not $p8Store.Contains($token)) { throw "P8 production projection coverage is missing: $token" } }
foreach ($token in @('UpsertPublishedAsync', 'ST_GeomFromGeoJSON', 'MiningAnalysisIngestionController', 'api/geospatial/mining/analysis')) { if (-not $p8Store.Contains($token) -and -not ((Get-Content (Join-Path $ProjectRoot '..\..\Services\Accounting.Unified.Api\Controllers\MiningAnalysisIngestionController.cs') -Raw).Contains($token))) { throw "P8 ingestion coverage is missing: $token" } }
$p6Tests = Join-Path $ProjectRoot '..\..\..\test\L3\WebApps\GeospatialPublicWebApp.L3.Tests\P6FullVerificationContractTests.cs'
foreach ($token in @('P0GeospatialContractTests.cs', 'P1CanonicalGeospatialRouteTests.cs', 'P2LawOrderOperationalRouteContractTests.cs', 'P3IntelligenceLayerContractTests.cs', 'P4GovernmentIntelligenceContractTests.cs', 'P5SharedMapUxContractTests.cs', 'GEOSPATIAL_TEST_DATABASE_CONNECTION')) { if (-not (Get-Content $p6Tests -Raw).Contains($token)) { throw "P6 full verification coverage is missing: $token" } }
$p6Runner = Join-Path $ProjectRoot '..\..\..\test\L3\WebApps\GeospatialPublicWebApp.L3.Tests\Invoke-P6GeospatialValidation.ps1'
foreach ($token in @('verify-geospatial-implementation.ps1', 'GEOSPATIAL_PUBLIC_UI_BASE_URL', 'ACCOUNTING_UNIFIED_API_BASE_URL', 'dotnet test')) { if (-not (Get-Content $p6Runner -Raw).Contains($token)) { throw "P6 validation runner coverage is missing: $token" } }
$intelligenceMap = Get-Content (Join-Path $ProjectRoot '..\IntelligenceWebApp\Pages\GeospatialMap.razor') -Raw
if (-not ($intelligenceMap.Contains('GetObservationsAsync') -and $intelligenceMap.Contains('canonicalObservations'))) { throw 'P1 IntelligenceWebApp canonical observation map coverage is missing.' }
$auditMiddleware = Join-Path $gatewayRoot 'Middleware/GeospatialAuditMiddleware.cs'
$auditMigration = Join-Path $ProjectRoot '..\..\Services\Accounting.Database.Migrator\Data\MigrationFiles\011-geospatial-observation-projection.sql'
if (-not (Test-Path $auditMiddleware) -or -not (Test-Path $auditMigration)) { throw 'P0 durable geospatial audit implementation is missing.' }
foreach ($token in @('access_audit', 'ResolveAudience', 'GeospatialPlatformContract.Version', 'UseMiddleware<GeospatialAuditMiddleware>')) { if (-not (($gatewayController + (Get-Content $auditMiddleware -Raw) + (Get-Content $auditMigration -Raw) + (Get-Content (Join-Path $gatewayRoot 'Program.cs') -Raw)).Contains($token))) { throw "P0 audit/security coverage is missing: $token" } }
$gatewayProduction = Get-Content (Join-Path $gatewayRoot 'appsettings.Production.json') -Raw
$tenantMiddleware = Get-Content (Join-Path $ProjectRoot '..\..\Shared\Accounting.Shared.MultiTenancy\Middleware/TenantResolutionMiddleware.cs') -Raw
foreach ($token in @('ProjectionStoreBaseUrl', 'ProxyToProjectionStoreAsync', 'StatusCodes.Status503ServiceUnavailable')) {
  if (-not $gatewayController.Contains($token)) { throw "Gateway projection adapter coverage is missing: $token" }
}

$p8Gateway = Get-Content (Join-Path $ProjectRoot '..\..\Services\API.Gateway\Controllers\PublicGeospatialController.cs') -Raw
foreach ($token in @('UnifiedApiBaseUrl', 'mining/analysis', '/api/public/geospatial/mining/analysis')) {
    if (-not $p8Gateway.Contains($token)) { throw "P8 Gateway projection coverage is missing: $token" }
}
if (-not $gatewayController.Contains('MiningServiceBaseUrl') -or -not $gatewayController.Contains('ProxyToMiningServiceAsync')) { throw 'Industry Specialized mining service proxy coverage is missing.' }
if (-not $gatewayController.Contains('AgricultureServiceBaseUrl') -or -not $gatewayController.Contains('ProxyToAgricultureServiceAsync')) { throw 'Industry Specialized agriculture service proxy coverage is missing.' }
if (-not $gatewayController.Contains('ForestServiceBaseUrl') -or -not $gatewayController.Contains('forest/managed-areas') -or -not $gatewayController.Contains('forest/indicators') -or -not $gatewayController.Contains('forest/sustainability') -or -not $gatewayController.Contains('forest/h3') -or -not $gatewayController.Contains('forest/initiatives') -or -not $gatewayController.Contains('water/waterbodies') -or -not $gatewayController.Contains('water/waterbodies/{publicId}') -or -not $gatewayController.Contains('water/observations') -or -not $gatewayController.Contains('water/quality-summary') -or -not $gatewayController.Contains('water/level-summary') -or -not $gatewayController.Contains('water/risk-summary') -or -not $gatewayController.Contains('water/catchments') -or -not $gatewayController.Contains('water/geometries') -or -not $gatewayController.Contains('water/h3')) { throw 'Industry Specialized forest/water service proxy coverage is missing.' }
$waterProgram = Join-Path $ProjectRoot '..\..\Services\Water.Management.Service\Water.Management.Service.Api\Program.cs'
if (-not (Test-Path $waterProgram)) { throw 'Water Management public projection source is missing.' }
foreach ($token in @('api/public/geospatial/water', '/waterbodies/{publicId}', '/observations', 'quality-summary', 'level-summary', 'risk-summary', '/catchments', '/catchments/{publicId}', '/geometries', '/geometries/import', 'WaterCatchments', 'WaterGeometries', 'IsSafeGeoJson', 'GeometryJson', 'BuildH3PolygonJson', 'Math.Clamp', 'H3Net.H3')) { if (-not (Get-Content $waterProgram -Raw).Contains($token)) { throw "Live Water projection coverage is missing: $token" } }
$gatewayProduction = Get-Content (Join-Path $gatewayRoot 'appsettings.Production.json') -Raw
if (-not $gatewayProduction.Contains('WaterServiceBaseUrl')) { throw 'Production Water service endpoint configuration is missing.' }
$industryPublicForest = Join-Path $ProjectRoot '..\..\Services\Industry.Specialized.Service\Industry.Specialized.Service.Api\Controllers\PublicForestController.cs'
if (-not (Test-Path $industryPublicForest)) { throw 'Industry Specialized public forest controller is missing.' }
$industryForestText = Get-Content $industryPublicForest -Raw
foreach ($token in @('[AllowAnonymous]', 'IndustrySpecializedDbContext', 'db.ForestManagedAreas', 'AsNoTracking', 'ProtectionStatus')) {
  if (-not $industryForestText.Contains($token)) { throw "Shared database forest publication coverage is missing: $token" }
}
$industryForestIndicators = Join-Path $ProjectRoot '..\..\Services\Industry.Specialized.Service\Industry.Specialized.Service.Api\Controllers\PublicForestIndicatorsController.cs'
if (-not (Test-Path $industryForestIndicators)) { throw 'Public forest indicators controller is missing.' }
foreach ($token in @('[AllowAnonymous]', 'ForestFireSnapshots', 'ForestHealthSnapshots', 'ForestDeforestationAlerts', 'ForestThreatAlerts')) {
  if (-not (Get-Content $industryForestIndicators -Raw).Contains($token)) { throw "Public forest indicators coverage is missing: $token" }
}
$industryForestSustainability = Join-Path $ProjectRoot '..\..\Services\Industry.Specialized.Service\Industry.Specialized.Service.Api\Controllers\PublicForestSustainabilityController.cs'
if (-not (Test-Path $industryForestSustainability)) { throw 'Public forest sustainability controller is missing.' }
foreach ($token in @('[AllowAnonymous]', 'ForestCarbonAssessments', 'ForestBiodiversitySpecies', 'ForestRestorationSnapshots', 'ForestCertificationSnapshots')) {
  if (-not (Get-Content $industryForestSustainability -Raw).Contains($token)) { throw "Public forest sustainability coverage is missing: $token" }
}
$industryForestH3 = Join-Path $ProjectRoot '..\..\Services\Industry.Specialized.Service\Industry.Specialized.Service.Api\Controllers\PublicForestH3Controller.cs'
if (-not (Test-Path $industryForestH3)) { throw 'Public forest H3 controller is missing.' }
foreach ($token in @('[AllowAnonymous]', 'ForestH3Aggregations', 'Math.Clamp', 'Take(5000)')) {
  if (-not (Get-Content $industryForestH3 -Raw).Contains($token)) { throw "Public forest H3 coverage is missing: $token" }
}
if (-not (Test-Path (Join-Path $ProjectRoot 'Pages\ForestInitiatives.razor')) -or -not (Test-Path (Join-Path $ProjectRoot 'Pages\ForestInitiativeDetails.razor'))) { throw 'Public Forest initiative pages are missing.' }
foreach ($token in @('IForestInitiativeService', 'HttpForestInitiativeService', 'MockForestInitiativeService')) {
  $initiativeSources = ($program + $mockServices + (Get-Content (Join-Path $ProjectRoot 'Services/Http/HttpGeospatialServices.cs') -Raw) + (Get-Content (Join-Path $ProjectRoot 'Services/Interfaces/IGeospatialServices.cs') -Raw))
  if (-not $initiativeSources.Contains($token)) { throw "Public Forest initiative service registration is missing: $token" }
}
if (-not (Test-Path (Join-Path $ProjectRoot 'Pages/Forests.razor'))) { throw 'Dedicated Forest page is missing.' }
$industryForestCarbon = Join-Path $ProjectRoot '..\..\Services\Industry.Specialized.Service\Industry.Specialized.Service.Api\Controllers\PublicForestCarbonController.cs'
if (-not (Test-Path $industryForestCarbon)) { throw 'Public forest carbon controller is missing.' }
foreach ($token in @('[AllowAnonymous]', 'carbon-projects', 'carbon-credits', 'registry-reconciliation', 'carbon-accounting', 'ForestReddProjects', 'ForestCarbonCredits', 'ForestRegistryReconciliations', 'ForestMrvEvidence')) {
  if (-not (Get-Content $industryForestCarbon -Raw).Contains($token)) { throw "Public forest carbon/MRV coverage is missing: $token" }
}
foreach ($token in @('forest/carbon-projects', 'forest/carbon-credits', 'registry-reconciliation', 'carbon-accounting')) {
  if (-not $gatewayController.Contains($token)) { throw "Forest Gateway coverage is missing: $token" }
}
if (-not $gatewayController.Contains('agriculture/field-observations')) { throw 'Agriculture field-observation gateway coverage is missing.' }
if (-not $gatewayController.Contains('agriculture/boundaries')) { throw 'Agriculture boundary gateway coverage is missing.' }
if (-not $gatewayController.Contains('agriculture/h3/aggregate')) { throw 'Agriculture H3 gateway coverage is missing.' }
$industryPublicAgriculture = Join-Path $ProjectRoot '..\..\Services\Industry.Specialized.Service\Industry.Specialized.Service.Api\Controllers\PublicAgricultureController.cs'
if (-not (Test-Path $industryPublicAgriculture)) { throw 'Industry Specialized public agriculture controller is missing.' }
$industryAgricultureText = Get-Content $industryPublicAgriculture -Raw
foreach ($token in @('[AllowAnonymous]', 'IndustrySpecializedDbContext', 'db.Crops', 'AsNoTracking', 'pageSize')) {
  if (-not $industryAgricultureText.Contains($token)) { throw "Shared database agriculture publication coverage is missing: $token" }
}
if (-not $industryAgricultureText.Contains('db.FieldObservations') -or -not $industryAgricultureText.Contains('field-observations')) { throw 'Live agriculture field-observation projection is missing.' }
if (-not $industryAgricultureText.Contains('db.ExtensionFarmBoundaries') -or -not $industryAgricultureText.Contains('boundaries')) { throw 'Live agriculture boundary projection is missing.' }
if (-not $industryAgricultureText.Contains('H3Cell') -or -not $industryAgricultureText.Contains('h3/aggregate')) { throw 'Live agriculture H3 aggregation is missing.' }
if (-not $industryAgricultureText.Contains('digital-passports/{passportId}/origin') -or -not $industryAgricultureText.Contains('GeneralizeGeometry') -or -not $industryAgricultureText.Contains('H3Cells') -or -not $gatewayController.Contains('agriculture/digital-passports/{passportId}/origin')) { throw 'Public agriculture digital-passport origin projection is missing.' }
if (-not $gatewayProduction.Contains('ProjectionStoreBaseUrl')) { throw 'Production projection-store configuration is missing.' }
if (-not $tenantMiddleware.Contains('"/api/public/geospatial"')) { throw 'Tenant-neutral public geospatial route coverage is missing.' }
$satellitePage = Get-Content (Join-Path $ProjectRoot 'Pages/SatelliteTimeline.razor') -Raw
if ($satellitePage -match '@attribute\s+\[Authorize\]') { throw 'Satellite timeline must support anonymous access.' }
if (-not (Get-Content (Join-Path $ProjectRoot 'Pages\WaterCatchmentDetails.razor') -Raw).Contains('/water/catchments/{PublicId}')) { throw 'Public Water catchment details page is missing.' }
$gatewayControllerText = Get-Content (Join-Path $gatewayRoot 'Controllers/PublicGeospatialController.cs') -Raw
if (-not $gatewayControllerText.Contains('[AllowAnonymous]')) { throw 'Anonymous satellite scene endpoint coverage is missing.' }
if ($gatewayControllerText -match '\[Authorize\(Policy\s*=\s*"PublicGeospatialViewer"\)\]') { throw 'Public geospatial controller must not require authentication.' }
$industryPublicMining = Join-Path $ProjectRoot '..\..\Services\Industry.Specialized.Service\Industry.Specialized.Service.Api\Controllers\PublicMiningController.cs'
if (-not (Test-Path $industryPublicMining)) { throw 'Industry Specialized public mining controller is missing.' }
$industryMiningText = Get-Content $industryPublicMining -Raw
foreach ($token in @('[AllowAnonymous]', 'IndustrySpecializedDbContext', 'AsNoTracking', 'MiningLicenseStatus.Active', 'IsDeleted', 'pageSize')) {
  if (-not $industryMiningText.Contains($token)) { throw "Shared database mining publication coverage is missing: $token" }
}
$miningWriteController = Join-Path $ProjectRoot '..\..\Services\Industry.Specialized.Service\Industry.Specialized.Service.Api\Controllers\MiningController.cs'
$miningWriteText = Get-Content $miningWriteController -Raw
foreach ($token in @('GeometryJson', 'H3Cells', 'valid GeoJSON', '15-character H3')) {
  if (-not $miningWriteText.Contains($token)) { throw "Mining licence geometry/H3 write validation is missing: $token" }
}
$landscapePage = Get-Content (Join-Path $ProjectRoot 'Pages\LandscapeAnalysis.razor') -Raw
$landscapeApi = Get-Content (Join-Path $ProjectRoot '..\..\Services\Government.Intelligence.Service\Government.Intelligence.Service.Api\Controllers\PublicLandscapeAnalysisController.cs') -Raw
foreach ($token in @('/landscape-analysis', 'landscape-analysis-map', 'urban-expansion-candidate', 'land-degradation-candidate', 'api/public/geospatial/landscape-analysis')) {
  if (-not ($landscapePage + $landscapeApi + $gatewayControllerText).Contains($token)) { throw "Landscape analysis coverage is missing: $token" }
}
$mapInterop = Get-Content (Join-Path $ProjectRoot 'Services\Http\LeafletMapInteropService.cs') -Raw
$mapJs = Get-Content (Join-Path $ProjectRoot 'wwwroot\js\leafletMapInterop.js') -Raw
foreach ($token in @('PublicTileLayer', 'AddPmTilesLayerAsync', 'RemovePmTilesLayerAsync', 'addPmTilesLayer', 'removePmTilesLayer', 'ensurePmTilesRuntime', 'trusted HTTPS PMTiles runtime URL')) { if (-not ($mapInterop + $mapJs).Contains($token)) { throw "P10 PMTiles interop coverage is missing: $token" } }
foreach ($token in @('PublicMethodology', 'GetMethodologyAsync', 'landscape-analysis/methodology', 'DownloadMethodologyAsync')) { if (-not ($landscapePage + $landscapeApi + $gatewayControllerText + (Get-Content (Join-Path $ProjectRoot 'Services\Interfaces\IGeospatialServices.cs') -Raw)).Contains($token)) { throw "P10 methodology/download coverage is missing: $token" } }
foreach ($token in @('GetH3Async', 'landscape-analysis/h3', 'p10_h3_projection', 'RemoveLayerAsync', 'p10-h3')) { if (-not ($landscapePage + $landscapeApi + $gatewayControllerText + (Get-Content (Join-Path $ProjectRoot 'Services\Interfaces\IGeospatialServices.cs') -Raw) + (Get-Content (Join-Path $ProjectRoot '..\..\Services\Accounting.Database.Migrator\Data\MigrationFiles\019-p10-h3-projection.sql') -Raw)).Contains($token)) { throw "P10 H3 boundary coverage is missing: $token" } }
Write-Output "GeoAtlas implementation verification passed: $($required.Count) required artifacts and registrations found."
