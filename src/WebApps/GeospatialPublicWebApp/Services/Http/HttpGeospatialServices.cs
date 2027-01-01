using System.Net.Http.Json;
using System.Text.Json;
using System.Text.Json.Serialization;
using GeospatialPublicWebApp.Models;
using GeospatialPublicWebApp.Services.Interfaces;

namespace GeospatialPublicWebApp.Services.Http;

public abstract class HttpGeospatialService(IHttpClientFactory clients)
{
    private static readonly JsonSerializerOptions ResponseJsonOptions = new(JsonSerializerDefaults.Web)
    {
        Converters = { new JsonStringEnumConverter() }
    };

    protected HttpClient Client => clients.CreateClient("GeospatialGateway");

    protected Task<T?> GetFromJsonAsync<T>(string? requestUri, CancellationToken cancellationToken = default)
        => Client.GetFromJsonAsync<T>(requestUri, ResponseJsonOptions, cancellationToken);
}
public sealed class HttpPublicReportService(IHttpClientFactory clients) : HttpGeospatialService(clients), IPublicReportService
{
    public async Task<IReadOnlyList<PublicReport>> GetPublishedAsync(CancellationToken cancellationToken = default) => await GetFromJsonAsync<IReadOnlyList<PublicReport>>("public/geospatial/reports", cancellationToken) ?? [];
    public Task<PublicReport?> GetAsync(string reportId, CancellationToken cancellationToken = default) => GetFromJsonAsync<PublicReport>($"public/geospatial/reports/{Uri.EscapeDataString(reportId)}", cancellationToken);
}
public sealed class HttpLandscapeAnalysisService(IHttpClientFactory clients) : HttpGeospatialService(clients), ILandscapeAnalysisService
{
    public async Task<IReadOnlyList<LandscapeAnalysisItem>> GetAsync(string? indicator = null, int limit = 250, CancellationToken cancellationToken = default)
        => await GetFromJsonAsync<IReadOnlyList<LandscapeAnalysisItem>>($"public/geospatial/landscape-analysis/analysis?limit={Math.Clamp(limit, 1, 500)}&indicator={Uri.EscapeDataString(indicator ?? string.Empty)}", cancellationToken) ?? [];
    public Task<PublicMethodology?> GetMethodologyAsync(string indicator, CancellationToken cancellationToken = default)
        => GetFromJsonAsync<PublicMethodology>($"public/geospatial/landscape-analysis/methodology?indicator={Uri.EscapeDataString(indicator)}", cancellationToken);
    public async Task<IReadOnlyList<LandscapeH3Cell>> GetH3Async(string? indicator = null, int resolution = 8, CancellationToken cancellationToken = default)
        => await GetFromJsonAsync<IReadOnlyList<LandscapeH3Cell>>($"public/geospatial/landscape-analysis/h3?indicator={Uri.EscapeDataString(indicator ?? string.Empty)}&resolution={Math.Clamp(resolution, 0, 15)}", cancellationToken) ?? [];
    public async Task<IReadOnlyList<LandscapeQualityReport>> GetQualityAsync(CancellationToken cancellationToken = default)
        => await GetFromJsonAsync<IReadOnlyList<LandscapeQualityReport>>("public/geospatial/landscape-analysis/quality", cancellationToken) ?? [];
    public Task<LandscapeQualityReportDocument?> GetQualityReportAsync(CancellationToken cancellationToken = default)
        => GetFromJsonAsync<LandscapeQualityReportDocument>("public/geospatial/landscape-analysis/quality-report", cancellationToken);
    public async Task<IReadOnlyList<LandscapeLineageItem>> GetLineageAsync(string? indicator = null, CancellationToken cancellationToken = default)
        => await GetFromJsonAsync<IReadOnlyList<LandscapeLineageItem>>($"public/geospatial/landscape-analysis/lineage?indicator={Uri.EscapeDataString(indicator ?? string.Empty)}", cancellationToken) ?? [];
    public async Task<IReadOnlyList<LandscapeIntegration>> GetIntegrationsAsync(CancellationToken cancellationToken = default)
        => await GetFromJsonAsync<IReadOnlyList<LandscapeIntegration>>("public/geospatial/landscape-analysis/integrations", cancellationToken) ?? [];
    public async Task<IReadOnlyList<LandscapeInfrastructureAsset>> GetInfrastructureAsync(string? assetType = null, CancellationToken cancellationToken = default)
    {
        var collection = await GetFromJsonAsync<LandscapeInfrastructureFeatureCollection>($"public/geospatial/landscape-analysis/infrastructure/analysis?limit=5000&assetType={Uri.EscapeDataString(assetType ?? string.Empty)}", cancellationToken);
        return collection?.Features.Select(feature => new LandscapeInfrastructureAsset(feature.Id, feature.Properties.AssetType, feature.Properties.ServiceStatus, feature.Properties.ConditionStatus, feature.Properties.AccessibilityScore, feature.Properties.AccessibilityClass, feature.Properties.PopulationReference, feature.Properties.ObservedAt, feature.Properties.QualityStatus)).ToArray() ?? [];
    }
    public async Task<IReadOnlyList<LandscapeDegradationObservation>> GetDegradationAsync(CancellationToken cancellationToken = default)
        => await GetFromJsonAsync<IReadOnlyList<LandscapeDegradationObservation>>("public/geospatial/landscape-analysis/degradation?limit=5000", cancellationToken) ?? [];
    public async Task<IReadOnlyList<AuthoritativeLandscapeLayer>> GetLayersAsync(CancellationToken cancellationToken = default)
        => await GetFromJsonAsync<IReadOnlyList<AuthoritativeLandscapeLayer>>("public/geospatial/landscape-analysis/layers", cancellationToken) ?? [];
}
public sealed class HttpGeospatialCatalogueService(IHttpClientFactory clients) : HttpGeospatialService(clients), IGeospatialCatalogueService
{
    public async Task<PagedResult<PublicCatalogueItem>> SearchAsync(CatalogueQuery query, CancellationToken cancellationToken = default) => await GetFromJsonAsync<PagedResult<PublicCatalogueItem>>($"public/geospatial/catalogue?page={query.Page}&pageSize={query.PageSize}&search={Uri.EscapeDataString(query.Search ?? string.Empty)}", cancellationToken) ?? new([], 0, query.Page, query.PageSize);
    public Task<PublicCatalogueItem?> GetAsync(string publicId, CancellationToken cancellationToken = default) => GetFromJsonAsync<PublicCatalogueItem>($"public/geospatial/catalogue/{Uri.EscapeDataString(publicId)}", cancellationToken);
}
public sealed class HttpAgricultureService(IHttpClientFactory clients) : HttpGeospatialService(clients), IAgricultureService
{
    public async Task<PagedResult<PublicGeoFeature<AgricultureProperties>>> SearchObservationsAsync(SpatialQuery query, CancellationToken cancellationToken = default) => await GetFromJsonAsync<PagedResult<PublicGeoFeature<AgricultureProperties>>>($"public/geospatial/agriculture/observations?page={query.Page}&pageSize={query.PageSize}", cancellationToken) ?? new([], 0, query.Page, query.PageSize);
    public async Task<PagedResult<AgricultureFieldObservation>> SearchFieldObservationsAsync(SpatialQuery query, CancellationToken cancellationToken = default) => await GetFromJsonAsync<PagedResult<AgricultureFieldObservation>>($"public/geospatial/agriculture/field-observations?page={query.Page}&pageSize={query.PageSize}", cancellationToken) ?? new([], 0, query.Page, query.PageSize);
    public async Task<PagedResult<AgriculturePublicBoundary>> SearchBoundariesAsync(SpatialQuery query, CancellationToken cancellationToken = default) => await GetFromJsonAsync<PagedResult<AgriculturePublicBoundary>>($"public/geospatial/agriculture/boundaries?page={query.Page}&pageSize={query.PageSize}", cancellationToken) ?? new([], 0, query.Page, query.PageSize);
    public Task<AgriculturePassportOrigin?> GetPassportOriginAsync(string passportId, CancellationToken cancellationToken = default) => GetFromJsonAsync<AgriculturePassportOrigin>($"public/geospatial/agriculture/digital-passports/{Uri.EscapeDataString(passportId)}/origin", cancellationToken);
}
public sealed class HttpWaterService(IHttpClientFactory clients) : HttpGeospatialService(clients), IWaterService
{
    public async Task<PagedResult<PublicWaterbody>> SearchWaterbodiesAsync(string? search = null, CancellationToken cancellationToken = default) => await GetFromJsonAsync<PagedResult<PublicWaterbody>>($"public/geospatial/water/waterbodies?search={Uri.EscapeDataString(search ?? string.Empty)}", cancellationToken) ?? new([], 0, 1, 25);
    public Task<PublicWaterbody?> GetWaterbodyAsync(string publicId, CancellationToken cancellationToken = default) => GetFromJsonAsync<PublicWaterbody>($"public/geospatial/water/waterbodies/{Uri.EscapeDataString(publicId)}", cancellationToken);
    public async Task<PagedResult<PublicWaterObservation>> SearchObservationsAsync(string? waterbodyPublicId = null, DateTimeOffset? from = null, DateTimeOffset? to = null, CancellationToken cancellationToken = default) => await GetFromJsonAsync<PagedResult<PublicWaterObservation>>($"public/geospatial/water/observations?waterbodyPublicId={Uri.EscapeDataString(waterbodyPublicId ?? string.Empty)}&from={Uri.EscapeDataString(from?.ToString("O") ?? string.Empty)}&to={Uri.EscapeDataString(to?.ToString("O") ?? string.Empty)}", cancellationToken) ?? new([], 0, 1, 100);
    public async Task<PublicWaterQualitySummary> GetQualitySummaryAsync(CancellationToken cancellationToken = default) => await GetFromJsonAsync<PublicWaterQualitySummary>("public/geospatial/water/quality-summary", cancellationToken) ?? new(null, 0, null, null, 0, null, DataQuality.Estimated, []);
    public async Task<PublicWaterLevelSummary> GetLevelSummaryAsync(CancellationToken cancellationToken = default) => await GetFromJsonAsync<PublicWaterLevelSummary>("public/geospatial/water/level-summary", cancellationToken) ?? new(null, 0, null, null, null, null, null, DataQuality.Estimated, []);
    public async Task<PublicWaterRiskSummary> GetRiskSummaryAsync(CancellationToken cancellationToken = default) => await GetFromJsonAsync<PublicWaterRiskSummary>("public/geospatial/water/risk-summary", cancellationToken) ?? new(null, 0, 0, 0, "Unknown", null, DataQuality.Estimated);
    public async Task<PublicWaterIndicators> GetIndicatorsAsync(CancellationToken cancellationToken = default) => await GetFromJsonAsync<PublicWaterIndicators>("public/geospatial/water/indicators", cancellationToken) ?? new(null, null, "hectares", "Unavailable", null, "Unavailable", null, "Unavailable", "Not assessed", "Unknown", "Not assessed", "Unavailable", 0, "Estimated", "No indicator data available.");
    public async Task<IReadOnlyList<PublicWaterAnalysisProduct>> GetAnalysisProductsAsync(CancellationToken cancellationToken = default) => await GetFromJsonAsync<IReadOnlyList<PublicWaterAnalysisProduct>>("public/geospatial/water/analysis-products", cancellationToken) ?? [];
    public async Task<IReadOnlyList<PublicWaterCatchment>> GetCatchmentsAsync(CancellationToken cancellationToken = default) => await GetFromJsonAsync<IReadOnlyList<PublicWaterCatchment>>("public/geospatial/water/catchments", cancellationToken) ?? [];
    public Task<PublicWaterCatchmentDetail?> GetCatchmentAsync(string publicId, DateTimeOffset? from = null, DateTimeOffset? to = null, CancellationToken cancellationToken = default) => GetFromJsonAsync<PublicWaterCatchmentDetail>($"public/geospatial/water/catchments/{Uri.EscapeDataString(publicId)}?from={Uri.EscapeDataString(from?.ToString("O") ?? string.Empty)}&to={Uri.EscapeDataString(to?.ToString("O") ?? string.Empty)}", cancellationToken);
    public async Task<PagedResult<PublicWaterFeature>> SearchFeaturesAsync(string? type = null, string? search = null, CancellationToken cancellationToken = default) => await GetFromJsonAsync<PagedResult<PublicWaterFeature>>($"public/geospatial/water/features?type={Uri.EscapeDataString(type ?? string.Empty)}&search={Uri.EscapeDataString(search ?? string.Empty)}", cancellationToken) ?? new([], 0, 1, 100);
    public async Task<PagedResult<PublicWaterGeometry>> SearchGeometriesAsync(string? type = null, string? search = null, CancellationToken cancellationToken = default) => await GetFromJsonAsync<PagedResult<PublicWaterGeometry>>($"public/geospatial/water/geometries?type={Uri.EscapeDataString(type ?? string.Empty)}&search={Uri.EscapeDataString(search ?? string.Empty)}", cancellationToken) ?? new([], 0, 1, 100);
    public async Task<IReadOnlyList<PublicWaterH3Cell>> GetH3Async(int resolution = 8, CancellationToken cancellationToken = default) => await GetFromJsonAsync<IReadOnlyList<PublicWaterH3Cell>>($"public/geospatial/water/h3?resolution={Math.Clamp(resolution, 0, 15)}", cancellationToken) ?? [];
}
public sealed class HttpMiningService(IHttpClientFactory clients) : HttpGeospatialService(clients), IMiningService
{
    public async Task<PagedResult<MiningPublicBlock>> SearchBlocksAsync(string? search = null, CancellationToken cancellationToken = default) => await GetFromJsonAsync<PagedResult<MiningPublicBlock>>($"public/geospatial/mining/blocks?search={Uri.EscapeDataString(search ?? string.Empty)}", cancellationToken) ?? new([], 0, 1, 25);
    public async Task<IReadOnlyList<MiningDisturbanceObservation>> GetDisturbanceAsync(string? blockPublicId = null, CancellationToken cancellationToken = default) => await GetFromJsonAsync<List<MiningDisturbanceObservation>>($"public/geospatial/mining/disturbance?blockPublicId={Uri.EscapeDataString(blockPublicId ?? string.Empty)}", cancellationToken) ?? [];
    public async Task<IReadOnlyList<MiningComplianceSnapshot>> GetComplianceAsync(string? blockPublicId = null, CancellationToken cancellationToken = default) => await GetFromJsonAsync<List<MiningComplianceSnapshot>>($"public/geospatial/mining/compliance?blockPublicId={Uri.EscapeDataString(blockPublicId ?? string.Empty)}", cancellationToken) ?? [];
    public async Task<IReadOnlyList<MiningProductivityObservation>> GetProductivityAsync(string? blockPublicId = null, CancellationToken cancellationToken = default) => await GetFromJsonAsync<List<MiningProductivityObservation>>($"public/geospatial/mining/productivity?blockPublicId={Uri.EscapeDataString(blockPublicId ?? string.Empty)}", cancellationToken) ?? [];
    public async Task<IReadOnlyList<MiningAlternativeCauseAssessment>> GetAlternativeCausesAsync(string? blockPublicId = null, CancellationToken cancellationToken = default) => await GetFromJsonAsync<List<MiningAlternativeCauseAssessment>>($"public/geospatial/mining/alternative-causes?blockPublicId={Uri.EscapeDataString(blockPublicId ?? string.Empty)}", cancellationToken) ?? [];
    public async Task<IReadOnlyList<MiningH3BoundaryCell>> GetH3Async(int resolution = 8, CancellationToken cancellationToken = default) => await GetFromJsonAsync<List<MiningH3BoundaryCell>>($"public/geospatial/mining/h3?resolution={Math.Clamp(resolution, 0, 15)}", cancellationToken) ?? [];
    public async Task<IReadOnlyList<MiningRasterTimelineScene>> GetRasterTimelineAsync(string? blockPublicId = null, CancellationToken cancellationToken = default) => await GetFromJsonAsync<List<MiningRasterTimelineScene>>($"public/geospatial/mining/raster-timeline?blockPublicId={Uri.EscapeDataString(blockPublicId ?? string.Empty)}", cancellationToken) ?? [];
}
public sealed class HttpForestService(IHttpClientFactory clients) : HttpGeospatialService(clients), IForestService
{
    public async Task<PagedResult<ForestManagedArea>> SearchManagedAreasAsync(string? search = null, CancellationToken cancellationToken = default) => await GetFromJsonAsync<PagedResult<ForestManagedArea>>($"public/geospatial/forest/managed-areas?search={Uri.EscapeDataString(search ?? string.Empty)}", cancellationToken) ?? new([], 0, 1, 25);
}
public sealed class HttpForestCarbonService(IHttpClientFactory clients) : HttpGeospatialService(clients), IForestCarbonService
{
    public async Task<IReadOnlyList<PublicForestCarbonProject>> SearchProjectsAsync(string? status = null, string? province = null, CancellationToken cancellationToken = default) => await GetFromJsonAsync<IReadOnlyList<PublicForestCarbonProject>>($"public/geospatial/forest/carbon-projects?status={Uri.EscapeDataString(status ?? string.Empty)}&province={Uri.EscapeDataString(province ?? string.Empty)}", cancellationToken) ?? [];
    public async Task<IReadOnlyList<PublicForestCarbonCredit>> SearchCreditsAsync(string? status = null, int? vintageYear = null, CancellationToken cancellationToken = default) => await GetFromJsonAsync<IReadOnlyList<PublicForestCarbonCredit>>($"public/geospatial/forest/carbon-credits?status={Uri.EscapeDataString(status ?? string.Empty)}&vintageYear={vintageYear?.ToString() ?? string.Empty}", cancellationToken) ?? [];
    public async Task<IReadOnlyList<PublicForestCarbonControl>> GetAccountingControlsAsync(string publicId, CancellationToken cancellationToken = default) => await GetFromJsonAsync<IReadOnlyList<PublicForestCarbonControl>>($"public/geospatial/forest/initiatives/{Uri.EscapeDataString(publicId)}/carbon-accounting", cancellationToken) ?? [];
}
public sealed class HttpForestInitiativeService(IHttpClientFactory clients) : HttpGeospatialService(clients), IForestInitiativeService
{
    public async Task<PagedResult<PublicForestInitiative>> SearchAsync(string? search = null, string? theme = null, string? status = null, CancellationToken cancellationToken = default) => await GetFromJsonAsync<PagedResult<PublicForestInitiative>>($"public/geospatial/forest/initiatives?search={Uri.EscapeDataString(search ?? string.Empty)}&theme={Uri.EscapeDataString(theme ?? string.Empty)}&status={Uri.EscapeDataString(status ?? string.Empty)}", cancellationToken) ?? new([], 0, 1, 25);
    public Task<PublicForestInitiativeDetail?> GetAsync(string publicId, CancellationToken cancellationToken = default) => GetFromJsonAsync<PublicForestInitiativeDetail>($"public/geospatial/forest/initiatives/{Uri.EscapeDataString(publicId)}", cancellationToken);
    public async Task<IReadOnlyList<PublicForestMrvEvidence>> GetMrvEvidenceAsync(string publicId, CancellationToken cancellationToken = default) => await GetFromJsonAsync<IReadOnlyList<PublicForestMrvEvidence>>($"public/geospatial/forest/initiatives/{Uri.EscapeDataString(publicId)}/mrv-evidence", cancellationToken) ?? [];
}

