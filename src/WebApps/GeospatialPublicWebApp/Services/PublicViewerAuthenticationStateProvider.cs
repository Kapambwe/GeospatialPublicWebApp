using System.Security.Claims;
using Microsoft.AspNetCore.Components.Authorization;
using Microsoft.JSInterop;

namespace GeospatialPublicWebApp.Services;

public sealed class PublicViewerAuthenticationStateProvider(IJSRuntime js) : AuthenticationStateProvider
{
    private static readonly AuthenticationState Anonymous = new(new ClaimsPrincipal(new ClaimsIdentity()));
    private AuthenticationState current = Anonymous;
    public override async Task<AuthenticationState> GetAuthenticationStateAsync()
    {
        var session = await js.InvokeAsync<string?>("localStorage.getItem", "geoatlas.public.viewer");
        if (session == "signed-in") current = new(new ClaimsPrincipal(new ClaimsIdentity([new Claim(ClaimTypes.Name, "Public viewer"), new Claim("scope", "public-geospatial-read")], "GeoAtlas")));
        return current;
    }
    public async Task SignInAsync() { await js.InvokeVoidAsync("localStorage.setItem", "geoatlas.public.viewer", "signed-in"); current = new(new ClaimsPrincipal(new ClaimsIdentity([new Claim(ClaimTypes.Name, "Public viewer"), new Claim("scope", "public-geospatial-read")], "GeoAtlas"))); NotifyAuthenticationStateChanged(Task.FromResult(current)); }
    public async Task SignOutAsync() { await js.InvokeVoidAsync("localStorage.removeItem", "geoatlas.public.viewer"); current = Anonymous; NotifyAuthenticationStateChanged(Task.FromResult(current)); }
}
