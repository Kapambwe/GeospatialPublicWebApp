const maps = new Map();
let bottomPanelViewportResizeListenerAttached = false;

export function initialize(id, options) {
  const element = document.getElementById(id);
  if (!element) throw new Error(`Map element '${id}' was not found.`);
  dispose(id);
  const map = L.map(element, { zoomControl: true, preferCanvas: true, attributionControl: true })
    .setView([options.latitude, options.longitude], options.zoom);
  L.tileLayer(options.tileUrl, {
    maxZoom: options.maxZoom ?? 19,
    attribution: options.attribution,
    crossOrigin: true
  }).addTo(map);
  maps.set(id, { map, layers: new Map(), panes: new Map(), mapClickHandler: null });
  // Blazor may render the map after a layout transition; recalculate its size.
  requestAnimationFrame(() => map.invalidateSize({ pan: false }));
}

export function setView(id, latitude, longitude, zoom) {
  maps.get(id)?.map.setView([latitude, longitude], zoom, { animate: false });
}

export function projectLatLngToContainerPoint(id, latitude, longitude) {
  const map = maps.get(id)?.map;
  if (!map) throw new Error(`Map '${id}' is not initialized.`);
  const point = map.latLngToContainerPoint([latitude, longitude]);
  return { x: point.x, y: point.y };
}

export function addGeoJson(id, layerId, data, style) {
  const state = maps.get(id);
  if (!state) throw new Error(`Map '${id}' is not initialized.`);
  removeLayer(id, layerId);
    const layerStyle = {
    strokeColor: '#36d6c3', fillColor: '#36d6c3', fillOpacity: 0.28,
    weight: 2, pointRadius: 6, ...(style ?? {})
  };
  const featureFillColor = feature => layerStyle.featureColorProperty && feature?.properties?.[layerStyle.featureColorProperty]
    ? feature.properties[layerStyle.featureColorProperty]
    : layerStyle.fillColor;
  const paneName = `geoatlas-${safeId(layerId)}`;
  if (!state.panes.has(paneName)) {
    state.map.createPane(paneName);
    state.panes.set(paneName, paneName);
    state.map.getPane(paneName).style.zIndex = String(400 + stableNumber(layerId) % 200);
  }
  const layer = L.geoJSON(data ?? { type: 'FeatureCollection', features: [] }, {
    pane: paneName,
    // Feature clicks must bubble to the map's identify handler. Without this,
    // clicking a rendered GeoJSON shape only opens its popup and never runs
    // the page-level identify workflow.
    bubblingMouseEvents: true,
      style: feature => ({ color: layerStyle.strokeColor, fillColor: featureFillColor(feature), fillOpacity: layerStyle.fillOpacity, weight: layerStyle.weight }),
      pointToLayer: (feature, latLng) => L.circleMarker(latLng, { radius: layerStyle.pointRadius, color: layerStyle.strokeColor, fillColor: featureFillColor(feature), fillOpacity: layerStyle.fillOpacity, weight: layerStyle.weight }),
    onEachFeature: (feature, target) => {
      const properties = feature.properties ?? {};
      const name = escapeHtml(properties.name ?? 'Published feature');
      const status = escapeHtml(properties.status ?? 'Published');
      const agriculture = properties.cropType
        ? `<br>Crop: ${escapeHtml(properties.cropType)}<br>Area: ${escapeHtml(properties.areaHectares ?? 'n/a')} ha<br>Irrigation: ${escapeHtml(properties.irrigationStatus ?? 'n/a')}<br>Drought: ${escapeHtml(properties.droughtStatus ?? 'n/a')}`
        : '';
      target.bindPopup(`<strong>${name}</strong><br>${status}${agriculture}`, { maxWidth: 320, closeButton: true });
      target.bindTooltip(name, { sticky: true, direction: 'top', opacity: 0.9 });
    }
  }).addTo(state.map);
  state.layers.set(layerId, layer);
  return layer.getLayers().length;
}

