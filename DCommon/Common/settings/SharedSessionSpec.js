.pragma library
.import "../MaterialWallpaper.js" as MaterialWallpaper

// A location is {name, latitude, longitude}, or null when unset. 0,0 is how older sessions and the backend say unset.
function coerceLocation(value) {
    var latitude = value?.latitude;
    var longitude = value?.longitude;
    if (!Number.isFinite(latitude) || !Number.isFinite(longitude) || Math.abs(latitude) > 90 || Math.abs(longitude) > 180)
        return null;
    if (latitude === 0 && longitude === 0)
        return null;
    return {
        name: typeof value.name === "string" ? value.name : "",
        latitude: latitude,
        longitude: longitude
    };
}

var SPEC = {
    isLightMode: {
        def: false
    },
    materialWallpapers: {
        def: {},
        coerce: MaterialWallpaper.normalizeStore
    },
    materialWallpaperProfiles: {
        def: {},
        coerce: MaterialWallpaper.normalizeProfiles
    },
    wallpaperPath: {
        def: ""
    },
    perMonitorWallpaper: {
        def: false
    },
    perModeWallpaper: {
        def: false
    },
    monitorWallpapers: {
        def: {}
    },
    monitorWallpaperFillModes: {
        def: {}
    },
    weatherLocation: {
        def: null,
        coerce: coerceLocation
    },
    regionLocationAuto: {
        def: false
    },
    regionLocation: {
        def: null,
        coerce: coerceLocation
    },
    weatherLocationOverride: {
        def: false
    },
    desktopWidgetInstancePositions: {
        def: {}
    },
    lockScreenAutoPositions: {
        def: {}
    },
    greeterAutoPositions: {
        def: {}
    }
};
