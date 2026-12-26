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

var SEEDED_KEYS = ["regionLocation", "regionLocationAuto", "weatherLocationOverride", "nightModeLocationOverride", "themeModeLocationOverride", "themeModeUseIPLocation", "themeModeLocation"];

// A versionless session, like one Home Manager writes, migrates on every load; once it holds the new keys, seeding would overwrite them.
function keepsSeededLocation(session) {
    return !!session && !session.configVersion && SEEDED_KEYS.some(key => session[key] !== undefined);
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