export function addRasterLayer(id, layerId, tileUrl, attribution, opacity = 1) {
  const state = maps.get(id);
  if (!state) throw new Error(`Map '${id}' is not initialized.`);
  removeRasterLayer(id, layerId);
  const layer = L.tileLayer(tileUrl, { attribution, opacity: Math.max(0, Math.min(1, opacity)), maxZoom: 19, crossOrigin: true }).addTo(state.map);
  state.layers.set(`raster:${layerId}`, layer);
}
export async function addPmTilesLayer(id, layer) {
  const state = maps.get(id);
  if (!state) throw new Error(`Map '${id}' is not initialized.`);
  await ensurePmTilesRuntime(layer?.runtimeUrl);
  if (!window.pmtiles || !window.L?.PMTilesLayer) throw new Error('PMTiles Leaflet support is not loaded.');
  removePmTilesLayer(id, layer.layerId);
  const tileLayer = new L.PMTilesLayer({ url: layer.pmTilesUrl, minZoom: layer.minZoom, maxZoom: layer.maxZoom, attribution: layer.attribution }).addTo(state.map);
  state.layers.set(`pmtiles:${layer.layerId}`, tileLayer);
}

async function ensurePmTilesRuntime(runtimeUrl) {
  if (window.pmtiles && window.L?.PMTilesLayer) return;
  if (!runtimeUrl || !/^https:\/\//i.test(runtimeUrl)) throw new Error('A trusted HTTPS PMTiles runtime URL is required.');
  if (!window.__geoatlasPmTilesRuntimePromise) {
    window.__geoatlasPmTilesRuntimePromise = new Promise((resolve, reject) => {
      const script = document.createElement('script');
      script.src = runtimeUrl;
      script.async = true;
      script.onload = () => resolve(true);
      script.onerror = () => reject(new Error('Configured PMTiles runtime could not be loaded.'));
      document.head.appendChild(script);
    });
  }
  await window.__geoatlasPmTilesRuntimePromise;
}
export function removePmTilesLayer(id, layerId) { return removeLayer(id, `pmtiles:${layerId}`); }
export function setRasterOpacity(id, layerId, opacity) { maps.get(id)?.layers.get(`raster:${layerId}`)?.setOpacity(Math.max(0, Math.min(1, opacity))); }
export function setRasterComparePosition(id, layerId, position) {
  const layer = maps.get(id)?.layers.get(`raster:${layerId}`);
  if (!layer?._container) return;
  const p = Math.max(0, Math.min(100, Number(position)));
  layer._container.style.clipPath = `inset(0 ${100 - p}% 0 0)`;
}
export function setLayerOpacity(id, layerId, opacity) {
  const layer = maps.get(id)?.layers.get(layerId);
  if (!layer) return;
  const value = Math.max(0, Math.min(1, Number(opacity)));
  if (layer.setStyle) layer.setStyle({ opacity: value, fillOpacity: value });
  else if (layer.setOpacity) layer.setOpacity(value);
}
export function setLayerOrder(id, layerId, order) {
  const state = maps.get(id);
  const layer = state?.layers.get(layerId);
  if (!state || !layer) return;
  const paneName = `geoatlas-${safeId(layerId)}`;
  const pane = state.map.getPane(paneName);
  if (pane) pane.style.zIndex = String(Math.max(1, Math.min(999, Number(order))));
}
export function removeRasterLayer(id, layerId) { return removeLayer(id, `raster:${layerId}`); }

export function removeLayer(id, layerId) {
  const state = maps.get(id);
  const layer = state?.layers.get(layerId);
  if (!state || !layer) return false;
  layer.closePopup?.();
  state.map.removeLayer(layer);
  state.layers.delete(layerId);
  return true;
}

export function fitBounds(id, bounds) {
  const map = maps.get(id)?.map;
  if (map && bounds) map.fitBounds([[bounds.south, bounds.west], [bounds.north, bounds.east]], { padding: [24, 24], maxZoom: 12, animate: false });
}

export function clear(id) {
  const state = maps.get(id);
  if (!state) return;
  [...state.layers.keys()].forEach(layerId => removeLayer(id, layerId));
}

export function dispose(id) {
  const state = maps.get(id);
  if (!state) return;
  unregisterMapClick(id);
  clear(id);
  state.map.remove();
  maps.delete(id);
}

function safeId(value) { return String(value).replace(/[^a-zA-Z0-9_-]/g, '-'); }
function stableNumber(value) { return [...String(value)].reduce((hash, character) => ((hash << 5) - hash) + character.charCodeAt(0) | 0, 0) >>> 0; }
function escapeHtml(value) { return String(value).replace(/[&<>\"']/g, character => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '\"': '&quot;', "'": '&#039;' }[character])); }
export function downloadText(fileName, content, contentType = 'text/plain;charset=utf-8') { const blob = new Blob([content], { type: contentType }); const url = URL.createObjectURL(blob); const anchor = document.createElement('a'); anchor.href = url; anchor.download = fileName; anchor.click(); URL.revokeObjectURL(url); }

export function syncUrlHash(id, state) {
  const map = maps.get(id)?.map;
  if (!map) return;
  const c = map.getCenter();
  const z = map.getZoom().toFixed(2);
  const params = new URLSearchParams(window.location.hash.replace(/^#/, ""));
  params.set("mapCenter", `${c.lng.toFixed(5)},${c.lat.toFixed(5)},${z}`);
  if (state?.mode) params.set("mode", state.mode);
  if (state?.year) params.set("year", state.year);
  for (const key of ["waterTypes", "waterProvince", "waterDistrict", "waterSearch", "waterPage", "waterSelected", "waterSelectedType"]) {
    const value = state?.[key];
    if (value === undefined || value === null || value === "") params.delete(key);
    else params.set(key, String(value));
  }
  window.history.replaceState(null, "", `${window.location.pathname}${window.location.search}#${params.toString()}`);
}

export async function registerMapClick(id, dotNetRef) {
  // Layout and route components render independently. Wait for MainLayout's
  // asynchronous initialize() instead of silently dropping the first handler.
  let entry = maps.get(id);
  for (let attempt = 0; !entry && attempt < 60; attempt++) {
    await new Promise(resolve => setTimeout(resolve, 50));
    entry = maps.get(id);
  }
  if (!entry) throw new Error(`Map '${id}' was not initialized before its click handler could be registered.`);
  if (entry.mapClickHandler) entry.map.off("click", entry.mapClickHandler);
  if (entry.mapDomClickHandler) entry.map.getContainer().removeEventListener("click", entry.mapDomClickHandler, true);
  const container = entry.map.getContainer();
  let lastDispatchAt = 0;
  const dispatchIdentify = (lat, lng) => {
    const now = performance.now();
    if (now - lastDispatchAt < 100) return;
    lastDispatchAt = now;
    container.dataset.geoatlasMapClickCount = String(Number(container.dataset.geoatlasMapClickCount || 0) + 1);
    dotNetRef.invokeMethodAsync("OnMapClicked", lat, lng).catch(error => {
      container.dataset.geoatlasMapClickError = String(error?.message ?? error).slice(0, 240);
      console.error("Water map identify callback failed", error);
    });
  };
  entry.mapClickHandler = event => {
    if (event.originalEvent?.button !== undefined && event.originalEvent.button !== 0) return;
    dispatchIdentify(event.latlng.lat, event.latlng.lng);
  };
  entry.mapDomClickHandler = event => {
    if (event.button !== 0) return;
    const bounds = container.getBoundingClientRect();
    const point = L.point(event.clientX - bounds.left, event.clientY - bounds.top);
    const coordinate = entry.map.containerPointToLatLng(point);
    dispatchIdentify(coordinate.lat, coordinate.lng);
  };
  // Leaflet's map event covers its normal click path; the capture listener
  // also preserves identify when a plugin stops a feature click from bubbling.
  entry.map.on("click", entry.mapClickHandler);
  container.addEventListener("click", entry.mapDomClickHandler, true);
  container.dataset.geoatlasMapClick = "ready";
}

export function unregisterMapClick(id) {
  const entry = maps.get(id);
  if (!entry?.mapClickHandler) return;
  entry.map.off("click", entry.mapClickHandler);
  if (entry.mapDomClickHandler) entry.map.getContainer().removeEventListener("click", entry.mapDomClickHandler, true);
  entry.mapClickHandler = null;
  entry.mapDomClickHandler = null;
}

export function invalidateSize(id) {
  const entry = maps.get(id);
  if (!entry) return;
  setTimeout(() => entry.map.invalidateSize({ animate: true }), 230);
}

export function attachBottomPanelResizer(handleId, mapId) {
  const handle = document.getElementById(handleId);
  if (!handle || handle.dataset.resizerAttached === 'true') return;

  handle.dataset.resizerAttached = 'true';
  const root = document.documentElement;
  const minHeight = 140;
  const maxHeight = () => Math.min(window.innerHeight * 0.65, 520);
  let dragging = false;

  const currentHeight = () => {
    const panel = document.getElementById('geo-bottom-panel');
    return panel ? panel.getBoundingClientRect().height : minHeight;
  };

  const setHeight = (height) => {
    const next = Math.round(Math.max(minHeight, Math.min(maxHeight(), height)));
    root.style.setProperty('--geo-bottom-panel-height', `${next}px`);
    handle.setAttribute('aria-valuenow', String(next));
    handle.setAttribute('aria-valuemax', String(Math.round(maxHeight())));
    handle.setAttribute('aria-valuetext', `${next} pixels`);
  };

  const finishResize = () => {
    if (!dragging) return;
    dragging = false;
    root.classList.remove('geo-panel-resizing');
    handle.classList.remove('is-dragging');
    requestAnimationFrame(() => maps.get(mapId)?.map.invalidateSize({ pan: false }));
  };

  handle.addEventListener('pointerdown', (event) => {
    if (event.button !== 0) return;
    event.preventDefault();
    dragging = true;
    handle.setPointerCapture(event.pointerId);
    root.classList.add('geo-panel-resizing');
    handle.classList.add('is-dragging');
    setHeight(window.innerHeight - event.clientY);
  });

  handle.addEventListener('pointermove', (event) => {
    if (!dragging) return;
    setHeight(window.innerHeight - event.clientY);
  });

  handle.addEventListener('pointerup', finishResize);
  handle.addEventListener('pointercancel', finishResize);
  handle.addEventListener('lostpointercapture', finishResize);
  handle.addEventListener('keydown', (event) => {
    const step = event.shiftKey ? 48 : 16;
    if (event.key === 'ArrowUp') setHeight(currentHeight() + step);
    else if (event.key === 'ArrowDown') setHeight(currentHeight() - step);
    else if (event.key === 'Home') setHeight(minHeight);
    else if (event.key === 'End') setHeight(maxHeight());
    else return;
    event.preventDefault();
    requestAnimationFrame(() => maps.get(mapId)?.map.invalidateSize({ pan: false }));
  });

  if (!bottomPanelViewportResizeListenerAttached) {
    bottomPanelViewportResizeListenerAttached = true;
    window.addEventListener('resize', () => {
      const panel = document.getElementById('geo-bottom-panel');
      const activeHandle = document.getElementById(handleId);
      if (!panel || !activeHandle) return;
      const next = Math.round(Math.max(minHeight, Math.min(maxHeight(), panel.getBoundingClientRect().height)));
      root.style.setProperty('--geo-bottom-panel-height', `${next}px`);
      activeHandle.setAttribute('aria-valuenow', String(next));
      activeHandle.setAttribute('aria-valuemax', String(Math.round(maxHeight())));
      activeHandle.setAttribute('aria-valuetext', `${next} pixels`);
      requestAnimationFrame(() => maps.get(mapId)?.map.invalidateSize({ pan: false }));
    });
  }

  setHeight(currentHeight());
}

export function zoomIn(id) { maps.get(id)?.map.zoomIn(); }
export function zoomOut(id) { maps.get(id)?.map.zoomOut(); }
export function resetNativeZoom(id) { maps.get(id)?.map.setZoom(14); }
export function copyShareUrl() { return navigator.clipboard.writeText(window.location.href); }

export function focusElement(elementId) {
  const element = document.getElementById(elementId);
  if (!element) return;
  element.focus({ preventScroll: false });
}

export function registerZoomListener(id, dotNetRef) {
  const map = maps.get(id)?.map;
  if (!map) return;
  const update = () => {
    const z = map.getZoom();
    const lat = map.getCenter().lat;
    const metersPerPx = (156543.03392 * Math.cos(lat * Math.PI / 180)) / Math.pow(2, z);
    const scale = Math.round(metersPerPx * 3779.527559);
    dotNetRef.invokeMethodAsync("OnZoomChanged", z, Math.round(metersPerPx), scale);
  };
  map.on("zoomend moveend", update);
  update();
}
