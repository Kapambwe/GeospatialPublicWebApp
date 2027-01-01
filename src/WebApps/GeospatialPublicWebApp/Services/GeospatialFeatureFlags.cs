namespace GeospatialPublicWebApp.Services;

public sealed class GeospatialFeatureFlags
{
    public bool UseOidc { get; init; }
    public bool RemoteGatewayUnavailable { get; init; }
    public string BasePath { get; init; } = string.Empty;
    public string LoginPath { get; init; } = "/authentication/login";
    public string LogoutPath { get; init; } = "/authentication/logout";
}
