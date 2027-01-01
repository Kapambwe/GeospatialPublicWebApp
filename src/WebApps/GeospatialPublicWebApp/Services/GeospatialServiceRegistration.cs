using GeospatialPublicWebApp.Services.Http;
using GeospatialPublicWebApp.Services.Interfaces;
using Microsoft.Extensions.DependencyInjection;

namespace GeospatialPublicWebApp.Services;

/// <summary>
/// Registers one consistent implementation set for the application's geospatial APIs.
/// Registers the published-data HTTP providers used by the application.
/// </summary>
public static class GeospatialServiceRegistration
{
    public static IServiceCollection AddGeospatialDataServices(this IServiceCollection services)
    {
        services.AddScoped<IAgricultureService, HttpAgricultureService>();
        services.AddScoped<IWaterService, HttpWaterService>();
        services.AddScoped<IMiningService, HttpMiningService>();
        services.AddScoped<IForestService, HttpForestService>();
        services.AddScoped<IForestCarbonService, HttpForestCarbonService>();
        services.AddScoped<IForestInitiativeService, HttpForestInitiativeService>();
        services.AddScoped<IPublicReportService, HttpPublicReportService>();
        services.AddScoped<IGeospatialCatalogueService, HttpGeospatialCatalogueService>();
        services.AddScoped<IGeospatialLayerService, HttpGeospatialLayerService>();
        services.AddScoped<IGeospatialAnalysisService, HttpGeospatialAnalysisService>();
        services.AddScoped<ILandscapeAnalysisService, HttpLandscapeAnalysisService>();
        services.AddScoped<IEncroachmentService, HttpEncroachmentService>();
        services.AddScoped<ILandService, HttpLandService>();
        services.AddScoped<ISatelliteImageryService, HttpSatelliteImageryService>();

        return services;
    }
}