public sealed class HttpGeospatialLayerService(IHttpClientFactory clients) : HttpGeospatialService(clients), IGeospatialLayerService
{
    public async Task<IReadOnlyList<PublicMapLayer>> GetLayersAsync(CancellationToken cancellationToken = default) => await GetFromJsonAsync<IReadOnlyList<PublicMapLayer>>("public/geospatial/layers", cancellationToken) ?? [];
    public async Task<GeoJsonFeatureCollection> QueryLayerAsync(string layerId, SpatialQuery query, CancellationToken cancellationToken = default) => await GetFromJsonAsync<GeoJsonFeatureCollection>($"public/geospatial/layers/{Uri.EscapeDataString(layerId)}/features", cancellationToken) ?? new(Array.Empty<System.Text.Json.JsonElement>());
}
public sealed class HttpGeospatialAnalysisService(IHttpClientFactory clients) : HttpGeospatialService(clients), IGeospatialAnalysisService
{
    public async Task<SpatialAnalysisResult> AnalyseAsync(SpatialAnalysisRequest request, CancellationToken cancellationToken = default) { using var response = await Client.PostAsJsonAsync("public/geospatial/analysis", request, cancellationToken); response.EnsureSuccessStatusCode(); return await response.Content.ReadFromJsonAsync<SpatialAnalysisResult>(cancellationToken) ?? throw new InvalidOperationException("Empty analysis response."); }
}
public sealed class HttpEncroachmentService(IHttpClientFactory clients) : HttpGeospatialService(clients), IEncroachmentService
{
    public async Task<EncroachmentSummary> GetSummaryAsync(SpatialQuery query, CancellationToken cancellationToken = default) => await GetFromJsonAsync<EncroachmentSummary>("public/geospatial/encroachment/summary", cancellationToken) ?? new(0, 0, 0, 0, 0);
    public async Task<PagedResult<PublicGeoFeature<EncroachmentProperties>>> SearchAsync(SpatialQuery query, CancellationToken cancellationToken = default) => await GetFromJsonAsync<PagedResult<PublicGeoFeature<EncroachmentProperties>>>("public/geospatial/encroachment/alerts", cancellationToken) ?? new([], 0, query.Page, query.PageSize);
}
public sealed class HttpLandService(IHttpClientFactory clients) : HttpGeospatialService(clients), ILandService
{
    public async Task<PagedResult<PublicLandParcel>> SearchParcelsAsync(string? search = null, CancellationToken cancellationToken = default) => await GetFromJsonAsync<PagedResult<PublicLandParcel>>($"public/geospatial/land/parcels?search={Uri.EscapeDataString(search ?? string.Empty)}", cancellationToken) ?? new([], 0, 1, 25);
    public Task<PublicLandParcelDetail?> GetParcelAsync(string publicId, CancellationToken cancellationToken = default) => GetFromJsonAsync<PublicLandParcelDetail>($"public/geospatial/land/parcels/{Uri.EscapeDataString(publicId)}", cancellationToken);
    public async Task<PagedResult<PublicLandApplication>> SearchApplicationsAsync(string? search = null, CancellationToken cancellationToken = default) => await GetFromJsonAsync<PagedResult<PublicLandApplication>>($"public/geospatial/land/applications?search={Uri.EscapeDataString(search ?? string.Empty)}", cancellationToken) ?? new([], 0, 1, 25);
    public async Task<PagedResult<PublicLandDispute>> SearchDisputesAsync(string? search = null, CancellationToken cancellationToken = default) => await GetFromJsonAsync<PagedResult<PublicLandDispute>>($"public/geospatial/land/disputes?search={Uri.EscapeDataString(search ?? string.Empty)}", cancellationToken) ?? new([], 0, 1, 25);
    public async Task<PagedResult<PublicLandConflict>> SearchConflictsAsync(string? search = null, CancellationToken cancellationToken = default) => await GetFromJsonAsync<PagedResult<PublicLandConflict>>($"public/geospatial/land/conflicts?search={Uri.EscapeDataString(search ?? string.Empty)}", cancellationToken) ?? new([], 0, 1, 25);
    public async Task<PublicLandSummary> GetSummaryAsync(CancellationToken cancellationToken = default) => await GetFromJsonAsync<PublicLandSummary>("public/geospatial/land/summary", cancellationToken) ?? new(0, 0, 0, 0, 0, DataQuality.Estimated, DateTimeOffset.UtcNow);
    public async Task<IReadOnlyList<PublicLandH3Cell>> GetH3Async(int resolution = 8, CancellationToken cancellationToken = default) => await GetFromJsonAsync<IReadOnlyList<PublicLandH3Cell>>($"public/geospatial/land/h3?resolution={Math.Clamp(resolution, 0, 15)}", cancellationToken) ?? [];
}
public sealed class HttpSatelliteImageryService(IHttpClientFactory clients) : HttpGeospatialService(clients), ISatelliteImageryService
{
    public async Task<IReadOnlyList<SatelliteScene>> GetScenesAsync(GeoBoundingBox extent, DateTimeOffset from, DateTimeOffset to, CancellationToken cancellationToken = default, string? domain = null) => await GetFromJsonAsync<IReadOnlyList<SatelliteScene>>($"public/geospatial/satellite/scenes?west={extent.West}&south={extent.South}&east={extent.East}&north={extent.North}&from={Uri.EscapeDataString(from.ToString("O"))}&to={Uri.EscapeDataString(to.ToString("O"))}&domain={Uri.EscapeDataString(domain ?? string.Empty)}", cancellationToken) ?? [];
}
