using Microsoft.JSInterop;
using GeospatialPublicWebApp.Models;
using GeospatialPublicWebApp.Services.Interfaces;

namespace GeospatialPublicWebApp.Services.Http;

public sealed class LeafletMapInteropService(IJSRuntime js) : IMapInteropService, IAsyncDisposable
{
    private readonly Lazy<Task<IJSObjectReference>> module = new(() => js.InvokeAsync<IJSObjectReference>("import", "./js/leafletMapInterop.js").AsTask());
    private async Task<IJSObjectReference> Module() => await module.Value;
    public async ValueTask InitializeAsync(string mapElementId, MapOptions options) => await (await Module()).InvokeVoidAsync("initialize", mapElementId, options);
    public async ValueTask SetViewAsync(string mapElementId, double latitude, double longitude, int zoom) => await (await Module()).InvokeVoidAsync("setView", mapElementId, latitude, longitude, zoom);
    public async ValueTask AddGeoJsonAsync(string mapElementId, string layerId, GeoJsonFeatureCollection data, LayerStyle style) => await (await Module()).InvokeVoidAsync("addGeoJson", mapElementId, layerId, data, style);
    public async ValueTask SetLayerOpacityAsync(string mapElementId, string layerId, double opacity) => await (await Module()).InvokeVoidAsync("setLayerOpacity", mapElementId, layerId, opacity);
    public async ValueTask SetLayerOrderAsync(string mapElementId, string layerId, int order) => await (await Module()).InvokeVoidAsync("setLayerOrder", mapElementId, layerId, order);
    public async ValueTask AddRasterLayerAsync(string mapElementId, string layerId, string tileUrl, string attribution, double opacity = 1) => await (await Module()).InvokeVoidAsync("addRasterLayer", mapElementId, layerId, tileUrl, attribution, opacity);
    public async ValueTask AddPmTilesLayerAsync(string mapElementId, PublicTileLayer layer) => await (await Module()).InvokeVoidAsync("addPmTilesLayer", mapElementId, layer);
    public async ValueTask SetRasterOpacityAsync(string mapElementId, string layerId, double opacity) => await (await Module()).InvokeVoidAsync("setRasterOpacity", mapElementId, layerId, opacity);
    public async ValueTask SetRasterComparePositionAsync(string mapElementId, string layerId, double position) => await (await Module()).InvokeVoidAsync("setRasterComparePosition", mapElementId, layerId, position);
    public async ValueTask RemoveRasterLayerAsync(string mapElementId, string layerId) => await (await Module()).InvokeVoidAsync("removeRasterLayer", mapElementId, layerId);
    public async ValueTask RemovePmTilesLayerAsync(string mapElementId, string layerId) => await (await Module()).InvokeVoidAsync("removePmTilesLayer", mapElementId, layerId);
    public async ValueTask RemoveLayerAsync(string mapElementId, string layerId) => await (await Module()).InvokeVoidAsync("removeLayer", mapElementId, layerId);
    public async ValueTask FitBoundsAsync(string mapElementId, GeoBoundingBox bounds) => await (await Module()).InvokeVoidAsync("fitBounds", mapElementId, bounds);
    public async ValueTask ClearAsync(string mapElementId) => await (await Module()).InvokeVoidAsync("clear", mapElementId);
    public async ValueTask DisposeMapAsync(string mapElementId) => await (await Module()).InvokeVoidAsync("dispose", mapElementId);
    public async ValueTask DownloadTextAsync(string fileName, string content, string contentType = "application/geo+json") => await (await Module()).InvokeVoidAsync("downloadText", fileName, content, contentType);
    public async ValueTask SyncUrlHashAsync(string mapElementId, object state) => await (await Module()).InvokeVoidAsync("syncUrlHash", mapElementId, state);
    public async ValueTask RegisterMapClickAsync<T>(string mapElementId, DotNetObjectReference<T> dotNetRef) where T : class => await (await Module()).InvokeVoidAsync("registerMapClick", mapElementId, dotNetRef);
    public async ValueTask InvalidateSizeAsync(string mapElementId) => await (await Module()).InvokeVoidAsync("invalidateSize", mapElementId);
    public async ValueTask AttachBottomPanelResizerAsync(string handleElementId, string mapElementId) => await (await Module()).InvokeVoidAsync("attachBottomPanelResizer", handleElementId, mapElementId);
    public async ValueTask ZoomInAsync(string mapElementId) => await (await Module()).InvokeVoidAsync("zoomIn", mapElementId);
    public async ValueTask ZoomOutAsync(string mapElementId) => await (await Module()).InvokeVoidAsync("zoomOut", mapElementId);
    public async ValueTask ResetNativeZoomAsync(string mapElementId) => await (await Module()).InvokeVoidAsync("resetNativeZoom", mapElementId);
    public async ValueTask CopyShareUrlAsync() => await (await Module()).InvokeVoidAsync("copyShareUrl");
    public async ValueTask RegisterZoomListenerAsync<T>(string mapElementId, DotNetObjectReference<T> dotNetRef) where T : class => await (await Module()).InvokeVoidAsync("registerZoomListener", mapElementId, dotNetRef);
    public async ValueTask DisposeAsync() { if (module.IsValueCreated) await (await module.Value).DisposeAsync(); }
}
