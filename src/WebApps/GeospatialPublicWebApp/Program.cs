using Microsoft.AspNetCore.Components.Web;
using Microsoft.AspNetCore.Components.WebAssembly;
using Microsoft.AspNetCore.Components.WebAssembly.Hosting;
using Microsoft.FluentUI.AspNetCore.Components;
using GeospatialPublicWebApp;
using GeospatialPublicWebApp.Services;
using Microsoft.AspNetCore.Components.Authorization;
using Microsoft.AspNetCore.Components.WebAssembly.Authentication;
using GeospatialPublicWebApp.Services.Http;
using GeospatialPublicWebApp.Services.Interfaces;

var builder = WebAssemblyHostBuilder.CreateDefault(args);
builder.RootComponents.Add<App>("#app");
builder.RootComponents.Add<HeadOutlet>("head::after");
builder.Services.AddFluentUIComponents();
builder.Services.AddAuthorizationCore();
var configuration = builder.Configuration;
var hostBaseUri = new Uri(builder.HostEnvironment.BaseAddress);
var basePath = hostBaseUri.AbsolutePath.TrimEnd('/');
var requestedOidc = configuration.GetValue("Authentication:UseOidc", false);
var oidcAuthority = configuration["Authentication:Oidc:Authority"];
var oidcClientId = configuration["Authentication:Oidc:ClientId"];
var validOidcAuthority = Uri.TryCreate(oidcAuthority, UriKind.Absolute, out var parsedAuthority)
    && parsedAuthority.Scheme == Uri.UriSchemeHttps;
var useOidc = requestedOidc && validOidcAuthority && !string.IsNullOrWhiteSpace(oidcClientId);
var gatewayBaseUrl = configuration["Gateway:BaseUrl"] ?? "/api/";
var gatewayUri = ResolveGatewayUri(hostBaseUri, gatewayBaseUrl);
var remoteGatewayUnavailable = gatewayUri is null;
if (remoteGatewayUnavailable)
    Console.WriteLine("GeospatialPublicWebApp: Gateway:BaseUrl is missing or invalid; HTTP services remain enabled.");

var loginPath = $"{basePath}/authentication/login";
var logoutPath = $"{basePath}/authentication/logout";
builder.Services.AddSingleton(new GeospatialFeatureFlags
{
    UseOidc = useOidc,
    RemoteGatewayUnavailable = remoteGatewayUnavailable,
    BasePath = basePath,
    LoginPath = loginPath,
    LogoutPath = logoutPath
});

if (requestedOidc && !useOidc)
    Console.WriteLine("GeospatialPublicWebApp: OIDC was requested but has no valid HTTPS authority or client ID. Public-viewer authentication is used until configured.");

if (useOidc)
{
    builder.Services.AddOidcAuthentication(options =>
    {
        configuration.Bind("Authentication:Oidc", options.ProviderOptions);
        options.ProviderOptions.ResponseType = "code";
    });
}
else
{
    builder.Services.AddScoped<PublicViewerAuthenticationStateProvider>();
    builder.Services.AddScoped<AuthenticationStateProvider>(sp => sp.GetRequiredService<PublicViewerAuthenticationStateProvider>());
}
builder.Services.AddScoped<IPublicPublicationPolicy, PublicPublicationPolicy>();
builder.Services.AddScoped<IMapInteropService, LeafletMapInteropService>();
builder.Services.AddScoped<BottomPanelState>();
builder.Services.AddScoped<DetailDialogState>();
builder.Services.AddTransient<PublicViewerAuthorizationHandler>();
builder.Services.AddTransient<GeospatialGatewayResilienceHandler>();
builder.Services.AddHttpClient("GeospatialGateway", client =>
{
    client.BaseAddress = gatewayUri ?? new Uri(hostBaseUri, "/api/");
    client.Timeout = TimeSpan.FromSeconds(12);
}).AddHttpMessageHandler<GeospatialGatewayResilienceHandler>()
  .AddHttpMessageHandler<PublicViewerAuthorizationHandler>();
builder.Services.AddGeospatialDataServices();

await builder.Build().RunAsync();

static Uri? ResolveGatewayUri(Uri hostBaseUri, string configuredBaseUrl)
{
    if (string.IsNullOrWhiteSpace(configuredBaseUrl)) return null;
    return Uri.TryCreate(configuredBaseUrl, UriKind.Absolute, out var absolute)
        ? absolute
        : Uri.TryCreate(hostBaseUri, configuredBaseUrl, out var relative) ? relative : null;
}

