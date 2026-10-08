const SatMap = (() => {
    const MAP = {
        imageW: 4096,
        imageH: 6144,
        tileSize: 512,
        nativeZoom: 4,
        maxZoom: 7,
        world: { minX: -4140, maxX: 4860, minY: -5100, maxY: 8400 },
    };

    function create(el) {
        if (typeof L === 'undefined') {
            el.innerHTML = '<div class="map-missing">The map library is missing from html/vendor/leaflet.</div>';
            return null;
        }

        const map = L.map(el, {
            crs: L.CRS.Simple,
            minZoom: 1,
            maxZoom: MAP.maxZoom,
            zoomControl: false,
            attributionControl: false,
            zoomSnap: 0.25,
            wheelPxPerZoomLevel: 90,
        });

        const sw = map.unproject([0, MAP.imageH], MAP.nativeZoom);
        const ne = map.unproject([MAP.imageW, 0], MAP.nativeZoom);
        const bounds = new L.LatLngBounds(sw, ne);

        L.tileLayer('assets/maps/tiles/{z}_{x}_{y}.webp', {
            tileSize: MAP.tileSize,
            minZoom: 0,
            maxZoom: MAP.maxZoom,
            maxNativeZoom: MAP.nativeZoom,
            noWrap: true,
            bounds,
        }).addTo(map);

        map.setMaxBounds(bounds.pad(0.1));
        map.fitBounds(bounds);

        const layer = L.layerGroup().addTo(map);

        function toLatLng(x, y) {
            const W = MAP.world;
            const px = ((x - W.minX) / (W.maxX - W.minX)) * MAP.imageW;
            const py = ((W.maxY - y) / (W.maxY - W.minY)) * MAP.imageH;
            return map.unproject([px, py], MAP.nativeZoom);
        }

        function pin(p, opts = {}) {
            if (!p) return null;
            const size = opts.selected ? 40 : 30;
            const icon = L.divIcon({
                className: '',
                html: `<div class="mp ${opts.selected ? 'sel' : ''}"><span class="dot" style="width:${size}px;height:${size}px">${Glyph.lock}</span>${opts.label ? `<span class="lab">${esc(opts.label)}${opts.sub ? `<small>${esc(opts.sub)}</small>` : ''}</span>` : ''}</div>`,
                iconSize: [size, size],
                iconAnchor: [size / 2, size],
            });
            const m = L.marker(toLatLng(p.x, p.y), { icon, keyboard: false, zIndexOffset: opts.selected ? 1000 : 0 });
            if (opts.onClick) m.on('click', opts.onClick);
            m.addTo(layer);
            return m;
        }

        function dot(p, opts = {}) {
            if (!p) return null;
            const icon = L.divIcon({
                className: '',
                html: `<div class="md ${opts.locked ? 'locked' : 'open'} ${opts.selected ? 'sel' : ''}">${esc(opts.text || '')}</div>`,
                iconSize: [16, 16],
                iconAnchor: [8, 8],
            });
            const m = L.marker(toLatLng(p.x, p.y), { icon, keyboard: false, zIndexOffset: opts.selected ? 900 : 500 });
            if (opts.title) m.bindTooltip(esc(opts.title), { direction: 'top', offset: [0, -10] });
            if (opts.onClick) m.on('click', opts.onClick);
            m.addTo(layer);
            return m;
        }

        function view(p, zoom) {
            if (!p) return;
            map.setView(toLatLng(p.x, p.y), zoom || 5, { animate: true });
        }

        function fit(points, maxZoom = 5.5) {
            const list = (points || []).filter(Boolean);
            if (!list.length) {
                map.fitBounds(bounds);
                return;
            }
            if (list.length === 1) {
                view(list[0], maxZoom);
                return;
            }
            map.fitBounds(L.latLngBounds(list.map((p) => toLatLng(p.x, p.y))).pad(0.4), { maxZoom });
        }

        function clear() { layer.clearLayers(); }

        setTimeout(() => map.invalidateSize(), 80);
        return { map, pin, dot, view, fit, clear, invalidate: () => map.invalidateSize() };
    }

    return { create };
})();
