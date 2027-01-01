using System.Net.Http.Headers;
using Microsoft.AspNetCore.Components.Authorization;
using Microsoft.AspNetCore.Components.WebAssembly.Authentication;
using Microsoft.Extensions.DependencyInjection;

namespace GeospatialPublicWebApp.Services.Http;

public sealed class PublicViewerAuthorizationHandler(AuthenticationStateProvider authentication, IServiceProvider services) : DelegatingHandler
{
    protected override async Task<HttpResponseMessage> SendAsync(HttpRequestMessage request, CancellationToken cancellationToken)
    {
        var state = await authentication.GetAuthenticationStateAsync();
        if (state.User.Identity?.IsAuthenticated == true)
        {
            request.Headers.TryAddWithoutValidation("X-GeoAtlas-Scope", "public-geospatial-read");
            var token = state.User.FindFirst("access_token")?.Value;
            if (string.IsNullOrWhiteSpace(token) && services.GetService<IAccessTokenProvider>() is { } tokenProvider)
            {
                var accessToken = await tokenProvider.RequestAccessToken();
                if (accessToken.TryGetToken(out var oidcToken)) token = oidcToken.Value;
            }
            if (!string.IsNullOrWhiteSpace(token)) request.Headers.Authorization = new AuthenticationHeaderValue("Bearer", token);
        }
        return await base.SendAsync(request, cancellationToken);
    }
}
